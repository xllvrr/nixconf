{
  config,
  lib,
  pkgsUnstable,
  ...
}:
let
  # Unsloth Dynamic v3.1 quant. The second shard is the SSD-streamed engram
  # and is picked up automatically from the -00002-of-00002 filename.
  quant = "UD-Q3_K_XL";
  model = "qwen4-35b-a3b";
  modelDirectory = config.xllvr.qwen4.modelDirectory;
  modelFile = "${modelDirectory}/${quant}/Qwen4-35B-A3B-${quant}-00001-of-00002.gguf";
  host = "127.0.0.1";
  port = "8081";
  # Context must cover a full request (limit.input + limit.output) so the
  # server never rejects or truncates a maximum-sized request.
  contextSize = 49152;
  outputSize = 8192;
  inputSize = contextSize - outputSize;

  llamaServer = lib.getExe' pkgsUnstable.llama-cpp-vulkan "llama-server";
in
{
  options.xllvr.qwen4.modelDirectory = lib.mkOption {
    type = lib.types.path;
    default = "/mnt/games/Models/Qwen4";
    description = "Directory containing the Qwen4 GGUF model shards.";
  };

  config.programs.opencode = {
    enable = true;

    settings = {
      model = "local/${model}";

      # With a small context window, the default 15k-token keep-tail
      # immediately re-filled the window after compaction, looping until the
      # token limit was hit. Keep the tail well below the compaction trigger
      # point (window minus the 16k minimum buffer).
      compaction.keep.tokens = 5000;

      providers.local = {
        name = "llama.cpp (local)";
        package = "@opencode/ai/providers/openai-compatible";
        settings.baseURL = "http://${host}:${port}/v1";

        models.${model} = {
          name = "Qwen4 35B A3B (Unsloth ${quant})";
          capabilities = {
            tools = true;
            input = [ "text" ];
            output = [ "text" ];
            temperature = true;
            reasoning = {
              supported = true;
              effort = [
                "low"
                "high"
                "xhigh"
              ];
            };
          };
          limit = {
            context = contextSize;
            input = inputSize;
            output = outputSize;
          };
          # Qwen4 thinking-mode sampling.
          body = {
            temperature = 1.0;
            top_p = 0.95;
            top_k = 20;
            min_p = 0.0;
          };
        };
      };
    };

    cli.theme.name = "stylix";
  };

  config.systemd.user.services.qwen4 = {
    Unit = {
      Description = "Qwen4 local inference server";
      ConditionPathExists = modelFile;
    };
    Service = {
      ExecStart = lib.escapeShellArgs [
        llamaServer
        "--model"
        modelFile
        "--alias"
        model
        "--host"
        host
        "--port"
        port
        "--cors-origins"
        "localhost"
        "--ctx-size"
        (toString contextSize)
        "--parallel"
        "1"
        "--load-mode"
        "mmap"
        "--lazy-mode"
        "on"
        "-ot"
        "per_layer_token_embd=CPU"
        "--fit-target"
        "1536"
        "--flash-attn"
        "on"
        "--reasoning-format"
        "deepseek"
        "--spec-type"
        "draft-mtp"
        "--spec-draft-n-max"
        "2"
        "--sleep-idle-seconds"
        "300"
      ];
      Restart = "on-failure";
    };
    Install.WantedBy = [ "default.target" ];
  };
}

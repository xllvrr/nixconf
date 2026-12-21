# Not currently imported (see modules/home/suites/shell.nix); Pi is in pi.nix for now.
{
  config,
  lib,
  pkgs,
  pkgsUnstable,
  ...
}:
let
  quant = "Q3_K_XL";
  modelDirectory = config.xllvr.localModels.directory;
  host = "127.0.0.1";
  port = "8081";
  baseURL = "http://${host}:${port}/v1";
  # Context must cover a full request (limit.input + limit.output) so the
  # server never rejects or truncates a maximum-sized request.
  contextSize = 49152;
  outputSize = 8192;
  inputSize = contextSize - outputSize;

  llamaServer = lib.getExe' pkgsUnstable.llama-cpp-vulkan "llama-server";

  # One definition per model, shared by the llama.cpp router preset and the
  # OpenCode provider so the two cannot drift.
  models = {
    "ornith-1.5-9b" = {
      name = "Ornith 1.5 9B (${quant})";
      file = "Ornith-1.5-9B/Ornith-1.5-9B-${quant}.gguf";
      reasoning = true;
      loadOnStartup = true;
      # Ornith precise-coding sampling.
      body = {
        temperature = 0.6;
        top_p = 0.95;
        top_k = 20;
        min_p = 0.0;
      };
    };
    "daisyrose-27b" = {
      name = "DaisyRose 27B (${quant})";
      file = "DaisyRose-27B/DaisyRose-27B-${quant}.gguf";
      reasoning = true;
      loadOnStartup = false;
      # DaisyRose thinking-mode sampling (text only, no vision projector).
      body = {
        temperature = 1.0;
        top_p = 0.95;
        top_k = 20;
        min_p = 0.0;
      };
    };
    "qwen3-coder-30b" = {
      name = "Qwen3-Coder 30B A3B (${quant})";
      file = "Qwen3-Coder-30B-A3B/Qwen3-Coder-30B-A3B-Instruct-UD-${quant}.gguf";
      # Non-thinking model: no reasoning effort to configure.
      reasoning = false;
      loadOnStartup = false;
      body = {
        temperature = 0.7;
        top_p = 0.8;
        top_k = 20;
      };
    };
  };

  modelFiles = lib.mapAttrsToList (_: m: "${modelDirectory}/${m.file}") models;

  # llama.cpp router preset: [*] holds the flags shared by every model,
  # each model section only adds its path and model-specific options.
  presetText = lib.concatLines (
    [
      "version = 1"
      ""
      "[*]"
      "ctx-size = ${toString contextSize}"
      "parallel = 1"
      "cache-type-k = q8_0"
      "cache-type-v = q8_0"
      "jinja = true"
      "flash-attn = on"
      "load-mode = mmap"
      "lazy-mode = on"
      "override-tensor = per_layer_token_embd=CPU"
      "fit-target = 1536"
      "sleep-idle-seconds = 300"
    ]
    ++ lib.concatLists (
      lib.mapAttrsToList (
        id: m:
        [
          ""
          "[${id}]"
          "model = ${modelDirectory}/${m.file}"
        ]
        ++ lib.optional m.loadOnStartup "load-on-startup = true"
        ++ lib.optionals m.reasoning [
          "reasoning-format = deepseek"
          ''chat-template-kwargs = {"reasoning_effort":"medium"}''
        ]
      ) models
    )
  );
  modelsPreset = pkgs.writeText "llama-models-preset.ini" presetText;
in
{
  options.xllvr.localModels.directory = lib.mkOption {
    type = lib.types.path;
    default = "/mnt/games/Models";
    description = "Directory containing the local GGUF model files.";
  };

  config.programs.opencode = {
    enable = true;

    settings = {
      model = "local/ornith-1.5-9b";

      # With a small context window, the default 15k-token keep-tail
      # immediately re-filled the window after compaction, looping until the
      # token limit was hit. Keep the tail well below the compaction trigger
      # point (window minus the 16k minimum buffer).
      compaction.keep.tokens = 5000;

      providers.local = {
        name = "llama.cpp (local)";
        package = "@opencode/ai/providers/openai-compatible";
        settings.baseURL = baseURL;

        models = lib.mapAttrs (_id: m: {
          inherit (m) name body;
          capabilities = {
            tools = true;
            input = [ "text" ];
            output = [ "text" ];
            temperature = true;
            reasoning =
              if m.reasoning then
                {
                  supported = true;
                  effort = [
                    "low"
                    "medium"
                    "high"
                  ];
                }
              else
                {
                  supported = false;
                };
          };
          limit = {
            context = contextSize;
            input = inputSize;
            output = outputSize;
          };
        }) models;
      };
    };

    cli.theme.name = "stylix";
  };

  # One router for all local models: it loads a model on first request and
  # unloads it when another is asked for (--models-max 1), so switching
  # models in OpenCode or Pi needs no service management.
  config.systemd.user.services.llama-router = {
    Unit = {
      Description = "llama.cpp router for local models";
      ConditionPathExists = modelFiles;
    };
    Service = {
      ExecStart = lib.escapeShellArgs [
        llamaServer
        "--host"
        host
        "--port"
        port
        "--cors-origins"
        "localhost"
        "--models-preset"
        "${modelsPreset}"
        "--models-max"
        "1"
      ];
      Restart = "on-failure";
    };
    Install.WantedBy = [ "default.target" ];
  };
}

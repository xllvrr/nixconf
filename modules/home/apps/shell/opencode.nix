{
  config,
  lib,
  pkgsUnstable,
  ...
}:
let
  model = "qwen4-35b-a3b";
  modelFile = "${config.xllvr.qwen4.modelDirectory}/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf";
  host = "127.0.0.1";
  port = "8081";
  contextSize = 16384;

  # Qwen4's tokenizer and chat template support first shipped in llama.cpp 1.1.1.
  llamaServer = lib.getExe' pkgsUnstable.llama-cpp-vulkan "llama-server";
in
{
  options.xllvr.qwen4.modelDirectory = lib.mkOption {
    type = lib.types.path;
    default = "${config.xdg.dataHome}/models/qwen4";
    description = "Directory containing the Qwen4 GGUF model shards.";
  };

  config.programs.opencode = {
    enable = true;
    settings = {
      "$schema" = "https://opencode.ai/config.json";
      model = "local/${model}";
      providers.local = {
        name = "llama.cpp (local)";
        package = "@opencode/ai/providers/openai-compatible";
        settings.baseURL = "http://${host}:${port}/v1";
        models.${model} = {
          name = "Qwen4 35B A3B";
          capabilities = {
            tools = true;
            input = [ "text" ];
            output = [ "text" ];
          };
          limit = {
            context = contextSize;
            output = 4096;
          };
        };
      };
    };
  };

  config.systemd.user.services.qwen4 = {
    Unit = {
      Description = "Qwen4 local inference server";
      ConditionPathExists = modelFile;
    };
    Service.ExecStart = lib.escapeShellArgs [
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
      "--fit-target"
      "1536"
      "--sleep-idle-seconds"
      "300"
    ];
  };
}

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
  # Context must cover a full request (input + output) so the server never
  # rejects or truncates a maximum-sized request.
  contextSize = 49152;

  llamaServer = lib.getExe' pkgsUnstable.llama-cpp-vulkan "llama-server";

  # Keep in sync with the model table in pi.nix (Pi's models.json).
  models = {
    "ornith-1.5-9b" = {
      file = "Ornith-1.5-9B/Ornith-1.5-9B-${quant}.gguf";
      reasoning = true;
      loadOnStartup = true;
    };
    "daisyrose-27b" = {
      file = "DaisyRose-27B/DaisyRose-27B-${quant}.gguf";
      reasoning = true;
      loadOnStartup = false;
    };
    "qwen3-coder-30b" = {
      file = "Qwen3-Coder-30B-A3B/Qwen3-Coder-30B-A3B-Instruct-UD-${quant}.gguf";
      # Non-thinking model: no reasoning effort to configure.
      reasoning = false;
      loadOnStartup = false;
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

  # One router for all local models: it loads a model on first request and
  # unloads it when another is asked for (--models-max 1), so switching
  # models in a client needs no service management.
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

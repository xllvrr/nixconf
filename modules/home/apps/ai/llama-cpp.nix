{
    config,
    lib,
    pkgs,
    pkgsUnstable,
    repoRoot,
    ...
}:

let
    llamaCpp = pkgsUnstable.llama-cpp-vulkan;
    llamaServer = lib.getExe' llamaCpp "llama-server";

    cfg = config.xllvr.localModels;
    models = cfg.models;
    modelDirectory = cfg.directory;
    host = cfg.host;
    port = toString cfg.port;

    modelFiles = lib.mapAttrsToList (_: m: "${modelDirectory}/${m.file}") models;

    presetText = lib.concatLines (
        [
            "version = 1"
            ""
            "[*]"
            "parallel = 1"
            "cache-type-k = q8_0"
            "cache-type-v = q8_0"
            "jinja = true"
            "flash-attn = on"
            "load-mode = mmap"
            "lazy-mode = auto"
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
                    "ctx-size = ${toString m.contextWindow}"
                    "load-on-startup = false"
                ]
                ++ lib.optional m.reasoning "reasoning-format = deepseek"
            ) models
        )
    );

    modelsPreset = pkgs.writeText "llama-models-preset.ini" presetText;

in
{
    options.xllvr.localModels = {
        directory = lib.mkOption {
            type = lib.types.path;
            default = "/mnt/games/Models";
            description = "Directory containing local GGUF models.";
        };

        host = lib.mkOption {
            type = lib.types.str;
            default = "127.0.0.1";
        };

        port = lib.mkOption {
            type = lib.types.port;
            default = 8081;
        };

        models = lib.mkOption {
            type = lib.types.attrsOf lib.types.attrs;
            default = import (repoRoot + "/configs/ai/models.nix");
            description = "Shared local model registry";
        };
    };

    config = {
        home.packages = [
            llamaCpp
        ];

        systemd.user.services.llama-router = {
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
                    "--models-preset"
                    "${modelsPreset}"
                    "--models-max"
                    "1"
                ];

                Restart = "on-failure";
                RestartSec = 5;
            };

            Install.WantedBy = [
                "default.target"
            ];
        };
    };
}

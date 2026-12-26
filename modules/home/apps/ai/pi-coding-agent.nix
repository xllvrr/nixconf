{
    config,
    lib,
    pkgs,
    pkgsUnstable,
    repoRoot,
    ...
}:
let
    cfg = config.xllvr.localModels;
in
{
    programs.pi-coding-agent = {
        enable = true;
        package = pkgsUnstable.pi-coding-agent;
        extraPackages = with pkgs; [
            ripgrep
            fd
            jq
            ast-grep
            tree
            nixd
            nixfmt
            statix
            deadnix
        ];
        context = repoRoot + "/configs/ai/AGENTS.md";
        settings = {
            defaultProvider = "local";
            defaultModel = "dirk-27b";
            defaultThinkingLevel = "medium";
            # Tune compaction to reduce compaction loops (leaving too little space to work and constantly spiralling into compaction)
            compaction = {
                enabled = true;
                reserveTokens = 12288;
                keepRecentTokens = 8192;
            };
        };
        # Consume model configuration from the shared registry at repoRoot/config/ai/models.nix
        models = {
            providers.local = {
                baseUrl = "http://${cfg.host}:${toString cfg.port}/v1";
                api = "openai-completions";
                apiKey = "local";
                compat = {
                    supportsDeveloperRole = false;
                    supportsReasoningEffort = true;
                };
                models = lib.mapAttrsToList (id: model: {
                    inherit id;
                    inherit (model)
                        name
                        contextWindow
                        maxTokens
                        reasoning
                        input
                        ;
                }) cfg.models;
            };
        };
    };

    home.file.".pi/agent/prompts" = {
        source = repoRoot + "/configs/pi/prompts";
        recursive = true;
    };
}

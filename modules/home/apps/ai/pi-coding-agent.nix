{
    config,
    lib,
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
        context = repoRoot + "/configs/ai/AGENTS.md";
        settings = {
            defaultProvider = "local";
            defaultModel = "tiel-35b";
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

    # Get extensions
    home.file.".pi/agent/extensions" = {
        source = repoRoot + "/configs/pi/extensions";
        recursive = true;
    };
}

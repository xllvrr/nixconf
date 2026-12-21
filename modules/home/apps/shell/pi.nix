{
    inputs,
    lib,
    pkgs,
    ...
}:
let
    quant = "Q3_K_XL";
    host = "127.0.0.1";
    port = "8081";
    baseURL = "http://${host}:${port}/v1";
    # Must match ctx-size in llama-router.nix.
    contextSize = 49152;
    outputSize = 8192;

    # Keep in sync with the model table in llama-router.nix (router preset).
    models = {
        "ornith-1.5-9b" = {
            name = "Ornith 1.5 9B (${quant})";
            reasoning = true;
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
            reasoning = true;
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
            # Non-thinking model: no reasoning effort to configure.
            reasoning = false;
            body = {
                temperature = 0.7;
                top_p = 0.8;
                top_k = 20;
            };
        };
    };

    piModels = pkgs.writeText "pi-models.json" (
        builtins.toJSON {
            providers.local = {
                # Pi spells it baseUrl; OpenCode uses baseURL.
                baseUrl = baseURL;
                api = "openai-completions";
                # The router needs no key; Pi only needs a credential to list models.
                apiKey = "none";
                models = lib.mapAttrsToList (
                    id: m:
                    {
                        inherit id;
                        name = m.name;
                        input = [ "text" ];
                        contextWindow = contextSize;
                        maxTokens = outputSize;
                        samplingParams = m.body;
                    }
                    // lib.optionalAttrs m.reasoning {
                        reasoning = true;
                        thinkingLevelMap = {
                            minimal = null;
                            low = "low";
                            medium = "medium";
                            high = "high";
                        };
                    }
                ) models;
            };
        }
    );
in
{
    imports = [ inputs.pi.homeModules.default ];

    config.programs.pi.coding-agent = {
        enable = true;
        models = piModels;
        settings = {
            defaultProvider = "local";
            defaultModel = "ornith-1.5-9b";
            defaultThinkingLevel = "medium";
            # Repo-local plan-mode extension (read-only exploration mode).
            extensions = [
                builtins.concatStrings
                [
                    repoRoot
                    "config/pi/extensions/plan-mode"
                ]
            ];
        };
    };
}

{
    tiel-35b = {
        name = "Tiel Coder 35B-A3B";
        file = "Tiel-Coder-35B-A3B/Tiel-Coder-35B-A3B-UD-IQ3_S.gguf";

        contextWindow = 131072;
        maxTokens = 8192;

        reasoning = true;
        input = [ "text" ];
    };

    dirk-27b = {
        name = "Dirk Qwen3.8 27B";
        file = "Dirk-Qwen3.8-27B/Dirk-Qwen3.8-27B-UD-Q3_K_XL.gguf";

        contextWindow = 65536;
        maxTokens = 8192;

        reasoning = true;
        input = [ "text" ];
    };
}

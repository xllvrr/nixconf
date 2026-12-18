{
    pkgs,
    pkgsUnstable,
    ...
}:
{
    home.packages = with pkgs; [
        nodejs
        mcp-nixos
        docker
        bubblewrap
    ];

    programs.codex = {
        enable = true;
        package = pkgsUnstable.codex;

        settings = {
            model = "gpt-6.2-sol";
            model_reasoning_effort = "high";
            approval_policy = "on-request";
            approvals_reviewer = "auto_review";
            sandbox_mode = "workspace-write";
            sandbox_workspace_write.network_access = true;

            projects."/home/xllvr/nixconf".trust_level = "trusted";

            mcp_servers = {
                context7 = {
                    command = "npx";
                    args = [
                        "-y"
                        "@upstash/context7-mcp"
                    ];
                };

                nixos = {
                    command = "mcp-nixos";
                };
            };
        };
    };
}

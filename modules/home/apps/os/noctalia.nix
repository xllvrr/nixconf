{
    repoRoot,
    ...
}:
{
    stylix.targets.noctalia.enable = false;

    programs.noctalia = {
        enable = true;
        settings = repoRoot + "/configs/noctalia/config.toml";
    };
}

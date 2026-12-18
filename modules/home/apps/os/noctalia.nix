{
  inputs,
  repoRoot,
  ...
}:
{
  imports = [
    inputs.noctalia.homeModules.default
  ];

  # The TOML file already defines Noctalia's theme and appearance.
  stylix.targets.noctalia.enable = false;

  programs.noctalia = {
    enable = true;
    settings = repoRoot + "/configs/noctalia/config.toml";
  };
}

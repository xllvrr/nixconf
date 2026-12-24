{ inputs,
  repoRoot,
  ...
}:
{
    imports = [ inputs.umbriel.homeModules.default ];

    programs.umbriel = {
        enable = true;
        settings = repoRoot + "/configs/umbriel/config.toml";
    };
}

{ inputs, ... }:
{
    imports = [ inputs.umbriel.nixosModules.default ];

    programs.umbriel.enable = true;

    # gtk FileChooser (same workaround as niri: Nautilus/Vivaldi XWayland dialog crash).
    # Inner key is the full D-Bus interface name (nixpkgs portal.nix → [preferred.umbriel]).
    xdg.portal.config.umbriel."org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
}

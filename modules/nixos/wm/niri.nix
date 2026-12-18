{ pkgs, ... }: {
  programs.niri.enable = true;

  # Niri uses xwayland-satellite for X11 apps.
  environment.systemPackages = [
    pkgs.xwayland-satellite
  ];

  # Wayland portals (screen share, file pickers, sandboxed apps).
  xdg.portal = {
    enable = true;
    # Nautilus crashes when opening a file dialog for Vivaldi on XWayland.
    config.niri."org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      pkgs.xdg-desktop-portal-gnome
    ];
  };
}

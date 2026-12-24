{
  pkgs,
  ...
}:
{
  xdg.configFile."niri/config.kdl" = {
    source = ../../../configs/niri/config.kdl;
    force = true;
  };

  home.packages = with pkgs; [
    cliphist
    nicotine-plus
    wl-clipboard
  ];
}

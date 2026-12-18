{ pkgs, ... }:
{
    # Host-specific Home Manager modules.
    imports = [
        ../../modules/home/wm/niri.nix
        ../../modules/home/apps/os/fcitx5.nix
        ../../modules/home/apps/os/noctalia.nix
        ../../modules/home/apps/browser/chromium.nix
        ../../modules/home/apps/browser/vivaldi.nix
        ../../modules/home/apps/office/onlyoffice.nix
        ../../modules/home/apps/terminal/kitty.nix
        ../../modules/home/apps/video/freetube.nix
        ../../modules/home/scripts.nix
        ../../modules/home/suites/defaults.nix
        ../../modules/home/suites/audio.nix
    ];

    # Let Home Manager install and manage itself.
    programs.home-manager.enable = true;

    # Home Manager needs a bit of information about you and the paths it should
    # manage.
    home.username = "xllvr";
    home.homeDirectory = "/home/xllvr";
    home.sessionPath = [
        "$HOME/.local/bin"
        "$HOME/.config/nvim"
        "$HOME/.config/lsp"
        "/usr/share/pkgconfig"
    ];

    home.stateVersion = "26.05"; # Please read the comment before changing.

    home.packages = with pkgs; [
        # Screenshots
        grim
        slurp

        # Others
        zoom-us
        anki
        mpc

        opencode
        (unsloth-desktop.override {
            buildFHSEnv =
                args:
                pkgs.buildFHSEnv (
                    args
                    // {
                        profile = args.profile + ''
                            export UNSLOTH_STUDIO_MODELS_DIRS=/mnt/games/Models/Qwen4
                            export UNSLOTH_LLAMA_CPP_BACKEND=vulkan
                        '';
                    }
                );
        })
    ];

    home.sessionVariables = {
        EDITOR = "nvim";
        TERMINAL = "kitty";
        STEAM_EXTRA_COMPAT_TOOLS_PATHS = "$HOME/.steam/root/compatibilitytools.d";
        FLAKE = "/home/xllvr/nixconf";
    };

    home.shellAliases = {
        # Applications
        v = "nvim";
        ex = "eza -a";
        # System Tools
        grep = "grep --color";
        cp = "cp -i";
        df = "df -h";
        cd = "z";
        gtnh-start = "sudo systemctl start gtnh";
        gtnh-stop = "sudo systemctl stop gtnh";
    };

    xdg = {
        enable = true;
        userDirs = {
            enable = true;
            download = "/mnt/storage/Downloads";
            documents = "/mnt/storage/Documents";
            music = "/mnt/media/Music";
            videos = "/mnt/media/Movies";
            pictures = "/mnt/media/Pictures";
        };
    };

    # Disable home manager defaulting to man-db
    programs.man.enable = false;

    # Nix Helper
    programs.nh = {
        enable = true;
        clean.enable = true;
        clean.extraArgs = "--keep-since 5d --keep 5";
        flake = "/home/xllvr/nixconf";
    };
}

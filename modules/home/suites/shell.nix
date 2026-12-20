{ ... }: {
    imports = [
        ../apps/shell/fish.nix
        ../apps/shell/opencode.nix
        ../apps/shell/yazi.nix
        ../apps/shell/zoxide.nix
        ../apps/shell/oh-my-posh.nix
        ../apps/shell/git.nix
        ../apps/shell/ssh.nix
        ../apps/shell/tmux.nix
        # Deprecated for now: not usable as a proper Linux app yet.
        # ../apps/shell/rex.nix
    ];
}

{ pkgs, ... }:

{
    programs.kitty = {

        enable = true;

        settings = {

            # Tabs
            tab_bar_edge = "top";
            tab_title_template = " {title} ";
            active_tab_title_template = " {title} ● ";
            tab_bar_min_tabs = 2;

            # Appearance
            window_padding_width = "15 15";

            # Other functionality
            copy_on_select = "yes";
            confirm_os_window_close = 0;

        };

        keybindings = {
            "alt+c" = "copy_to_clipboard";
            "alt+v" = "paste_from_clipboard";

            # Tabs
            "ctrl+t" = "new_tab";
            "ctrl+w" = "close_tab";
            "ctrl+1" = "goto_tab 1";
            "ctrl+2" = "goto_tab 2";
            "ctrl+3" = "goto_tab 3";
            "ctrl+4" = "goto_tab 4";
            "ctrl+5" = "goto_tab 5";
            "ctrl+6" = "goto_tab 6";
            "ctrl+7" = "goto_tab 7";
            "ctrl+8" = "goto_tab 8";
            "ctrl+9" = "goto_tab 9";

            # Windows (splits)
            "ctrl+alt+j" = "launch --location=hsplit";
            "ctrl+alt+k" = "launch --location=vsplit";
            "ctrl+alt+r" = "layout_action rotate";
            "ctrl+shift+h" = "neighboring_window left";
            "ctrl+shift+j" = "neighboring_window down";
            "ctrl+shift+k" = "neighboring_window up";
            "ctrl+shift+l" = "neighboring_window right";
        };

        extraConfig = ''
            mouse_map middle release ungrabbed paste_from_clipboard
            mouse_map left triplepress ungrabbed mouse_selection line
        '';
    };
}

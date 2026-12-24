{ ... }:
{
    services.displayManager.noctalia-greeter = {
        enable = true;
        settings = {
            session.default = "niri";
            appearance = {
                scheme = "Synced";
                hide_logo = true;
            };
            cursor = {
                size = 24;
            };
            keyboard = {
                layout = "us";
            };
        };
    };
}

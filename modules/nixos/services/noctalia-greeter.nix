{ ... }:
{
    services.displayManager.noctalia-greeter = {
        enable = true;
        settings = {
            session.default = "umbriel";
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

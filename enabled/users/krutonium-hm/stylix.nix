{ ... }:
{
  flake.lib.homeModules.stylix =
    {
      osConfig,
      pkgs,
      ...
    }:
    {
      stylix = {
        enable = true;
        base16Scheme = osConfig.stylix.base16Scheme;
        polarity = osConfig.stylix.polarity;
        targets = {
          gtk.flatpakSupport.enable = false;
          # Stylix only supports the qtct Qt platform, and its OpenCode target
          # still writes tui.json, which OpenCode 2 ignores.
          opencode.enable = false;
          qt.enable = false;
          kde.enable = osConfig.services.desktopManager.plasma6.enable or false;
        };
        opacity = {
          applications = 1.0;
          desktop = 0.7;
          popups = 0.5;
          terminal = 1.0;
        };
        icons = {
          enable = true;
          package = pkgs.numix-icon-theme-circle;
          light = "Numix-Circle-Light";
          dark = "Numix-Circle-Light";
        };
        image = osConfig.stylix.image;
        targets.firefox.profileNames = [ "krutonium" ];
      };
    };

}

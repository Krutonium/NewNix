{ ... }:
{
  flake.nixosModules.kde =
    { pkgs, ... }:
    {
      config = {
        services = {
          desktopManager.plasma6.enable = true;
          #displayManager.sddm = {
          #  enable = true;
          #  wayland.enable = true;
          #};
          displayManager.plasma-login-manager = {
            enable = true;
          };
        };
        xdg.portal = {
          enable = true;
        };
        hardware.graphics = {
          enable = true;
          enable32Bit = true;
        };
        environment.systemPackages = with pkgs.kdePackages; [
          #kate
          #dolphin
          #konsole
          #ark
          #gwenview
          #spectacle
          #systemsettings
        ];
        environment.plasma6.excludePackages = with pkgs.kdePackages; [
          discover
          khelpcenter
          elisa
          plasma-browser-integration
        ];
        # Needed for Home Manager dconf.settings to activate cleanly on NixOS.
        programs.dconf.enable = true;
        sys.desktop.desktop = true;
      };
    };
}

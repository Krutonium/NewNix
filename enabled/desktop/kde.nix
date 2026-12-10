{ ... }:
{
  flake.nixosModules.kde =
    { pkgs, ... }:
    {
      config = {
        services = {
          desktopManager.plasma6.enable = true;
          displayManager.sddm = {
            enable = true;
            wayland.enable = true;
          };
        };
        xdg.portal = {
          enable = true;
        };
        hardware.graphics = {
          enable = true;
          enable32Bit = true;
        };
        environment.systemPackages = with pkgs; [
          kdePackages.kate
          kdePackages.dolphin
          kdePackages.konsole
          kdePackages.ark
          kdePackages.gwenview
          kdePackages.spectacle
          kdePackages.systemsettings
        ];
        # Needed for Home Manager dconf.settings to activate cleanly on NixOS.
        programs.dconf.enable = true;
        sys.desktop.desktop = true;
      };
    };
}

{ inputs, ... }:
{
  flake.nixosModules.boot =
    { pkgs, ... }:
    {
      boot = {
        loader = {
          efi = {
            efiSysMountPoint = "/boot";
            canTouchEfiVariables = true; # Let it use the default paths for compat
          };
          systemd-boot = {
            enable = true;
            memtest86.enable = true;
          };
          timeout = 0;

        };
      };
      environment.systemPackages = [ pkgs.plymouth ];
      boot.plymouth = {
        enable = true;
        theme = "nixos-chase-glitch"; # or "nixos-chase-glitch"
        themePackages = [
          inputs.plymouth-nixos-chase.packages.${pkgs.stdenv.hostPlatform.system}.plymouth-nixos-chase-glitch
        ];
      };
      #theme = lib.mkForce "bgrt";
      #        theme = lib.mkForce "pixels";
      #        themePackages = [
      #          (pkgs.adi1090x-plymouth-themes.override {
      #            selected_themes = [ "pixels" ];
      #          })
      #        ];
      #        win98se.label = {
      #          mode = "custom";
      #          text = "2000";
      #        };
    };
}

{ lib, ... }:
{
  flake.nixosModules.desktopOption = {
    options.sys.desktop.desktop = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether a desktop environment is installed on this system.";
    };
  };
}

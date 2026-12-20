{ ... }:
{
  flake.lib.homeModules.packages-server =
    { osConfig, pkgs, lib, ... }:
    {
      config = lib.mkIf (!osConfig.sys.desktop.desktop) {
        home.packages = [ pkgs.atuin ];
      };
    };
}

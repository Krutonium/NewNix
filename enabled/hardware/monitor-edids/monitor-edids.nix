{ self, ... }:
{
  flake.nixosModules.monitor-edids =
    { pkgs, ... }:
    {
      hardware.display.edid.packages = [
        (pkgs.runCommand "monitor-edids" { } ''
          install -Dm444 ${./left.bin}   $out/lib/firmware/edid/left.bin
          install -Dm444 ${./center.bin} $out/lib/firmware/edid/center.bin
          install -Dm444 ${./right.bin}  $out/lib/firmware/edid/right.bin
        '')
      ];

      hardware.display.outputs."DP-1".edid = "left.bin";   # x = 0
      hardware.display.outputs."DP-3".edid = "center.bin"; # x = 1920
      hardware.display.outputs."DP-2".edid = "right.bin";  # x = 3840
    };
}

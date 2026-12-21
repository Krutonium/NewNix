{ inputs, ... }:
{
  flake.overlays.tack = final: prev: {
    tack = inputs.tack.packages.x86_64-linux.tack;
  };
}

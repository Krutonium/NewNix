{ inputs, ... }:
{
  flake.overlays.yapfast = final: prev: {
    yapfast = inputs.yapfast.packages.x86_64-linux.yapfast;
  };
}
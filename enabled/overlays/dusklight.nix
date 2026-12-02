{ ... }: {
  flake.overlays.dusklight = final: prev: {
    # nixpkgs ships the binary unstripped (~500 MiB); strip it down.
    dusklight = prev.dusklight.overrideAttrs (_: {
      dontStrip = false;
      stripAllList = [ "share" ];
    });
  };
}

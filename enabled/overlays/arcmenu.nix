{ inputs, ... }:
{
  # Remove when https://github.com/NixOS/nixpkgs/pull/588459 is merged
  flake.overlays.arcmenu = final: prev: {
    gnomeExtensions = prev.gnomeExtensions // {
      arcmenu = inputs.nixpkgs-arcmenu.legacyPackages.${final.stdenv.hostPlatform.system}.gnomeExtensions.arcmenu;
      # nixpkgs keeps an alias for the old name, so point it at the same package
      arc-menu = inputs.nixpkgs-arcmenu.legacyPackages.${final.stdenv.hostPlatform.system}.gnomeExtensions.arcmenu;
    };
  };
}
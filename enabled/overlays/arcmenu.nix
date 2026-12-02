{ inputs, ... }:
{
  flake.overlays.arcmenu = final: prev: {
    gnomeExtensions = prev.gnomeExtensions // {
      arcmenu = inputs.nixpkgs-arcmenu.legacyPackages.${final.stdenv.hostPlatform.system}.gnomeExtensions.arcmenu;
      # nixpkgs keeps an alias for the old name, so point it at the same package
      arc-menu = inputs.nixpkgs-arcmenu.legacyPackages.${final.stdenv.hostPlatform.system}.gnomeExtensions.arcmenu;
    };
  };
}
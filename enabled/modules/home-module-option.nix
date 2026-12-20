{ lib, config, ... }: {
  # Place home-manager modules under lib.homeModules (a recognized flake output)
  # instead of a top-level homeModules output, which Nix/Lix warns about as unknown.
  options.flake.lib.homeModules = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.unspecified;
    default = { };
  };

  config.flake.lib.homeModules = { };
}

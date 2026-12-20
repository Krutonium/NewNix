# flake.nix
{
  outputs =
    { self, ... }@args:
    let
      inputs = (import ./.tack) { overrides = args.tackOverrides or { }; };
    in
    inputs.flake-parts.lib.mkFlake {
      inputs = inputs // { inherit self; };
    } (inputs.import-tree ./enabled);
}
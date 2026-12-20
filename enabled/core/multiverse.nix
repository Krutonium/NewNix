{ inputs, ... }:
{
  _module.args.mv = inputs.multiverse.lib.mkMultiverse {
    system = "x86_64-linux";
    config = {
      allowUnfree = true;
      allowUnfreePredicate = _pkg: true;
      allowInsecurePredicate = pkg: builtins.elem (inputs.nixpkgs.lib.getName pkg) [ "rider" ];
    };
  };
}

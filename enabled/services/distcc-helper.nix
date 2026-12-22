{ ... }: {
  flake.nixosModules.distcc-helper = { config, lib, ... }:
    let
      isRouter = config.networking.hostName == "uWebServer";
      cfg = config.services.distccd;
    in
    {
      services.distccd = {
        enable = true;
        allowedClients = [ "127.0.0.1" "10.0.0.0/24" ];
        nice = 10;
        stats.enable = true;
        openFirewall = !isRouter;
      };

      networking.firewall.interfaces.br0.allowedTCPPorts =
        lib.mkIf isRouter [ cfg.port cfg.stats.port ];
    };
}

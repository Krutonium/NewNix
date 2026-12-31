{ ... }:
{
  flake.nixosModules.proper-wait-online =
    { lib, pkgs, ... }:
    {
      systemd.services.proper-wait-online = {
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];

        preStart = ''
          until ${lib.getExe pkgs.curl} --silent --head --max-time 5 --output /dev/null https://cache.nixos.org; do
            echo "Waiting for internet access..."
            sleep 5
          done
        '';

        # Don't let systemd give up while we're still waiting
        serviceConfig.TimeoutStartSec = "infinity";
      };
    };
}
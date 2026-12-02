{ ... }:
{
  flake.nixosModules.avahi =
    { ... }:
    {
      services.avahi = {
        enable = true;
        openFirewall = true;
        settings.publish = {
          disable-publishing = false;
          disable-user-service-publishing = false;
          publish-addresses = true;
          publish-workstation = true;
          publish-domain = true;
          publish-hinfo = true;
        };
      };
    };
}

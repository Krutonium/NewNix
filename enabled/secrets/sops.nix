{ ... }:
{
  flake.nixosModules.sops =
    { config, ... }:
    {
      sops = {
        defaultSopsFile = ./secrets.yaml;
        defaultSopsFormat = "yaml";
        age = {
          keyFile = "/home/krutonium/.ssh/sopsKey.txt";
          sshKeyPaths = [ ];
        };
        secrets = {
          github_token = {
            owner = "krutonium";
          };
        };
        templates."nix-access-tokens.conf" = {
          content = ''
            access-tokens = github.com=${config.sops.placeholder."github_token"}
          '';
          owner = "root";
          group = "krutonium";
          mode = "0440";
        };
      };
    };
}

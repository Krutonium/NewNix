{ inputs, ... }:
{
  flake.nixosModules.nix-settings =
    { config, lib, pkgs, ... }:
    {
      virtualisation.vmVariant = {
        virtualisation.forwardPorts = [
          {
            from = "host";
            host.port = 2222;
            guest.port = 22;
          }
        ];
        nix.gc.automatic = lib.mkForce false;
        systemd.services.nix-gc.enable = lib.mkForce false;
      };
      nix = {
        package = pkgs.lixPackageSets.stable.lix;
        settings = {
          require-sigs = false;
          auto-optimise-store = true;
          trusted-users = [ "@wheel" ];
          min-free = 50 * 1000 * 1000 * 1000;
          #download-buffer-size = 524288000;
          builders-use-substitutes = true;
          connect-timeout = 2;
          download-attempts = 3;
          system-features = [
            "i686-linux"
            "x86_64-linux"
            "big-parallel"
            "kvm"
            "gccarch-x86-64-v3"
          ];
          substituters = [
            "https://cache.nixos-cuda.org"
            #"https://attic.xuyh0120.win/lantian"
            "https://cache.krutonium.ca/KruCache?priority=1"
            "https://jovian-nixos.cachix.org"
          ];
          trusted-public-keys = [
            "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
            #"lantian:EeAUQ+W+6r7EtwnmYjeVwx5kOGEBpjlBfPlzGlTNvHc="
            "KruCache:iDgMvjBS9EN4/Zy3jYLFkER3UpmBw2FnYm0q9f23csw="
            "jovian-nixos.cachix.org-1:mAWLjAxLNlfxAnozUjOqGj4AxQwCl7MXwOfu7msVlAo="
          ];
          fallback = true;
        };
        # Map all Flake Inputs to Registry Entries.
        registry =
          (lib.mapAttrs (_: value: { flake = value; }) (
            lib.filterAttrs (
              name: value: !(lib.hasPrefix "_" name) && lib.isAttrs value && value ? outPath
            ) inputs
          ))
          // {
            nixpkgs.flake = inputs.nixpkgs;
          };
        nixPath = lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;
        gc = {
          automatic = true;
          options = "--delete-older-than 3d";
          dates = "weekly";
        };
        extraOptions = ''
          experimental-features = nix-command flakes
          extra-platforms = x86_64-linux i686-linux
          !include ${config.sops.templates."nix-access-tokens.conf".path}
        '';
        distributedBuilds = lib.mkDefault false;
        buildMachines = [
          {
            hostName = "uWebServer";
            system = "x86_64-linux";
            protocol = "ssh";
            sshUser = "krutonium"; # optional if same username
            maxJobs = 2;
            speedFactor = 1;
            supportedFeatures = [
              "nixos-test"
              "benchmark"
              "big-parallel"
              "kvm"
              "gccarch-x86-64-v3"
            ];
            systems = [
              "x86_64-linux"
              "i686-linux"
            ];
          }
          {
            hostName = "uGamingPC";
            system = "x86_64-linux";
            protocol = "ssh";
            sshUser = "krutonium"; # optional if same username
            maxJobs = 4;
            speedFactor = 10;
            supportedFeatures = [
              "nixos-test"
              "benchmark"
              "big-parallel"
              "kvm"
              "gccarch-x86-64-v3"
            ];
            systems = [
              "x86_64-linux"
              "i686-linux"
            ];
          }
          {
            hostName = "uServerHost";
            system = "x86_64-linux";
            protocol = "ssh";
            sshUser = "krutonium"; # optional if same username
            maxJobs = 16;
            speedFactor = 6;
            supportedFeatures = [
              "nixos-test"
              "benchmark"
              "big-parallel"
              "kvm"
              "gccarch-x86-64-v3"
            ];
            systems = [
              "x86_64-linux"
              "i686-linux"
            ];
          }
        ];
      };
    };
}

{
  inputs,
  self,
  mv,
  ...
}:
{
  flake.nixosConfigurations.uServerHost = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit mv; };
    modules = with self.nixosModules; [
      uServerHostModule
      avahi
      boot
      common
      #distcc-helper
      krutonium
      sops
      ssh
      minecraftServers
      minecraftServerData
      ut99
      palworld
      root
      #ollama_host
      llama-cpp
      attic
      satisfactory
      hytale
      zswap
      overte-server
      #obs-relay
      steam
      #moonshine
    ];
  };

  flake.nixosModules.uServerHostModule =
    { config, pkgs, ... }:
    let
      kernel = pkgs.linuxPackages;
      btrfsDisk = "/dev/disk/by-label/WorkDisk";
      Hostname = "uServerHost";
    in
    {
      boot.kernelModules = [ "nct6775" ];
      networking = {
        hostName = Hostname;
        hostId = "e8501831";
        networkmanager.enable = true;
      };

      boot = {
        kernelPackages = kernel;
        kernelParams = [ "mitigations=off" ];
      };

      nix = {
        daemonCPUSchedPolicy = "idle";
        settings = {
          cores = 16;
          max-jobs = 16;
          system-features = [ "gccarch-znver1" ];
        };
      };
      services.satisfactory = {
        enable = false;
        dataDir = "/servers/satisfactory";
        address = "10.0.0.3";
        port = 8000;
        reliablePort = 8888;
      };
      services.hytale = {
        enable = true;
        dataDir = "/servers/Hytale";
        user = "minecraft";
        group = "minecraft";
        javaPackage = pkgs.jdk25;
        jvmOpts = [ "-Xmx8G" ];
        port = 5520;
        openFirewall = true;
      };
      # The palworld user is only created while the service is enabled, so
      # only declare the secret (and point the service at it) in that case.
      sops.secrets.palworld_admin_password = pkgs.lib.mkIf config.services.palworld.enable {
        owner = "palworld";
        mode = "0400";
      };
      services.palworld = {
        enable = true; # off for now
        dataDir = "/servers/palworld";
        adminPasswordFile = pkgs.lib.mkIf config.services.palworld.enable
          config.sops.secrets.palworld_admin_password.path;
        publicLobby = true;
      };
      services.overte-server.enable = false;
      services.overte-server.backend = "docker";
      services.overte-server.openFirewall = true;
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware = {
        graphics.enable = true;
        cpu.amd.updateMicrocode = true;

        nvidia = {
          powerManagement.enable = true;
          package = pkgs.nvidia-patch.auto-patch (kernel.nvidiaPackages.legacy_580);
          prime.offload.enable = false;
          open = false;
          nvidiaSettings = false;
          modesetting.enable = true;
          nvidiaPersistenced = true;
        };
      };
      nixpkgs.config.cudaSupport = true;

      swapDevices = [
        {
          device = "/dev/disk/by-partuuid/c7fd54ef-b439-4b34-adf1-13e9392c7f3f";
          priority = 1;
          discardPolicy = "both";
        }
        {
          device = "/dev/disk/by-partuuid/54e1603d-4c12-41c8-934b-06c81e4f8499";
          priority = 1;
          discardPolicy = "both";
        }
      ];

      fileSystems = {
        "/boot" = {
          device = "/dev/disk/by-label/BOOT";
          fsType = "vfat";
        };
        "/btrfs" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [ "compress=zstd:15" ];
        };
        "/home" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=Home"
          ];
          neededForBoot = true;
        };
        "/servers/starbound" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=starbound"
          ];
        };
        "/servers/AtM9" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=AtM9"
          ];
        };
        "/servers/AoF7" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=AoF7"
          ];
        };
        "/servers/snapshots" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=snapshots"
          ];
        };
        "/servers/vanilla" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=vanilla"
          ];
        };
        "/servers/AtM10_Sky" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=AtM10_Sky"
          ];
        };
        "/servers/create_chronicles" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=create_chronicles"
          ];
        };
        "/servers/Hytale" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=Hytale"
          ];
        };
        "/servers/FTBSkies" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=FTBSkies"
          ];
        };
        "/servers/StoneBlock4" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=StoneBlock4"
          ];
        };
        "/servers/satisfactory" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=satisfactory"
          ];
        };
        "/servers/palworld" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=palworld"
          ];
        };
        "/backups" = {
          device = "/dev/disk/by-label/Backups";
          fsType = "ext4";
        };
        "/" = {
          device = "/dev/disk/by-label/root";
          fsType = "ext4";
        };
        "/attic" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=attic"
          ];
        };
        "/var/lib/llama-models" = {
          device = btrfsDisk;
          fsType = "btrfs";
          options = [
            "noatime"
            "compress=zstd:15"
            "subvol=llama-models"
          ];
        };
      };
    };
}

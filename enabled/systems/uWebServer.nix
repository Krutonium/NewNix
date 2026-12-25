{
  inputs,
  self,
  mv,
  ...
}:
{
  flake.nixosConfigurations.uWebServer = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit mv; };
    modules = with self.nixosModules; [
      uWebServerModule
      router
      avahi
      blog
      #clamav
      ddns
      #distcc-helper
      rtorrent
      forgejo
      nextcloud
      nginx
      plex
      jellyfin
      postgresql
      searx
      ssh
      boot
      common
      krutonium
      kea
      gryphon
      nevvy
      root
      sops
      matrix
      InternetRadio2Computercraft
      unifiedChatOverlay
      minecraftPortForwards
      minecraftServerData
      palworld
      hytale
      fileHosting
      userIds
      #simpleCpuGovernor
      satisfactory
      zswap
      wan-watchdog
      wol-switch-fleet
    ];
  };

  flake.nixosModules.uWebServerModule =
    {
      pkgs,
      lib,
      modulesPath,
      ...
    }:
    let
      kernel = pkgs.linuxPackages;

      btrs = [
        {
          subvol = "home";
          mountPoint = "/home";
        }
        {
          subvol = "nix";
          mountPoint = "/nix";
        }
        {
          subvol = "configuration";
          mountPoint = "/etc/nixos";
        }
        {
          subvol = "postgres";
          mountPoint = "/var/lib/postgresql";
        }
        {
          subvol = "matrix-synapse";
          mountPoint = "/var/lib/matrix-synapse";
        }
        {
          subvol = "gitea";
          mountPoint = "/var/lib/forgejo";
          nodatacow = true;
        }
        {
          subvol = "gitea";
          mountPoint = "/var/lib/gitea";
          nodatacow = true;
        }
        {
          subvol = "nextcloud";
          mountPoint = "/var/lib/nextcloud";
        }
        {
          subvol = "transmission";
          mountPoint = "/transmission";
          nodatacow = true;
        }
        {
          subvol = "transmission-db";
          mountPoint = "/var/lib/transmission";
          nodatacow = true;
        }
        {
          subvol = "sshd";
          mountPoint = "/etc/ssh";
        }
        {
          subvol = "acme";
          mountPoint = "/var/lib/acme";
        }
        {
          subvol = "plex";
          mountPoint = "/var/lib/plex";
        }
        {
          subvol = "root";
          mountPoint = "/root";
        }
        {
          subvol = "libvirt";
          mountPoint = "/var/lib/libvirt";
          nodatacow = true;
        }
        {
          subvol = "rustdesk";
          mountPoint = "/var/lib/private/rustdesk";
        }
        {
          subvol = "www";
          mountPoint = "/var/www";
        }
        {
          subvol = "samba";
          mountPoint = "/var/lib/samba";
        }
        {
          subvol = "rtorrent";
          mountPoint = "/var/lib/rtorrent";
        }
        {
          subvol = "zerotier";
          mountPoint = "/var/lib/zerotier-one";
        }
        {
          subvol = "autobrr";
          mountPoint = "/var/lib/private/autobrr";
        }
        {
          subvol = "aosp-clang";
          mountPoint = "/opt/aosp-clang";
        }
      ];
      btrfsUUID = "/dev/disk/by-uuid/a018b12f-6567-4edb-8026-be9292738b4d";
      btrfsFileSystems = builtins.listToAttrs (
        map (entry: {
          name = entry.mountPoint;
          value = {
            device = btrfsUUID;
            fsType = "btrfs";
            options = [
              "subvol=${entry.subvol}"
              "compress=zstd:8"
            ]
            ++ (if entry ? nodatacow && entry.nodatacow then [ "nodatacow" ] else [ ]);
          }
          // (if entry.mountPoint == "/home" then { neededForBoot = true; } else { });
        }) btrs
      );
    in
    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
      ];
      services.wan-watchdog.interface = "WAN";
      services.clamav.scanner.scanDirectories = [
        "/media"
        "/media2"
      ];
      services.wolSwitchFleet = {
        enable = true;
        host = "10.0.0.2";
        mac = "18:c0:4d:04:05:e7";
        user = "krutonium";
        identityFile = "/home/krutonium/.ssh/id_ed25519";
      };
      networking = {
        hostName = "uWebServer";
        hostId = "10e93c0a";
        firewall = {
          allowedTCPPorts = [
            25565
            25566
            50056
            9000
            2468
          ];
          allowedUDPPorts = [
            50056
            67
            68
          ];
        };
      };
      services.satisfactory = {
        enable = false; # server runs on uServerHost, not here
        portForward = {
          enable = true;
          destAddr = "10.0.0.3";
        };
        port = 7778;
        reliablePort = 8888;
      };
      services.palworld = {
        enable = false; # server runs on uServerHost, not here
        portForward = {
          enable = true;
          destAddr = "10.0.0.3";
        };
      };
      services.hytale = {
        enable = false; # server runs on uServerHost, not here
        portForward = {
          enable = true;
          destAddr = "10.0.0.3";
        };
        port = 5520;
      };
      services.beesd.filesystems.root = {
        spec = "UUID=${lib.removePrefix "/dev/disk/by-uuid/" btrfsUUID}";
        hashTableSizeMB = 512;
        verbosity = "info";
      };

      boot = {
        kernelPackages = kernel;
        tmp.useTmpfs = true;
        kernelParams = [
          "amdgpu.ppfeaturemask=0xffffffff"
          "mitigations=off"
          "amdgpu.runpm=0" # GPU doesn't reliably come back from sleep
        ];
        initrd.availableKernelModules = [
          "xhci_pci"
          "ahci"
          "usb_storage"
          "usbhid"
          "sd_mod"
          "amdgpu"
        ];
        initrd.kernelModules = [ ];
        kernelModules = [
          "kvm-intel"
          "wl"
        ];
        #extraModulePackages = [ config.boot.kernelPackages.broadcom_sta ];
        supportedFilesystems = [ "" ];
      };

      fileSystems = {
        "/" = {
          device = "root";
          fsType = "tmpfs";
          options = [
            "defaults"
            "size=16G"
            "mode=755"
          ];
        };
        "/persist" = {
          device = btrfsUUID;
          fsType = "btrfs";
          options = [ "compress=zstd:8" ];
        };
        "/boot" = {
          device = "/dev/disk/by-uuid/2604-D641";
          fsType = "vfat";
        };
        "/media" = {
          device = "/dev/disk/by-id/ata-HGST_HDN726060ALE614_K1G6YP2B-part3";
          fsType = "ext4";
          options = [
            "rw"
            "relatime"
            "nofail"
            "x-systemd.device-timeout=10"
          ];
        };
        "/media2" = {
          device = "/dev/disk/by-id/ata-WDC_WD60EDAZ-11U78B0_WD-WX92D622XA45-part1";
          fsType = "ext4";
          options = [
            "rw"
            "relatime"
            "nofail"
            "x-systemd.device-timeout=10"
          ];
        };
      }
      // btrfsFileSystems;

      hardware = {
        cpu.intel.updateMicrocode = true;
        graphics = {
          enable = true;
          extraPackages = with pkgs; [
            rocmPackages.clr.icd
            intel-compute-runtime
            intel-media-sdk
          ];
        };
      };

      swapDevices = [
        {
          device = "/media/swap";
          priority = 1;
          size = 8192;
        }
        {
          device = "/media2/swap";
          priority = 1;
          size = 8192;
        }
      ];
      services.xserver.videoDrivers = [ "amdgpu" ];
      powerManagement.cpuFreqGovernor = lib.mkDefault "powersave";
    };
}

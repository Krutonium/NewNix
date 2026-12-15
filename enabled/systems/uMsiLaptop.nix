{
  inputs,
  self,
  mv,
  ...
}:
{
  flake.nixosConfigurations.uMsiLaptop = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit mv; };
    modules = with self.nixosModules; [
      avahi
      boot
      common
      #gnome
      kde
      uMsiLaptopModule
      stylix
      krutonium
      steam
      sops
      pipewire
      ssh
      #pinpam
      gamemode
      root
      simpleCpuGovernor
      zswap
    ];
  };
  flake.nixosModules.uMsiLaptopModule =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      modProbeConfig = "options iwlwifi bt_coex_active=0";
      kernelModulesInitrd = [
        "i915"
        "kvm-intel"
      ];
      kernelModules = [
        "ec_sys"
        "msi-ec"
        "xhci_pci"
        "ehci_pci"
        "ahci"
        "sd_mod"
        "sr_mod"
        "rtsx_pci_sdmmc"
      ];
      #kernel = pkgs.cachyosKernels.linuxPackages-cachyos-bore-lto;
      kernel = pkgs.linuxPackages_latest;
      kernelParams = [
        "nouveau.config=NvClkMode=15" # Not using Nouveau ATM. Maybe someday?
        "mitigations=off"
        "loglevel=3" # Only KERN_ERR and above
        "rd.systemd.show_status=false"
        "rd.udev.log_level=3"
        "udev.log_priority=3"
        "vt.global_cursor_default=0"
        "i915.enable_psr=0"
        "i915.enable_rc6=0"
        "quiet"
        "splash"
      ];
    in
    {
      # No hardware TPM on this model: use swtpm via the vTPM proxy.
      #sys.pinpam.backend = "swtpm";

      boot = {
        extraModprobeConfig = modProbeConfig;
        initrd.kernelModules = kernelModulesInitrd;
        kernelModules = kernelModules;
        extraModulePackages = [ config.boot.kernelPackages.msi-ec ];
        kernelPackages = kernel;
        kernelParams = kernelParams;
      };
      systemd.targets = {
        sleep.enable = false;
        suspend.enable = false;
        hibernate.enable = false;
        hybrid-sleep.enable = false;
      };
      networking = {
        hostName = "uMsiLaptop";
        hostId = "185e48db";
        useNetworkd = true;
        networkmanager = {
          enable = true;
          # Keep the hardware MAC stable so the router's DHCP reservations match
          # (and don't randomize the MAC used for Wi-Fi scans).
          wifi = {
            macAddress = "preserve";
            scanRandMacAddress = false;
          };

          # Bond Ethernet and Wi-Fi into one active-backup interface so the
          # laptop keeps the same IP whether it is docked or on Wi-Fi.
          # Both links use the Ethernet MAC, which the router reserves as
          # 10.0.0.5, so DHCP returns 10.0.0.5 on either link.
          ensureProfiles = {
            environmentFiles = [ config.sops.templates."networkmanager-wifi.env".path ];
            profiles = {
              bond0 = {
                connection = {
                  id = "bond0";
                  type = "bond";
                  interface-name = "bond0";
                  autoconnect = "true";
                  autoconnect-priority = "100";
                  autoconnect-slaves = "1";
                };
                ethernet = {
                  cloned-mac-address = "d8:cb:8a:80:26:93";
                };
                bond = {
                  mode = "active-backup";
                  miimon = "100";
                  primary = "enp3s0";
                  fail_over_mac = "none";
                  primary_reselect = "always";
                  updelay = "200";
                };
                ipv4 = {
                  method = "auto";
                };
                ipv6 = {
                  method = "auto";
                  # Use a MAC-based DHCPv6 DUID so the router can match its
                  # MAC-keyed static reservation (fd00:beef::5) for this bond.
                  dhcp-duid = "ll";
                };
              };

              bond0-ethernet = {
                connection = {
                  id = "bond0-ethernet";
                  type = "ethernet";
                  interface-name = "enp3s0";
                  master = "bond0";
                  slave-type = "bond";
                  autoconnect = "true";
                  autoconnect-priority = "200";
                };
              };

              bond0-wifi = {
                connection = {
                  id = "bond0-wifi";
                  type = "wifi";
                  interface-name = "wlp5s0";
                  master = "bond0";
                  slave-type = "bond";
                  autoconnect = "true";
                  autoconnect-priority = "200";
                };
                wifi = {
                  mode = "infrastructure";
                  ssid = "Speedy-5G";
                };
                wifi-security = {
                  auth-alg = "open";
                  key-mgmt = "wpa-psk";
                  psk = "$WIFI_SPEEDY_PSK";
                };
              };
            };
          };
        };
      };

      # Re-run the profile generator when the bond profiles change so a
      # nixos-rebuild switch applies them without needing a reboot.
      systemd.services.NetworkManager-ensure-profiles.restartTriggers = [
        (builtins.hashString "sha256" (
          builtins.toJSON config.networking.networkmanager.ensureProfiles.profiles
        ))
        config.sops.secrets.wifi_speedy_psk.sopsFileHash
      ];

      # Inject the Wi-Fi PSK from sops into the declarative NM profile.
      sops.secrets.wifi_speedy_psk = { };
      sops.templates."networkmanager-wifi.env" = {
        content = ''WIFI_SPEEDY_PSK="${config.sops.placeholder.wifi_speedy_psk}"'';
        owner = "root";
        mode = "0400";
      };
      # Don't bother with the partial Vulkan Support on the iGPU
      environment.variables.VK_LOADER_DRIVERS_SELECT = "nvidia_*";
      systemd = {
        services = {
          "getty@tty1".enable = lib.mkDefault false;
          "autovt@tty1".enable = lib.mkDefault false;
          "NetworkManager-wait-online".enable = lib.mkForce false;
          "systemd-networkd-wait-online".enable = lib.mkForce false;
        };
        network.enable = true;
      };
      nix = {
        distributedBuilds = false;
      };
      swapDevices = [
        {
          device = "/dev/disk/by-label/swap";
          priority = 1;
          discardPolicy = "both";
        }
      ];
      hardware.graphics.enable = true;

      # NVIDIA driver configuration
      hardware.nvidia = {
        modesetting.enable = true;
        powerManagement.enable = true; # Runtime power management (suspend/resume)
        powerManagement.finegrained = true; # Turn GPU off when not in use (requires modesetting)
        open = false; # 950M requires proprietary driver
        nvidiaSettings = false;
        package = pkgs.nvidia-patch.auto-patch (kernel.nvidiaPackages.legacy_580);
        prime = {
          offload = {
            enable = true;
            enableOffloadCmd = true; # Provides `nvidia-offload` helper command
          };
          intelBusId = "PCI:0:2:0"; # Adjust to match your hardware
          nvidiaBusId = "PCI:1:0:0"; # Adjust to match your hardware
        };
      };
      nixpkgs.config.cudaSupport = true;
      services.simpleCpuGovernor = {
        target = lib.mkForce 40;
      };

      # Load nvidia driver for Xorg and Wayland
      services.xserver.videoDrivers = [
        "modesetting"
        "nvidia"
      ];

      fileSystems = {
        "/" = {
          device = "/dev/disk/by-label/root";
          fsType = "ext4";
        };
        "/boot" = {
          device = "/dev/disk/by-label/BOOT";
          fsType = "vfat";
          options = [
            "fmask=0022"
            "dmask=0022"
          ];
        };
        "/storage" = {
          device = "/dev/disk/by-uuid/3333f503-a70b-40b9-8037-8c226456bff4";
          fsType = "ext4";
          options = [
            "defaults"
            "nofail"
            "x-gvfs-show"
            "x-gvfs-name=Storage"
          ];
        };
        "/uWebServer" = {
          device = "krutonium@krutonium.ca:/";
          fsType = "sshfs";
          options = [
            "allow_other" # for non-root access
            "default_permissions"
            "idmap=user"
            "_netdev" # requires network to mount
            "x-systemd.automount" # mount on demand
            "uid=1002" # id -a
            "gid=100"
            "max_conns=20" # MOAR THREADS (when needed)
            "IdentityFile=/home/krutonium/.ssh/id_ed25519"
            # Handle connection drops better
            "ServerAliveInterval=2"
            "ServerAliveCountMax=2"
            "reconnect"
            "x-gvfs-show"
            "x-gvfs-name=uWebServer"
          ];
        };
        "/uServerHost" = {
          device = "root@10.3:/";
          fsType = "sshfs";
          options = [
            "allow_other" # for non-root access
            "default_permissions"
            "idmap=user"
            "_netdev" # requires network to mount
            "x-systemd.automount" # mount on demand
            "uid=1002" # id -a
            "gid=100"
            "max_conns=20" # MOAR THREADS (when needed)
            "IdentityFile=/home/krutonium/.ssh/id_ed25519"
            # Handle connection drops better
            "ServerAliveInterval=2"
            "ServerAliveCountMax=2"
            "reconnect"
            "x-gvfs-show"
            "x-gvfs-name=uServerHost"
          ];
        };
      };
    };
}

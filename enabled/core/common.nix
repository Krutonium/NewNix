{ inputs, self, ... }:
{
  flake.nixosModules.common =
    {
      config,
      lib,
      pkgs,
      mv,
      ...
    }:
    {
      imports = with self.nixosModules; [
        inputs.home-manager.nixosModules.home-manager
        inputs.stylix.nixosModules.stylix
        inputs.sops-nix.nixosModules.sops
        inputs.simple-cpu-governor.nixosModules.default
        inputs.nix-index-database.nixosModules.default
        #inputs.win98se-plymouth.nixosModules.default
        assets
        nix-settings
        scripts
        default-packages
        fonts
        hostKeys
        firefoxNvidiaOffload
        desktopOption
        proper-wait-online
      ];
      i18n = {
        defaultLocale = "en_CA.UTF-8";
        extraLocales = [ "en_US.UTF-8/UTF-8" ];
      };
      boot = {
        kernel.sysctl = {
          "fs.inotify.max_user_watches" = 1048576;
        };
        tmp.cleanOnBoot = true;
      };
      documentation.man.enable = false;
      nixpkgs.overlays = with inputs.self.overlays; [
        inputs.nvidia-patch.overlays.default
        InternetRadio2Computercraft
        hytale-launcher
        dusklight
        yapfast
        tack
      ];
      home-manager = {
        extraSpecialArgs = { inherit inputs mv; };
        useGlobalPkgs = true;
        useUserPackages = true;
      };
      environment.systemPackages = [
        pkgs.attic-client
        pkgs.hwdata
      ];
      nixpkgs = {
        config = {
          allowUnfree = true;
          nvidia.acceptLicense = true;
          allowUnfreePredicate = _pkg: true;
          # Do not globally mark broken packages as available: it made
          # matrix-synapse build pysaml2 as a test input. Use targeted
          # `problems.handlers.<pkg>.broken = "warn";` entries instead.
          # allowBroken = true;
          # allowBrokenPredicate = _pkg: true;
          allowInsecure = true;
          permittedInsecurePackages = [
            "intel-media-sdk-23.2.2"
          ];
        };
      };
      systemd.user.services.pipewire = {
        after = [
          "dbus.service"
          "dbus-broker.service"
        ];
      };
      virtualisation.vmVariant = {
        virtualisation = {
          memorySize = 8192;
          cores = 8;
          diskSize = 20480;
        };
      };
      systemd = {
        tmpfiles.rules =
          let
            username = "krutonium";
          in
          [
            "f+ /var/lib/AccountsService/users/${username}  0600 root root - [User]\\nIcon=/var/lib/AccountsService/icons/${username}\\n"
            "L+ /var/lib/AccountsService/icons/${username}  - - - - ${config.assets.profile}"
          ];
        network.wait-online.anyInterface = true;
      };

      services = {
        atd.enable = true;
        irqbalance.enable = true;
        fwupd.enable = true;
      };
      users.groups.media = { gid = 989; };
      programs = {
        direnv.enable = true;
        tack = {
          enable = true;
          nixConfTokens = true;
        };
        fuse = {
          enable = true;
          userAllowOther = true;
        };
        nix-ld = {
          enable = true;
          libraries = with pkgs; [
            icu
            openssl
            zlib
            stdenv.cc.cc.lib
            curl
            krb5
            lttng-ust
            libunwind
            fontconfig
            libx11
            libICE
            libSM
            libXext
            libXi
            libXrandr
            libXrender
            libXcursor
            libXfixes
            libXtst
          ];
        };
      };
      environment = {
        localBinInPath = true;
        homeBinInPath = true;
        shellAliases = {
          ls = "${lib.getExe pkgs.eza} --icons --git";
          cat = "${lib.getExe pkgs.bat}";
          top = "${lib.getExe pkgs.btop}";
          neofetch = "${lib.getExe pkgs.hyfetch}";
          please = "eval sudo \$history[1]";
        };
        variables = {
          EDITOR = "nano";
          VISUAL = "nano";
          __EGL_VENDOR_LIBRARY_DIRS = "/run/opengl-driver/share/glvnd/egl_vendor.d";
          OLLAMA_HOST = "http://10.3:11434";
        };
        sessionVariables = {
          #          GBM_BACKEND = "nvidia-drm";
          #          __GLX_VENDOR_LIBRARY_NAME = "nvidia";
        };
      };
      security = {
        polkit.enable = true;
        sudo.wheelNeedsPassword = false;
      };
      hardware = {
        enableAllFirmware = true;
        enableAllHardware = true;
        bluetooth.enable = true;
        usb-modeswitch.enable = true;
        steam-hardware.enable = true;
      };
      time = {
        hardwareClockInLocalTime = true;
        timeZone = "America/Toronto";
      };
      documentation.enable = false;
      nixpkgs.hostPlatform = {
        system = "x86_64-linux";
        #gcc.arch = "x86-64-v3"; Does not compile :(
      };
      system.stateVersion = "26.05";
    };
}

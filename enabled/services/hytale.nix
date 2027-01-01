{ ... }:
{
  flake.nixosModules.hytale =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      cfg = config.services.hytale;
    in
    {
      options.services.hytale = {
        enable = lib.mkEnableOption "Hytale dedicated server";

        dataDir = lib.mkOption {
          type = lib.types.str;
          default = "/servers/Hytale";
          description = "Directory containing the Hytale server installation.";
        };

        user = lib.mkOption {
          type = lib.types.str;
          default = "minecraft";
          description = "User account under which the server runs.";
        };

        group = lib.mkOption {
          type = lib.types.str;
          default = "minecraft";
          description = "Group under which the server runs.";
        };

        javaPackage = lib.mkOption {
          type = lib.types.package;
          default = pkgs.jdk25;
          description = "Java package used to run the server.";
        };

        assetsPath = lib.mkOption {
          type = lib.types.str;
          default = "./Server/Assets.zip";
          description = "Path to Assets.zip, relative to dataDir.";
        };

        jarPath = lib.mkOption {
          type = lib.types.str;
          default = "./Server/Server/HytaleServer.jar";
          description = "Path to the Hytale server jar, relative to dataDir.";
        };

        jvmOpts = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ "-Xmx8G" ];
          description = "JVM options passed to Java.";
        };

        extraArgs = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Extra arguments passed to the Hytale server.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 5520;
          description = "UDP port the Hytale server listens on.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to open the server port in the firewall.";
        };

        portForward = {
          enable = lib.mkEnableOption "nftables DNAT port forwarding for Hytale";
          destAddr = lib.mkOption {
            type = lib.types.str;
            description = "LAN IPv4 address to forward the Hytale port to";
            example = "10.0.0.3";
          };
          destAddr6 = lib.mkOption {
            type = lib.types.str;
            default = "fd00:beef::3";
            description = "LAN IPv6 address used when allowing forwarded traffic";
          };
        };
      };

      config = lib.mkMerge [
        (lib.mkIf cfg.enable {
          networking.firewall.allowedUDPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];

          systemd.services.hytale = {
            description = "Hytale Dedicated Server";
            wantedBy = [ "multi-user.target" ];
            after = [ "network-online.target" ];
            wants = [ "network-online.target" ];
            #requires = [ "proper-wait-online.service" ];

            path = [
              pkgs.bash
              pkgs.coreutils
              cfg.javaPackage
            ];

            script = ''
              exec ${lib.getExe cfg.javaPackage} \
                ${lib.escapeShellArgs cfg.jvmOpts} \
                -jar ${lib.escapeShellArg cfg.jarPath} \
                --assets ${lib.escapeShellArg cfg.assetsPath} \
                ${lib.escapeShellArgs cfg.extraArgs}
            '';

            serviceConfig = {
              User = cfg.user;
              Group = cfg.group;
              WorkingDirectory = cfg.dataDir;
              Restart = "always";
              RestartSec = "10s";
              # Hytale does not use RCON; give it time to flush/save on SIGTERM.
              TimeoutStopSec = "60s";
            };

            environment = {
              JAVA_HOME = cfg.javaPackage.home;
            };
          };
        })

        (lib.mkIf cfg.portForward.enable {
          networking.nat.forwardPorts = [
            {
              sourcePort = cfg.port;
              proto = "udp";
              destination = "${cfg.portForward.destAddr}:${toString cfg.port}";
            }
          ];

          networking.firewall.extraInputRules = ''
            ip6 daddr ${cfg.portForward.destAddr6} udp dport ${toString cfg.port} accept
          '';
        })
      ];
    };
}

{ ... }:
{
  flake.nixosModules.router =
    { lib, config, ... }:
    {
      networking.domain = "krutonium.ca";
      boot.kernel.sysctl = {
        "net.ipv4.conf.all.forwarding" = 1;
        "net.ipv6.conf.all.forwarding" = 1;
        "net.ipv6.conf.all.accept_ra" = 0;
        "net.ipv6.conf.all.autoconf" = 0;
        "net.ipv6.conf.all.use_tempaddr" = 0;
        "net.ipv6.conf.WAN.accept_ra" = 2;
        "net.ipv6.conf.WAN.autoconf" = 1;
      };

      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="net", ATTR{address}=="40:8d:5c:54:89:96", NAME="UNUSED"
        ACTION=="add", SUBSYSTEM=="net", ATTR{address}=="ac:16:2d:9a:17:c0", NAME="LAN0"
        ACTION=="add", SUBSYSTEM=="net", ATTR{address}=="ac:16:2d:9a:17:c1", NAME="LAN1"
        ACTION=="add", SUBSYSTEM=="net", ATTR{address}=="ac:16:2d:9a:17:c2", NAME="LAN2"
        ACTION=="add", SUBSYSTEM=="net", ATTR{address}=="ac:16:2d:9a:17:c3", NAME="WAN"
      '';

      networking.nftables.enable = true;
      networking.nftables.tables.block-quest = {
        family = "inet";
        content = ''
          chain forward {
            type filter hook forward priority filter; policy accept;
            # Meta Quest 3: LAN only, no internet
            ether saddr c0:dd:8a:43:98:db oifname "WAN" counter reject
          }
        '';
      };
      networking.firewall = {
        checkReversePath = "loose";
        trustedInterfaces = [ "br0" ];
        allowedUDPPorts = [
          546
          9993
        ];
        interfaces."br0" = {
          allowedTCPPorts = [
            53
            67
          ];
          allowedUDPPorts = [
            53
            67
            547
          ];
        };
        # extraInputRules for Minecraft IPv6 are now injected by minecraftPortForwards module
      };

      systemd.network = {
        enable = true;
        wait-online.enable = false;
        networks = {
          "10-wan" = {
            matchConfig.PermanentMACAddress = "ac:16:2d:9a:17:c3";
            networkConfig = {
              DHCP = "yes";
              IPv6AcceptRA = true;
            };
            dhcpV6Config = {
              UseDelegatedPrefix = true;
              WithoutRA = "solicit";
              PrefixDelegationHint = "::/60";
            };
            ipv6AcceptRAConfig = {
              UseAutonomousPrefix = true;
              UseOnLinkPrefix = true;
            };
            linkConfig.RequiredForOnline = "routable";
          };

          "20-br0" = {
            matchConfig.Name = "br0";
            networkConfig = {
              DHCPPrefixDelegation = true;
              IPv6SendRA = true;
              IPv6AcceptRA = false;
            };
            address = [
              "10.0.0.1/24"
              "fd00:beef::1/64"
            ];
            ipv6Prefixes = [
              { Prefix = "fd00:beef::/64"; }
            ];
            dhcpPrefixDelegationConfig = {
              Announce = true;
              SubnetId = "auto";
            };
            ipv6SendRAConfig = {
              EmitDNS = true;
              DNS = [ "fd00:beef::1" ];
              Managed = true;
            };
          };
        };
      };

      services.resolved.enable = false;
      networking = {
        useNetworkd = true;
        networkmanager.enable = lib.mkForce false;
        tempAddresses = "disabled";

        bridges."br0".interfaces = [
          "LAN0"
          "LAN1"
          "LAN2"
          #"VPN"
        ];

        nat = {
          enable = true;
          externalInterface = "WAN";
          internalInterfaces = [ "br0" ];
          internalIPs = [ "10.0.0.0/24" ];
          # forwardPorts for Minecraft are now injected by minecraftPortForwards module
          forwardPorts = [
            # UT99
            {
              sourcePort = 7777;
              proto = "udp";
              destination = "10.0.0.3:7777";
            }
            {
              sourcePort = 7776;
              proto = "udp";
              destination = "10.0.0.3:7776";
            }
            {
              sourcePort = 5520;
              proto = "udp";
              destination = "10.0.0.3:5520";
            }
            {
              sourcePort = 40102;
              proto = "tcp";
              destination = "10.0.0.3:40102";
            }
          ];
        };
      };

      services.dnsmasq = {
        enable = true;
        alwaysKeepRunning = true;
        settings = {
          local = [ "/krutonium.ca/" ];
          dhcp-leasefile = "/persist/dnsmasq.leases";
          interface = "br0";
          listen-address = "127.0.0.1,::1,10.0.0.1,fd00:beef::1";
          server = [
            "127.0.0.1#5335"
            "::1#5335"
          ];
          dhcp-range = [
            "10.0.0.2,10.0.0.254,5m"
            "::1000, ::ffff,constructor:br0,64,5m"
          ];
          dhcp-option = [
            "option:router,10.0.0.1"
            "option:classless-static-route,0.0.0.0/0,10.0.0.1,10.0.0.0/24,10.0.0.1"
          ];
          dhcp-host = [
            "ac:16:2d:9a:17:c5,uWebServer,10.0.0.1,[fd00:beef::1]"
            "18:C0:4D:04:05:E7,uGamingPC,10.0.0.2,[fd00:beef::2]"
            "30:9c:23:d3:06:fd,uServerHost,10.0.0.3,[fd00:beef::3]"
            "d8:cb:8a:80:26:93,uMsiLaptopW,10.0.0.5,[fd00:beef::5]"
            "14:EB:B6:58:A1:D4,Archer,10.0.0.7,[fd00:beef::7]"
            "b0:68:e6:97:f4:37,Printer,10.0.0.8,[fd00:beef::8]"
            "50:5A:65:61:DB:3B,deck,10.0.0.9,[fd00:beef::9]"
          ];
          address = [
            "/BRWB068E697F437.local/10.0.0.8"
            #"/${config.networking.domain}/10.0.0.1"
            #"/${config.networking.domain}/fd00:beef::1"
          ];
          no-hosts = true;
          host-record = [
            "${config.networking.domain},10.0.0.1,fd00:beef::1" # Apex Domain
            "uWebServer,uWebServer.${config.networking.domain},10.0.0.1,fd00:beef::1"
            "uWebServer.${config.networking.domain},10.0.0.1,fd00:beef::1"
            "uGamingPC.${config.networking.domain},10.0.0.2,fd00:beef::2"
            "uServerHost.${config.networking.domain},10.0.0.3,fd00:beef::3"
            "uMsiLaptop.${config.networking.domain},10.0.0.5,fd00:beef::5"
            "Archer.${config.networking.domain},10.0.0.7,fd00:beef::7"
          ]
          ++ (map (vhost: "${vhost},10.0.0.1,fd00:beef::1") (
            builtins.attrNames config.services.nginx.virtualHosts
          ));
        };
      };

      # Adblocking DNS
      services.blocky = {
        enable = true;
        settings = {
          ports.dns = 5335; # Listen on non-standard port; dnsmasq owns 53

          upstreams.groups.default = [
            "https://one.one.one.one/dns-query" # Cloudflare DoH
            "https://dns.google/dns-query" # Google DoH fallback
          ];

          bootstrapDns = {
            upstream = "https://one.one.one.one/dns-query";
            ips = [
              "1.1.1.1"
              "1.0.0.1"
            ];
          };

          blocking = {
            denylists = {
              ads = [
                "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts"
                "https://raw.githubusercontent.com/Krutonium/Krutonium/refs/heads/master/blockedomains.txt"
              ];
            };
            clientGroupsBlock = {
              default = [ "ads" ];
            };
          };

          caching = {
            minTime = "5m";
            maxTime = "30m";
            prefetching = true;
          };
        };
      };
#      systemd.network.netdevs."40-VPN" = {
#        netdevConfig = {
#          Name = "VPN";
#          Kind = "tap";
#        };
#        tapConfig = {
#          User = "openvpn";
#          Group = "openvpn";
#        };
#      };
#      services.openvpn.servers.lan = {
#        config = ''
#          dev VPN
#          dev-type tap
#          persist-tun
#          port 1194
#          proto udp
#
#          ca /run/secrets/openvpn/ca.crt
#          cert /run/secrets/openvpn/server.crt
#          key /run/secrets/openvpn/server.key
#          dh /run/secrets/openvpn/dh.pem
#
#          server-bridge 10.0.0.1 255.255.255.0 10.0.0.200 10.0.0.250
#
#          keepalive 10 60
#          persist-key
#          topology subnet
#
#          push "dhcp-option DNS 10.0.0.1"
#          push "route 10.0.0.0 255.255.255.0"
#
#          cipher AES-256-GCM
#          auth SHA256
#          tls-version-min 1.2
#
#          user openvpn
#          group openvpn
#        '';
#      };
#      sops.secrets = {
#        "openvpn_ca_crt" = {
#          sopsFile = ../secrets/openvpn.yaml;
#          path = "/run/secrets/openvpn/ca.crt";
#          owner = "openvpn";
#          group = "openvpn";
#        };
#        "openvpn_server_crt" = {
#          sopsFile = ../secrets/openvpn.yaml;
#          path = "/run/secrets/openvpn/server.crt";
#          owner = "openvpn";
#          group = "openvpn";
#        };
#        "openvpn_server_key" = {
#          sopsFile = ../secrets/openvpn.yaml;
#          path = "/run/secrets/openvpn/server.key";
#          owner = "openvpn";
#          group = "openvpn";
#          mode = "0400";
#        };
#        "openvpn_dh_pem" = {
#          sopsFile = ../secrets/openvpn.yaml;
#          path = "/run/secrets/openvpn/dh.pem";
#          owner = "openvpn";
#          group = "openvpn";
#        };
#      };
    };
}

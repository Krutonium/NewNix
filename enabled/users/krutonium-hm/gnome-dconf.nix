{ ... }:
{
  flake.lib.homeModules.gnome-dconf =
    {
      pkgs,
      lib,
      osConfig,
      mv,
      ...
    }:
    with lib.hm.gvariant;
    let
      superMenuLogo = "${osConfig.assets.superMenuLogo}";
      extensions = with pkgs.gnomeExtensions; [
        dash-to-panel
        ddterm
        status-tray
        mv.tip.gnomeExtensions.arcmenu
        #arcmenu
        no-overview
        gtile
        brightness-control-using-ddcutil
        compiz-windows-effect
        compiz-alike-magic-lamp-effect
        frostwave
        wack-sonoma-lockscreen
        #gnome-ext-hanabi # Black Screen
      ];
      extensionUuids = map (ext: ext.extensionUuid) extensions;
    in
    {
      config = lib.mkIf (osConfig.services.desktopManager.gnome.enable == true) {
        home.packages = [
          pkgs.gnome-tweaks
          pkgs.cascadia-code # Font
          pkgs.dconf-editor
        ]
        ++ extensions;
        dconf.settings = {
          "org/gnome/desktop/input-sources" = {
            sources = [
              (mkTuple [
                "xkb"
                "us"
                "custom+f13fix"
              ])
            ];
            xkb-options = [ "terminate:ctrl_alt_bksp" ];
          };
          "org/gnome/Console" = {
            use-system-font = false;
            custom-font = "Cascadia Mono 12";
          };
          "org/gnome/desktop/interface" = {
            clock-format = "12h";
            clock-show-settings = true;
            font-antialiasing = "rgba";
            font-hinting = "full";
            gtk-im-module = "gtk-im-context-simple";
          };

          "org/gnome/desktop/peripherals/touchpad" = {
            two-finger-scrolling-enabled = true;
            disable-while-typing = true;
          };
          "org/gnome/desktop/peripherals/mouse" = {
            accel-profile = "flat";
          };

          "org/gnome/desktop/privacy" = {
            disable-microphone = false;
          };
          "org/gnome/desktop/wm/preferences" = {
            num-workspaces = 1;
            visual-bell = false;
            visual-bell-type = "frame-flash";
            audible-bell = false;
            focus-new-windows = "smart";
            auto-raise = true;
            auto-raise-delay = 50;
          };

          "org/gnome/desktop/wm/preferences" = {
            button-layout = "appmenu:minimize,maximize,close";
            #titlebar-font = mainFont;
          };

          "org/gnome/gnome-system-monitor" = {
            current-tab = "resources";
            maximized = false;
            network-in-bits = true;
            network-total-in-bits = true;
            show-dependencies = false;
            show-whose-processes = "user";
            window-state = mkTuple [
              700
              551
            ];
          };

          "org/gnome/gnome-system-monitor/proctree" = {
            columns-order = [
              0
              1
              2
              3
              4
              6
              8
              9
              10
              11
              12
              13
              14
              15
              16
              17
              18
              19
              20
              21
              22
              23
              24
              25
              26
            ];
            sort-col = 8;
            sort-order = 0;
          };

          "org/gnome/mutter" = {
            attach-modal-dialogs = false;
            dynamic-workspaces = false;
            edge-tiling = true;
            focus-change-on-pointer-rest = true;
            overlay-key = "Super_L";
            workspaces-only-on-primary = true;
            experimental-features = [ "variable-refresh-rate" ];
          };

          "com/github/amezin/ddterm" = {
            ddterm-toggle-hotkey = [
              "Page_Down"
            ];
            panel-icon-type = "none";
            custom-font = "Cascadia Mono 12";
            use-system-font = false;
          };
          "org/gnome/settings-daemon/plugins/housekeeping" = {
            donation-reminder-enabled = false;
          };
          "org/gnome/settings-daemon/plugins/media-keys" = {
            control-center-static = "['']";
            mic-mute-static = "['']";
            battery-status-static = "['']";
            touchpad-off-static = "['']";
            touchpad-on-static = "['']";
            touchpad-toggle-static = "['']";
          };
          "org/gnome/shell" = {
            disabled-extensions = [ "apps-menu@gnome-shell-extensions.gcampax.github.com" ];
            enabled-extensions = extensionUuids;
            # favorite-apps = [ "org.gnome.Nautilus.desktop" "firefox.desktop" "element-desktop.desktop" "discord.desktop" "telegramdesktop.desktop" "org.polymc.PolyMC.desktop" "com.obsproject.Studio.desktop" "idea-ultimate.desktop" "rider.desktop" ];
            favorite-apps = [
              "org.gnome.Nautilus.desktop"
              "firefox.desktop"
            ];
            remember-mount-password = true;
            always-show-log-out = true;
          };
          "org/gnome/shell/extensions/display-brightness-ddcutil" = {
            button-location = 1;
            only-all-slider = true;
            position-system-menu = 3;
            show-all-slider = true;
            show-value-label = true;
          };
          "org/gnome/shell/extensions/status-tray" = {
            icon-mode = "original";
            icon-size = 17;
            overflow-enabled = false;
          };
          "org/gnome/shell/extensions/arcmenu" = {
            arc-menu-placement = "DTP";
            available-placement = [
              false
              true
              false
            ];
            menu-button-icon-size = 35;
            menu-button-icon = superMenuLogo;
            multi-monitor = true;
            hot-corners = "Disabled";
            menu-hotkey = "Super_L";
            override-hot-corners = true;
            hide-overview-on-startup = true;
            # [
            #   (mkDictionaryEntry [ "id" "gnome-extensions prefs arcmenu@arcmenu.com" ])
            #   (mkDictionaryEntry [ "name" "ArcMenu Settings" ])
            #   (mkDictionaryEntry [ "icon" "ArcMenu_ArcMenuIcon" ])
            # ]

            # nix run github:Krutonium/FindTheDesktop -- telegram
            pinned-apps = [
              [
                (mkDictionaryEntry [
                  "id"
                  "firefox.desktop"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "org.gnome.Nautilus.desktop"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "org.gnome.Console.desktop"
                ])
                (mkDictionaryEntry [
                  "icon"
                  "terminal"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "steam.desktop"
                ])
                (mkDictionaryEntry [
                  "icon"
                  "steam"
                ])
                (mkDictionaryEntry [
                  "name"
                  "Steam"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "org.telegram.desktop.desktop"
                ])
                (mkDictionaryEntry [
                  "icon"
                  "telegram"
                ])
                (mkDictionaryEntry [
                  "name"
                  "Telegram"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "signal.desktop"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "Fluffychat.desktop"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "vesktop.desktop"
                ])
                (mkDictionaryEntry [
                  "icon"
                  "dev.vencord.Vesktop"
                ])

              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "legcord.desktop"
                ])
                (mkDictionaryEntry [
                  "icon"
                  "discord"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "org.prismlauncher.PrismLauncher.desktop"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "com.obsproject.Studio.desktop"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "idea.desktop"
                ])
                (mkDictionaryEntry [
                  "name"
                  "IDEA"
                ])
                (mkDictionaryEntry [
                  "icon"
                  "idea"
                ])
              ]
              [
                (mkDictionaryEntry [
                  "id"
                  "rider.desktop"
                ])
                (mkDictionaryEntry [
                  "icon"
                  "rider"
                ])
              ]
            ];
          };
          "org/gnome/shell/extensions/monitor-brightness-volume" = {
            show-volume = false;
          };
          "org/gnome/shell/extensions/dash-to-panel" = {
            animate-appicon-hover-animation-extent = "{'RIPPLE': 4, 'PLANK': 4, 'SIMPLE': 1}";
            appicon-margin = 4;
            appicon-padding = 6;
            group-apps = false;
            group-apps-label-font-size = 14;
            group-apps-label-max-width = 0;
            hotkeys-overlay-combo = "TEMPORARILY";
            leftbox-padding = -1;
            panel-anchors = ''
              {"0":"MIDDLE","1":"MIDDLE","2":"MIDDLE"}
            '';
            panel-element-positions = ''
              {"0":[{"element":"showAppsButton","visible":false,"position":"stackedTL"},{"element":"activitiesButton","visible":false,"position":"stackedTL"},{"element":"leftBox","visible":true,"position":"stackedTL"},{"element":"taskbar","visible":true,"position":"stackedTL"},{"element":"centerBox","visible":true,"position":"centered"},{"element":"rightBox","visible":true,"position":"stackedBR"},{"element":"dateMenu","visible":true,"position":"stackedBR"},{"element":"systemMenu","visible":true,"position":"stackedBR"},{"element":"desktopButton","visible":true,"position":"stackedBR"}],"1":[{"element":"showAppsButton","visible":false,"position":"stackedTL"},{"element":"activitiesButton","visible":false,"position":"stackedTL"},{"element":"leftBox","visible":true,"position":"stackedTL"},{"element":"taskbar","visible":true,"position":"stackedTL"},{"element":"centerBox","visible":true,"position":"centered"},{"element":"rightBox","visible":true,"position":"stackedBR"},{"element":"dateMenu","visible":true,"position":"stackedBR"},{"element":"systemMenu","visible":true,"position":"stackedBR"},{"element":"desktopButton","visible":true,"position":"stackedBR"}],"2":[{"element":"showAppsButton","visible":false,"position":"stackedTL"},{"element":"activitiesButton","visible":false,"position":"stackedTL"},{"element":"leftBox","visible":true,"position":"stackedTL"},{"element":"taskbar","visible":true,"position":"stackedTL"},{"element":"centerBox","visible":true,"position":"centered"},{"element":"rightBox","visible":true,"position":"stackedBR"},{"element":"dateMenu","visible":true,"position":"stackedBR"},{"element":"systemMenu","visible":true,"position":"stackedBR"},{"element":"desktopButton","visible":true,"position":"stackedBR"}]}
            '';
            panel-lengths = ''
              {"0":100,"1":100,"2":100}
            '';
            panel-sizes = ''
              {"0":48,"1":48,"2":48}
            '';
            status-icon-padding = -1;
            tray-padding = -1;
            window-preview-title-position = "TOP";
            trans-panel-opacity = 0.5;
            trans-use-custom-opacity = true;
            trans-use-dynamic-opacity = true;
            trans-use-custom-gradient = true;
            trans-gradient-bottom-color = "#dc8add";
            trans-gradient-top-color = "#613583";
            stockgs-keep-dash = true; # Fix for overview on startup
          };
          "org/gnome/shell/extensions/frostwave" = {
            other-players = false;
            background-style = "glass";
            corner-radius = 25;
            panel-position = "center";
            widget-layer = "above";
            hide-when-inactive = true;
          };
          "org/gnome/shell/extensions/wack-lockscreen-clock" = {
            lockscreen-mode = "wack";
            cupertino-always-show-user = true;
            #lockscreen-wallpaper-path = wallPaper;
            prompt-animation = "rise";
            prompt-vibrancy = "acrylic";
          };

          "org/gnome/shell/weather" = {
            automatic-location = true;
            locations = "@av []";
          };

          "org/gnome/shell/world-clocks" = {
            locations = "@av []";
          };

          "org/gnome/tweaks" = {
            show-extensions-notice = false;
          };

          "org/gnome/desktop/background" = {
            color-shading-type = "solid";
            picture-opacity = 100;
            picture-options = "zoom";
            #picture-uri = wallPaper;
            #picture-uri-dark = wallPaper;
          };

          "org/gnome/desktop/interface" = {
            enable-hot-corners = false;
          };
          "org/gnome/desktop/notifications" = {
            show-in-lock-screen = false;
          };
        };
      };
    };
}

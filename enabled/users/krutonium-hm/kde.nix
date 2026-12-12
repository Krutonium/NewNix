{ ... }:
{
  flake.homeModules.kde =
    {
      config,
      lib,
      pkgs,
      osConfig,
      ...
    }:
    let
      # Stylix names KDE color schemes in PascalCase without separators,
      # e.g. "ia-dark" becomes "iADark".
      kdeColorScheme = lib.concatStrings (
        lib.filter lib.isString (builtins.split "[^a-zA-Z]" config.lib.stylix.colors.scheme)
      );

      # Pinned to the taskbar.
      taskbarApps = [
        "applications:firefox.desktop"
        "applications:org.kde.dolphin.desktop"
      ];

      # Start menu favourites: the taskbar apps, then everything else.
      pinnedApps = taskbarApps ++ map (id: "applications:${id}") [
        "org.kde.konsole.desktop"
        "steam.desktop"
        "org.telegram.desktop.desktop"
        "signal.desktop"
        "Fluffychat.desktop"
        "vesktop.desktop"
        "legcord.desktop"
        "org.prismlauncher.PrismLauncher.desktop"
        "com.obsproject.Studio.desktop"
        "intellij-idea.desktop"
        "rider.desktop"
      ];

      # Plasma scripting: launcher icon and taskbar pins. This finds the widgets
      # by type, so no machine-specific containment or applet IDs are needed.
      panelScript = pkgs.writeText "plasma-panel-setup.js" ''
        const pins = ${builtins.toJSON taskbarApps};
        const menus = ["org.kde.plasma.kickoff", "org.kde.plasma.kicker", "org.kde.plasma.kickerdash"];
        const taskbars = ["org.kde.plasma.icontasks", "org.kde.plasma.taskmanager"];

        panels().forEach(panel => {
          panel.widgets().forEach(widget => {
            widget.currentConfigGroup = ["General"];
            if (menus.indexOf(widget.type) !== -1) {
              widget.writeConfig("icon", "nix-snowflake");
              widget.reloadConfig();
            }
            if (taskbars.indexOf(widget.type) !== -1) {
              widget.writeConfig("launchers", pins);
              widget.reloadConfig();
            }
          });
        });
      '';

      setupPanel = pkgs.writeShellScript "plasma-panel-setup" ''
        set -e
        qdbus=${pkgs.kdePackages.qttools}/bin/qdbus

        $qdbus org.kde.plasmashell /PlasmaShell \
          org.kde.PlasmaShell.evaluateScript "$(< ${panelScript})"

        # Start menu favourites are stored by the activity manager.
        # Remove any that aren't listed. D-Bus has no way to list them, so
        # read its database and unlink through D-Bus.
        db="${config.xdg.dataHome}/kactivitymanagerd/resources/database"
        if [ -f "$db" ]; then
          ${pkgs.sqlite}/bin/sqlite3 -readonly -separator '|' "$db" \
            "SELECT usedActivity, targettedResource FROM ResourceLink
             WHERE initiatingAgent = 'org.kde.plasma.favorites.applications';" |
          while IFS='|' read -r activity resource; do
            case " ${lib.concatStringsSep " " pinnedApps} " in
              *" $resource "*) ;;
              *)
                $qdbus org.kde.ActivityManager /ActivityManager/Resources/Linking \
                  org.kde.ActivityManager.ResourcesLinking.UnlinkResourceFromActivity \
                  org.kde.plasma.favorites.applications "$resource" "$activity"
                ;;
            esac
          done
        fi

        for app in ${lib.escapeShellArgs pinnedApps}; do
          $qdbus org.kde.ActivityManager /ActivityManager/Resources/Linking \
            org.kde.ActivityManager.ResourcesLinking.LinkResourceToActivity \
            org.kde.plasma.favorites.applications "$app" :global
        done
      '';
    in
    {
      config = lib.mkIf (osConfig.services.desktopManager.plasma6.enable or false) {
        # HM's dconf module defaults to enabled on Linux, but make it explicit.
        dconf.enable = true;

        # Plasma records the active look-and-feel defaults here. A stale
        # BreezeLight entry from an earlier login otherwise overrides the
        # Stylix color scheme and leaves KDE with a light theme.
        xdg.configFile."kdedefaults/kdeglobals" = {
          force = true;
          text = ''
            [General]
            ColorScheme=${kdeColorScheme}
          '';
        };

        home.packages = [
          pkgs.kdePackages.yakuake
          pkgs.nixos-icons # Provides the nix-snowflake launcher icon
        ];

        # Apply the launcher icon and pinned apps once Plasma is running.
        systemd.user.services.plasma-panel-setup = {
          Unit = {
            Description = "Set up the Plasma launcher icon and pinned apps";
            After = [ "plasma-plasmashell.service" ];
            PartOf = [ "graphical-session.target" ];
          };
          Service = {
            Type = "oneshot";
            ExecStart = "${setupPanel}";
            # plasmashell's D-Bus interface may not be ready immediately.
            Restart = "on-failure";
            RestartSec = 2;
          };
          Install.WantedBy = [ "plasma-workspace.target" ];
        };

        # Native KDE/Plasma window buttons (minimize, maximize, close).
        # KWin uses: X=close, I=minimize, A=maximize, F=keep-above, etc.
        xdg.configFile."kwinrc" = {
          force = true;
          text = ''
            [org.kde.kdecoration2]
            ButtonsOnLeft=
            ButtonsOnRight=IAX

            # Disable edge barriers between displays.
            [EdgeBarrier]
            CornerBarrier=false
            EdgeBarrier=0

            # Night Light: 6500K during the day, 2500K at night.
            [NightColor]
            Active=true
            Mode=DarkLight
            DayTemperature=6500
            NightTemperature=2500

            [Plugins]
            magiclampEnabled=true
            squashEnabled=false
          '';
        };

        # Night Light location: Toronto, Canada. Use manual coordinates
        # instead of automatic geolocation.
        xdg.configFile."knighttimerc" = {
          force = true;
          text = ''
            [General]
            Source=Location

            [Location]
            Automatic=false
            Latitude=43.6532
            Longitude=-79.3832
          '';
        };

        # Special window rules, only on the laptop. These positions/sizes are
        # tailored to its internal display.
        xdg.configFile."kwinrulesrc" = lib.mkIf (osConfig.networking.hostName == "uMsiLaptop") {
          force = true;
          text = ''
            [4f4e45b9-a637-4d25-8f0d-5bb52471221c]
            Description=Application settings for org.telegram.desktop
            position=0,0
            positionrule=3
            size=450,1034
            sizerule=3
            wmclass=Telegram org.telegram.desktop
            wmclasscomplete=true
            wmclassmatch=1

            [6d2f0c25-3035-4b27-94f4-1fe70aea59cf]
            Description=Application settings for firefox
            fullscreenrule=3
            position=450,0
            positionrule=3
            size=1470,1034
            sizerule=3
            wmclass=firefox
            wmclassmatch=1

            [General]
            Order=6d2f0c25-3035-4b27-94f4-1fe70aea59cf,4f4e45b9-a637-4d25-8f0d-5bb52471221c
          '';
        };

        # Disable mouse acceleration for pointer devices.
        xdg.configFile."kcminputrc" = {
          force = true;
          text = ''
            [Mouse]
            XLbInptAccelProfileFlat=true
            XLbInptPointerAcceleration=0

            [Libinput][Defaults]
            PointerAccelerationProfile=1
            PointerAcceleration=0

            # Invert touchpad scrolling direction (natural scrolling).
            # IDs are the decimal vendor/product of the internal Elantech touchpad.
            [Libinput][2][14][ETPS/2 Elantech Touchpad]
            NaturalScroll=true
          '';
        };
        xdg.configFile."kxkbrc" = {
          force = true;
          text = ''
            [Layout]
            Options=fkeys:basic_13-24
            ResetOldOptions=true
          '';
        };

        # GTK apps don't follow KDE's titlebar button setting; configure them explicitly.
        gtk = {
          enable = true;
          gtk3.extraConfig = {
            "gtk-decoration-layout" = ":minimize,maximize,close";
          };
          gtk4.extraConfig = {
            "gtk-decoration-layout" = ":minimize,maximize,close";
          };
        };

        # Some GTK apps also read the GNOME WM preference.
        dconf.settings."org/gnome/desktop/wm/preferences".button-layout = ":minimize,maximize,close";

        # Quake/Doom-style drop-down terminal on PgDn.
        xdg.configFile."autostart/org.kde.yakuake.desktop" = {
          force = true;
          text = ''
            [Desktop Entry]
            Categories=Qt;KDE;System;TerminalEmulator;
            Comment=A drop-down terminal emulator based on KDE Konsole technology.
            Exec=${pkgs.kdePackages.yakuake}/bin/yakuake
            GenericName=Drop-down Terminal
            Icon=yakuake
            Name=Yakuake
            StartupWMClass=yakuake
            Terminal=false
            Type=Application
            X-DBUS-StartupType=Unique
            X-KDE-StartupNotify=false
          '';
        };

        # Autostart Steam (silent), Signal (tray), and Telegram (tray).
        xdg.configFile."autostart/steam.desktop" = {
          force = true;
          text = ''
            [Desktop Entry]
            Categories=Network;FileTransfer;Game;
            Comment=Application for managing and playing games on Steam
            Exec=steam %U -silent
            Icon=steam
            Name=Steam
            PrefersNonDefaultGPU=true
            StartupNotify=true
            Terminal=false
            Type=Application
            X-KDE-RunOnDiscreteGpu=true
          '';
        };

        xdg.configFile."autostart/signal.desktop" = {
          force = true;
          text = ''
            [Desktop Entry]
            Categories=Network;InstantMessaging;Chat;
            Comment=Private messaging from your desktop
            Exec=signal-desktop %U --start-in-tray --use-tray-icon
            Icon=signal-desktop
            Name=Signal
            StartupNotify=true
            StartupWMClass=signal
            Terminal=false
            Type=Application
          '';
        };

        xdg.configFile."autostart/org.telegram.desktop.desktop" = {
          force = true;
          text = ''
            [Desktop Entry]
            Categories=Chat;Network;InstantMessaging;Qt;
            Comment=New era of messaging
            Exec=Telegram -- %U -startintray
            Icon=org.telegram.desktop
            Name=Telegram
            StartupNotify=true
            StartupWMClass=TelegramDesktop
            Terminal=false
            Type=Application
          '';
        };

        # KDE PowerDevil: after 15 minutes idle, do nothing (no auto-sleep)
        # on AC, battery, and low battery; keep screen-off behavior.
        xdg.configFile."powerdevilrc" = {
          force = true;
          text = ''
            [AC][SuspendAndShutdown]
            AutoSuspendAction=0
            AutoSuspendIdleTimeoutSec=900
            PowerButtonAction=16

            [Battery][SuspendAndShutdown]
            AutoSuspendAction=0
            AutoSuspendIdleTimeoutSec=900
            PowerButtonAction=16

            [LowBattery][SuspendAndShutdown]
            AutoSuspendAction=0
            AutoSuspendIdleTimeoutSec=900
          '';
        };

        # Set Yakuake's toggle shortcut to PgDn (keeps the default as secondary),
        # disable session restore (don't reopen windows on login), and add a
        # Ctrl+Shift+Esc shortcut for System Monitor.
        home.activation.configureKdeShortcuts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file kglobalshortcutsrc --group yakuake --key toggle-window-state "PgDown,F12,Open/Retract Yakuake"
          ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file kglobalshortcutsrc --group yakuake --key _k_friendly_name "Yakuake"
          ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file ksmserverrc --group General --key loginMode "emptySession"
          ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file kglobalshortcutsrc --group services --group org.kde.plasma-systemmonitor.desktop --key _launch "Ctrl+Shift+Esc,none,System Monitor"
        '';
      };
    };
}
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
        ];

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
            size=1470,1059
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

        # Set Yakuake's toggle shortcut to PgDn (keeps the default as secondary),
        # and disable session restore (don't reopen windows on login).
        home.activation.configureYakuakeShortcut = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file kglobalshortcutsrc --group yakuake --key toggle-window-state "PgDown,F12,Open/Retract Yakuake"
          ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file kglobalshortcutsrc --group yakuake --key _k_friendly_name "Yakuake"
          ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file ksmserverrc --group General --key loginMode "emptySession"
        '';
      };
    };
}

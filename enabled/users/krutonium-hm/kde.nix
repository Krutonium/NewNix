{ ... }:
{
  flake.homeModules.kde =
    {
      lib,
      pkgs,
      osConfig,
      ...
    }:
    {
      config = lib.mkIf (osConfig.services.desktopManager.plasma6.enable or false) {
        # HM's dconf module defaults to enabled on Linux, but make it explicit.
        dconf.enable = true;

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

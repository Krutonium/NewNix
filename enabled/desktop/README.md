# Desktop

Desktop environment configuration. GNOME and KDE Plasma (with SDDM) modules are available; most user customization is handled via Home Manager.

## Files

- `desktop-option.nix` - Defines `sys.desktop.desktop`, a shared flag indicating a desktop environment is installed
- `gnome.nix` - GNOME desktop environment setup (GDM)
- `kde.nix` - KDE Plasma 6 desktop environment setup (SDDM)
- `kwin-effects.md` - How to install/enable KWin (Plasma 6) effects declaratively (Burn-My-Windows example)
- `labwc.nix` - LabWC (Wayland compositor) setup/config (SDDM)

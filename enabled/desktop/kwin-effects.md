# Installing a KWin (Plasma 6) desktop effect declaratively (Burn-My-Windows example)

This documents how to install a **KWin 6** effect declaratively in this repo (Home Manager + Nix), using Burn-My-Windows "Hexagon" as the example. It also notes the gotcha we hit: the effect may appear selected but not animate until KWin/Plasma is restarted (logout/login is the reliable fix).

> Scope: Plasma 6 / KWin 6. Burn-My-Windows ships separate Plasma 5 and Plasma 6 builds. Use the `kwin6_*` assets.

## How KWin finds effects

KWin scans for effect packages in `share/kwin/effects/` (e.g. `~/.local/share/kwin/effects/<effect-id>/metadata.json`). In this repo, Home Manager manages `~/.local/share` via `xdg.dataFile`, so installing an effect is just linking its directory there.

For Burn-My-Windows, the per-effect Plasma 6 release asset (e.g. `kwin6_effect_hexagon.tar.gz`) unpacks to:
- `contents/`
- `metadata.json`

with `metadata.json` containing `"Id": "kwin6_effect_hexagon"` (and `"KPlugin" -> "Name": "Hexagon [Burn-My-Windows]"`).

## 1) Pick the effect and get a pinned hash

Find the release asset name/URL (example: latest release, Plasma 6 hexagon):

```sh
curl -sL https://api.github.com/repos/Schneegans/Burn-My-Windows/releases/latest \
  | grep -E '"tag_name"|"name".*kwin6|"browser_download_url".*kwin6' | head
# -> tag v49, asset kwin6_effect_hexagon.tar.gz
```

Prefetch and convert to a SRI hash (what `fetchzip` expects):

```sh
nix-prefetch-url --unpack "https://github.com/Schneegans/Burn-My-Windows/releases/download/v49/kwin6_effect_hexagon.tar.gz"
# prints the store path and a base32 sha256, e.g. 04xkjp...
nix hash to-sri --type sha256 04xkjpmxrawvzx1i5hs9q53n847yw79lcyknvk3bhcj5s5f6wjam
# -> sha256-VUluXNFFMrjG3HZ6RtPh/hBkR8FJwxJD/5ur3OuVsxM=
```

(You can also use `nix store prefetch-file --unpack --json <url>` to get the SRI hash directly.)

## 2) Install the effect declaratively (Home Manager)

In the Plasma/KDE Home Manager module (`enabled/users/krutonium-hm/kde.nix` in this repo), fetch the unpacked effect and link it into `~/.local/share/kwin/effects/<id>`:

```nix
{ ... }:
{
  flake.lib.homeModules.kde =
    { lib, pkgs, osConfig, ... }:
    let
      burnMyWindowsHexagon = pkgs.fetchzip {
        url = "https://github.com/Schneegans/Burn-My-Windows/releases/download/v49/kwin6_effect_hexagon.tar.gz";
        hash = "sha256-VUluXNFFMrjG3HZ6RtPh/hBkR8FJwxJD/5ur3OuVsxM=";
        stripRoot = false; # archive root already contains contents/ + metadata.json
      };
    in
    {
      config = lib.mkIf (osConfig.services.desktopManager.plasma6.enable or false) {
        # Install the effect where KWin scans for it.
        xdg.dataFile."kwin/effects/kwin6_effect_hexagon".source = burnMyWindowsHexagon;
      };
    };
}
```

Notes:
- `stripRoot = false` is important here because the tarball's top level is the effect contents (no single wrapping directory to strip).
- The directory name should match the effect id (`kwin6_effect_hexagon`).
- This is preferred over dropping it into `home.packages` because it guarantees the `~/.local/share/kwin/effects/<id>` layout KWin expects.

## 3) Enable/select the effect in `kwinrc`

This repo already force-manages `kwinrc`, so add the plugin enable key under `[Plugins]` in the existing `xdg.configFile."kwinrc".text`:

```nix
xdg.configFile."kwinrc" = {
  force = true;
  text = ''
    # ... existing kwinrc sections ...

    [Plugins]
    kwin6_effect_hexagonEnabled=true
  '';
};
```

The key is `<effect-id>Enabled=true` (here `kwin6_effect_hexagonEnabled=true`).

### Important: "exclusive open/close animation" effects

Hexagon declares `"X-KWin-Exclusive-Category": "toplevel-open-close-animation"`. That means it competes with other open/close animations. In our case, enabling the plugin made it show up and be selectable, but depending on the Plasma 6 build you may also need to select it as the active open/close animation in System Settings (Window Management → Desktop Effects / Animations). If enabling alone is not enough, confirm/set the active animation key in `kwinrc` for your system (inspect `~/.config/kwinrc` after selecting it in the GUI to capture the exact key).

## 4) Apply and restart KWin/Plasma

```sh
nboot   # or nswitch
```

Then **log out and back in** (reliable). Installing + enabling a JS/shader KWin effect often needs a KWin/Plasma restart before it actually animates; toggling it off/on in System Settings or `qdbus org.kde.KWin /KWin reconfigure` may work, but logout/login is the sure thing.

## 5) Verify

```sh
ls ~/.local/share/kwin/effects/kwin6_effect_hexagon/metadata.json
grep hexagon ~/.config/kwinrc
```

Then check System Settings → Window Management → Desktop Effects/Animations for "Hexagon [Burn-My-Windows]".

## Removing it

1. Remove the `xdg.dataFile."kwin/effects/kwin6_effect_hexagon"...` line and the `burnMyWindowsHexagon = pkgs.fetchzip { ... };` definition.
2. Remove `kwin6_effect_hexagonEnabled=true` from `kwinrc`.
3. `nboot`/`nswitch` and log out/in.

## Notes / lessons

- Confirm the effect id from the asset's `metadata.json` (`KPlugin.Id` / `X-KDE-PluginKeyword`) — the kwinrc key and install dir name must match it.
- The KWin 6 assets are the ones named `kwin6_effect_*.tar.gz` (or the combined `burn_my_windows_kwin6.tar.gz`). Do not use the Plasma 5 / GNOME packages for KWin 6.
- In this repo `kwinrc` is `force = true` (fully managed) — so plugin toggles must be declared there, not just changed in the GUI, or they’ll be overwritten on next activation.

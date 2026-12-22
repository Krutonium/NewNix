{ ... }:
{
  flake.lib.homeModules.packages-desktop =
    {
      osConfig,
      lib,
      pkgs,
      mv,
      ...
    }:
    let
      bottles = (mv.tip.bottles.override { removeWarningPopup = true; });
      hytaleWrapped = pkgs.symlinkJoin {
        name = "hytale";
        paths = [ pkgs.hytale-launcher ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/hytale-launcher \
            --set SDL_VIDEODRIVER x11 \
        '';
        # This fixes OBS-Gamecapture by forcing the game to run in x11 mode instead of Wayland
      };

      telegramPatched =
        let
          unwrapped = mv.tip.telegram-desktop.unwrapped.overrideAttrs (oldAttrs: {
            patches = (oldAttrs.patches or [ ]) ++ [
              ./patches/telegram/0001-Disable-advertisements.patch
              ./patches/telegram/0002-Disable-advertisements.patch
              ./patches/telegram/0003-Disable-advertisements.patch
              ./patches/telegram/0004-Disable-saving-restrictions.patch
              ./patches/telegram/0005-Disable-screenshot-protection.patch
            ];
          });
        in
        mv.tip.telegram-desktop.overrideAttrs (_: {
          unwrapped = unwrapped;
        });

      signalDesktop =
        if (osConfig.services.desktopManager.plasma6.enable or false) then
          pkgs.symlinkJoin {
            name = "signal-desktop";
            paths = [ pkgs.signal-desktop ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/signal-desktop \
                --add-flags "--password-store=kwallet6"

              # Ensure desktop launchers use the wrapped binary too.
              if [ -f $out/share/applications/signal.desktop ]; then
                rm -f $out/share/applications/signal.desktop
                cp ${pkgs.signal-desktop}/share/applications/signal.desktop $out/share/applications/signal.desktop
                chmod +w $out/share/applications/signal.desktop
                substituteInPlace $out/share/applications/signal.desktop \
                  --replace-fail "Exec=signal-desktop" "Exec=$out/bin/signal-desktop"
              fi
            '';
          }
        else
          pkgs.signal-desktop;
    in
    {
      config = lib.mkIf osConfig.sys.desktop.desktop {
        home.packages = [
          # Games
          mv.tip.eden
          bottles
          hytaleWrapped
          pkgs.dolphin-emu
          pkgs.shipwright
          pkgs._2ship2harkinian
          pkgs.appimage-run
          mv.tip.openrct2
          pkgs.prismlauncher
          pkgs.steam-run
          mv.tip.sgdboop
          pkgs.dusklight
          pkgs.satisfactorymodmanager

          # Media
          pkgs.ffmpeg-full
          pkgs.vlc
          pkgs.plezy
          pkgs.pear-desktop
          #pkgs.deluge
          pkgs.nextcloud-client

          # Utilities
          pkgs.btop-cuda
          pkgs.hyfetch

          # Shell
          pkgs.nvtopPackages.full
          pkgs.powerline-fonts
          #pkgs.trash-cli
          pkgs.unzip
          mv.tip.yt-dlp
          pkgs.atuin
          #mv.tip.ollama

          # Commuications
          pkgs.fluffychat
          telegramPatched
          signalDesktop
          #mv.tip.vesktop
          pkgs.yapfast
          pkgs.kdePackages.konversation
          #mv.tip.legcord
        ];

        programs = {
          obs-studio = {
            enable = true;
            plugins = with pkgs.obs-studio-plugins; [
              obs-multi-rtmp
              obs-vkcapture
              obs-backgroundremoval
              #distroav #NDI! It works!
            ];
            package = pkgs.obs-studio;
          };
          mangohud = {
            enable = true;
            enableSessionWide = false;
          };
          nix-index = {
            enable = true;
            enableFishIntegration = true;
          };
          gh.enable = true;
        };
        programs.man.enable = false;
        manual.manpages.enable = false; # Home Manager's own home-configuration.nix(5)
      };
    };
}

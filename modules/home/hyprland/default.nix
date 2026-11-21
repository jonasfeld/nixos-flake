{
  pkgs,
  lib,
  theme,
  ...
}: {
  imports = [./waybar ./stt.nix ./hyprlock.nix ./rofi.nix];

  # wallpaper is set by awww, not hyprpaper
  stylix.targets.hyprland.hyprpaper.enable = false;

  # polkit auth agent (needed e.g. for KeePassXC quick unlock)
  services.hyprpolkitagent.enable = true;

  # hyprtoolkit theme (used by hyprpolkitagent); no stylix target for it
  xdg.configFile."hypr/hyprtoolkit.conf".text = with theme.scheme.palette; let
    c = hex: "rgb(${lib.removePrefix "#" hex})";
  in ''
    background = ${c base00}
    base = ${c base01}
    alternate_base = ${c base02}
    text = ${c base05}
    bright_text = ${c base07}
    accent = ${c base0E}
    accent_secondary = ${c base0D}
    font_family_monospace = JetBrainsMono Nerd Font
    icon_theme = Papirus-${
      if theme.scheme.variant == "dark"
      then "Dark"
      else "Light"
    }
  '';

  services.swaync = {
    enable = true;
    # stylix borders both .notification.<urgency> and the nested .notification-content
    style = lib.mkAfter ''
      .notification-content { border: none; }
    '';
  };

  xdg.portal = {
    enable = true;
    configPackages = [pkgs.hyprland];
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      pkgs.xdg-desktop-portal-hyprland
    ];
  };

  home.packages = with pkgs; [
    wl-clipboard # command-line copy and paste
    networkmanagerapplet
    pavucontrol # program for sound settings
    hyprlock # locking the screen
    imagemagick # screenshots as screen locker
    hypridle # idle screen
    swaynotificationcenter # notification bar
    awww # wallpapers
    brightnessctl # light control
    libnotify # sending notifications
    playerctl # controlling the multimedia player
    pulseaudio # audiocontrol
    grimblast
    satty
    grim # screenshots
    slurp # screenshots (selection)
    copyq # clipboard history
    hyprcursor
    hyprmon # monitor config TUI
    (writeShellScriptBin "nosleep" ''
      # stop hypridle + block lid suspend until interrupted; hypridle restarts on exit
      # (SIGKILL can't be trapped: then run `systemctl --user start hypridle`)
      trap 'kill $pid 2>/dev/null; systemctl --user start hypridle.service' EXIT
      trap exit INT TERM HUP
      systemctl --user stop hypridle.service
      systemd-inhibit --what=handle-lid-switch --who=nosleep --why=nosleep sleep infinity &
      pid=$!
      wait $pid
    '')
  ];

  home.shellAliases.mon = "hyprmon";

  services.hypridle = {
    enable = true;
    settings = {
      general = {
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
        ignore_dbus_inhibit = false;
        lock_cmd = "${pkgs.util-linux}/bin/flock -n \"$XDG_RUNTIME_DIR/hyprlock.lock\" hyprlock";
        before_sleep_cmd = "${pkgs.util-linux}/bin/flock -n \"$XDG_RUNTIME_DIR/hyprlock.lock\" hyprlock";
      };

      listener = [
        {
          timeout = 10;
          on-timeout = "pidof hyprlock && hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
        }
        {
          timeout = 30;
          on-timeout = "pidof hyprlock && systemctl \"suspend\"";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
        }
        {
          timeout = 900;
          on-timeout = "${pkgs.util-linux}/bin/flock -n \"$XDG_RUNTIME_DIR/hyprlock.lock\" hyprlock";
        }
        {
          timeout = 920;
          on-timeout = "systemctl \"suspend\"";
        }
      ];
    };
  };

  programs.hyprlock = {
    enable = true;
    settings = {
      general = {
        hide_cursor = true;
        ignore_empty_input = true;
      };

      animations = {
        enabled = true;
        fade_in = {
          duration = 50;
          bezier = "easeOutQuint";
        };
        fade_out = {
          duration = 300;
          bezier = "easeOutQuint";
        };
      };

      background = [
        {
          path = "screenshot";
          blur_passes = 3;
          blur_size = 7;
        }
      ];
    };
  };

  services.awww.enable = true;

  systemd.user.services.awww-wallpaper = {
    Unit = {
      Description = "set awww wallpaper";
      After = ["awww.service"];
      Requires = ["awww.service"];
      PartOf = ["awww.service"];
    };
    Service = {
      Type = "oneshot";
      RemainAfterExit = true;
      Restart = "on-failure";
      RestartSec = 1;
      ExecStart = "${lib.getExe pkgs.awww} img ${theme.wallpaper}";
    };
    Install.WantedBy = ["awww.service"];
  };

  # Hyprland
  wayland.windowManager.hyprland = {
    enable = true;
    xwayland.enable = true;
    configType = "lua";
    extraLuaFiles = {
      generated = import ./hyprland.lua.nix {inherit pkgs lib theme;};
      hyprmon-supp = ''require("hyprmon")'';
    };
  };
}

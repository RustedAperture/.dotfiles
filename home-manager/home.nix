{
  config,
  pkgs,
  lib,
  ...
}: let
  hytale = pkgs.callPackage ../pkgs/hytale {inherit pkgs;};
  # WINEFSYNC=0: with fsync, winetricks' early wine calls randomly return empty and it aborts.
  # Steam finds proton-ge-bin through its own wrapper; protontricks only sees this variable.
  protontricks = pkgs.symlinkJoin {
    name = "protontricks";
    paths = [pkgs.protontricks];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      for bin in protontricks protontricks-launch; do
        wrapProgram $out/bin/$bin \
          --set WINEFSYNC 0 \
          --prefix STEAM_EXTRA_COMPAT_TOOLS_PATHS : ${pkgs.proton-ge-bin.steamcompattool}
      done
    '';
  };
in {
  imports = [
    ./apps/firefox
    ./apps/openlogi-update
    ./apps/zsh
    ./apps/vscode
    ./apps/xdg
  ];

  home = {
    username = "cameron";
    homeDirectory = "/home/cameron";
    stateVersion = "25.05";

    # Steam's FHS sandbox ignores Plasma's cursor setting; this exports
    # XCURSOR_THEME/SIZE and ~/.icons/default so X11 apps match KDE.
    pointerCursor = {
      enable = true;
      name = "breeze_cursors";
      package = pkgs.kdePackages.breeze;
      size = 24;
      x11.enable = true;
      gtk.enable = true;
    };

    sessionVariables = {
      STEAM_EXTRA_COMPAT_TOOLS_PATHS = "${config.home.homeDirectory}/.steam/root/compatibilitytools.d";
    };

    packages = with pkgs; [
      # System Utilities
      alejandra
      bash
      bat
      btop
      eza
      flatpak
      fastfetch
      home-manager
      openssl
      ripgrep
      gh

      # File Management & Screenshots
      baobab

      # Development Tools & Languages
      nixd

      # IDEs & Editors
      obsidian
      t3code-nightly

      # Communication
      discord

      # Photography
      rapidraw

      # Gaming
      heroic
      protonup-qt
      prismlauncher
      bs-manager

      # Themes & Appearance
      qogir-icon-theme

      #anydesk
      #calibre
      protontricks
    ];
  };

  sops = {
    age.keyFile = "/home/cameron/.config/sops/age/keys.txt";

    defaultSopsFile = "/home/cameron/.dotfiles/secrets/secrets.yaml";
    validateSopsFiles = false;

    secrets = {
      "cameron/private_key" = {
        path = "/home/cameron/.ssh/id_ed25519";
      };
      "cameron/public_key" = {
        path = "/home/cameron/.ssh/id_ed25519.pub";
      };
      "cameron/zipline" = {
        path = "/home/cameron/.config/zipline/token";
        mode = "0400";
      };
      "openrouter/env" = {};
    };
  };

  programs.ghostty = {
    enable = true;
    settings = {
      # io_uring's idle wait on the pty counts as iowait, which falsely reports
      # high IO pressure (T3 Code shows "Machine overloaded").
      async-backend = "epoll";
      background-opacity = 0.9;
      font-family = [
        "Berkeley Mono"
        "FiraCode Nerd Font Mono"
      ];
      theme = "Monokai Pro";
      # keyd sends Super+V as Shift+Insert, which Ghostty otherwise pastes from the primary selection.
      keybind = ["shift+insert=paste_from_clipboard"];
    };
  };

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Cameron Varley";
        email = "cam.avarley@gmail.com";
      };
    };
  };

  programs.hyfetch = {
    enable = true;
    settings = {
      backend = "fastfetch";
      preset = "pansexual";
      mode = "rgb";
      color_align = {
        mode = "horizontal";
      };
      pride_month_disable = false;
    };
  };

  home.activation.installHytale = lib.hm.dag.entryAfter ["writeBoundary"] ''
    ${pkgs.flatpak}/bin/flatpak install --user --noninteractive --assumeyes ${hytale}/share/hytale/hytale-launcher-latest.flatpak || true
    ${pkgs.flatpak}/bin/flatpak override --user --device=all com.hypixel.HytaleLauncher
  '';
}

{pkgs, ...}: let
  # Without -steamos3, Steam's "Switch to Desktop" never leaves gamescope, so this is
  # added as a non-Steam game. Shutting Steam down ends the session, back to the greeter.
  switchToDesktop = pkgs.writeShellScriptBin "switch-to-desktop" ''
    exec steam -shutdown
  '';
in {
  # System-wide rather than Steam's extraPackages: the "Add a Non-Steam Game" file
  # picker runs outside Steam's sandbox and cannot see its /usr/bin.
  environment.systemPackages = [switchToDesktop];

  programs = {
    appimage = {
      enable = true;
      binfmt = true;
      package = pkgs.appimage-run.override {
        # Electron updaters launch the replacement before the old process exits.
        buildFHSEnv = args:
          pkgs.buildFHSEnv (args // {dieWithParent = false;});
      };
    };

    direnv = {
      enable = true;
    };

    gamemode.enable = true;

    gamescope = {
      # steam-gamescope (the Big Picture login session) runs `gamescope` from PATH.
      enable = true;
      # Vulkan layer that lets games hand HDR frames to gamescope.
      enableWsi = true;
      capSysNice = false;
    };

    git = {
      enable = true;
      lfs.enable = true;
    };

    kde-pim.enable = false;

    plasmazones = {
      enable = true;
      autostart = true;
    };

    nix-ld = {
      enable = true;
    };

    openlogi = {
      enable = true;
      package = pkgs.openlogi;
    };

    steam = {
      enable = true;
      package = pkgs.steam.override {
        # SteamVR's Desktop view captures the screen through Steam's PipeWire path.
        extraArgs = "-pipewire";
        extraProfile = ''
          # Fixes timezones on VRChat
          unset TZ
        '';
      };
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
      extraCompatPackages = [
        pkgs.proton-ge-bin
      ];
      gamescopeSession = {
        enable = true;
        env = {
          # Show Steam's HDR and VRR toggles in Settings > Display.
          STEAM_GAMESCOPE_HDR_SUPPORTED = "1";
          STEAM_GAMESCOPE_VRR_SUPPORTED = "1";
          # DXVK only offers HDR to D3D games when this is set.
          DXVK_HDR = "1";
        };
        steamArgs = [
          "-pipewire-dmabuf"
          "-gamepadui"
        ];
        args = [
          "--prefer-output HDMI-A-1,DP-1"
          "-r 120"
          # No --expose-wayland: Firefox and Electron apps would open as Wayland
          # windows that Steam cannot focus, leaving only a loading spinner.
          "--adaptive-sync"
          "--hdr-enabled"
        ];
      };
    };

    zsh = {
      enable = true;
    };
  };
}

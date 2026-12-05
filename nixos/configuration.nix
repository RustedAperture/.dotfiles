{
  config,
  pkgs,
  inputs,
  ...
}: let
  berkeley-mono = pkgs.callPackage ../pkgs/berkeley-mono {inherit pkgs;};
in {
  nix = {
    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 2d";
    };

    settings = {
      system-features = ["nixos-test" "benchmark" "big-parallel" "kvm" "gccarch-x86-64-v3"];
      auto-optimise-store = true;
      trusted-users = ["root" "cameron" "@wheel"];
      download-buffer-size = 524288000;
    };

    nixPath = ["nixpkgs=${inputs.nixpkgs}"];
  };

  imports = [
    ./hardware-configuration.nix
    ./services.nix
    ./security.nix
    ./programs.nix
    ./environment.nix
    ./systemd.nix
    ./flatpak.nix
    ./deskflow-keyd.nix
  ];

  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        editor = true;
        memtest86.enable = true;
      };
      efi.canTouchEfiVariables = true;
    };

    extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom=CA
    '';
    kernelModules = ["cifs"];

    kernel = {
      sysctl = {
        "net.core.rmem_max" = 26214400;
        "net.core.wmem_max" = 26214400;
      };
    };

    # 7.4 adds amdgpu HDMI 2.1 VRR/ALLM/FRL for the LG TV; return to _latest once 7.4 is stable.
    kernelPackages = pkgs.linuxPackages_testing;

    kernelParams = [
      # Use CPU for VM page table updates (graphics + compute); needs resizable BAR
      "amdgpu.vm_update_mode=3"
      # 7.4 runtime-suspends the GPU once the monitor is powered off, and powering
      # the monitor back on doesn't wake it, leaving a black screen until reboot.
      "amdgpu.runpm=0"
    ];
  };

  # Set your time zone.
  time.timeZone = "America/New_York";

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "en_US.UTF-8";
      LC_IDENTIFICATION = "en_US.UTF-8";
      LC_MEASUREMENT = "en_US.UTF-8";
      LC_MONETARY = "en_US.UTF-8";
      LC_NAME = "en_US.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
      LC_PAPER = "en_US.UTF-8";
      LC_TELEPHONE = "en_US.UTF-8";
      LC_TIME = "en_US.UTF-8";
    };
  };

  sops = {
    defaultSopsFile = "/home/cameron/.dotfiles/secrets/secrets.yaml";
    defaultSopsFormat = "yaml";
    validateSopsFiles = false;
    age = {
      sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
      keyFile = "/var/lib/sops-nix/key.txt";
      generateKey = true;
    };
    secrets = {
      "cameron/passwd" = {
        neededForUsers = true;
      };
      "wifi/env" = {};

      "smb" = {
        path = "/etc/nixos/smb-secrets";
        mode = "0600";
      };
    };
  };

  networking = {
    hostName = "nixos";
    domain = "local";

    networkmanager.enable = false;
    useNetworkd = true;
    useDHCP = false;

    firewall = {
      enable = false;
      allowedTCPPortRanges = [
        {
          from = 1714;
          to = 1764;
        }
      ];
      allowedUDPPortRanges = [
        {
          from = 1714;
          to = 1764;
        }
      ];
      allowedUDPPorts = [
        45588
      ];
    };
  };

  users = {
    mutableUsers = false;
    users.cameron = {
      isNormalUser = true;
      description = "Cameron";
      hashedPasswordFile = config.sops.secrets."cameron/passwd".path;
      extraGroups = [
        "wheel"
        "docker"
        "tty"
        "dialout"
        "uucp"
        "input"
      ];
      shell = pkgs.zsh;
    };
  };

  nixpkgs.config.allowUnfree = true;

  fonts = {
    fontDir.enable = true;
    enableGhostscriptFonts = true;
    packages = with pkgs; [
      nerd-fonts.fira-code
      berkeley-mono
    ];
  };

  virtualisation = {
    docker = {
      enable = true;
    };
  };

  security.sudo.extraRules = ''
    cameron ALL=(root) NOPASSWD: /sbin/mount.cifs, /sbin/umount.cifs
  '';

  fileSystems."/mnt/towermedia" = {
    device = "//tower.local/Media";
    fsType = "cifs";
    options = let
      automount_opts = "x-systemd.automount,noauto,x-systemd.idle-timeout=60,x-systemd.device-timeout=5s,x-systemd.mount-timeout=5s";
    in ["${automount_opts},credentials=/etc/nixos/smb-secrets,uid=1000,gid=100"];
  };

  system.stateVersion = "25.05";

  system.nixos.label = config.boot.kernelPackages.kernel.version;

  nixpkgs.config.permittedInsecurePackages = [
    "nodejs-20.20.2"
    "nodejs-slim-20.20.2"
  ];
}

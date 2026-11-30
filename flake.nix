{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    plasmazones = {
      url = "github:phosphor-works/PlasmaZones";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    openlogi = {
      # The local openlogi-update timer keeps this stable release pin current.
      url = "github:AprilNEA/OpenLogi/v0.9.0?dir=packaging";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    home-manager,
    sops-nix,
    plasma-manager,
    ...
  }: let
    system = "x86_64-linux";
  in {
    overlays.default = final: prev: {
      openlogi = final.callPackage ./pkgs/openlogi {
        upstream = inputs.openlogi.packages.${final.stdenv.hostPlatform.system}.openlogi.overrideAttrs (old: {
          buildInputs = (old.buildInputs or []) ++ [final.zstd];
          # The NixOS module owns autostart. The agent's own `systemctl --user enable`
          # links ~/.config to a store path that GC later deletes, masking the unit.
          postPatch =
            (old.postPatch or "")
            + ''
              substituteInPlace crates/openlogi-agent/src/autostart.rs \
                --replace-fail "linux::reconcile(enabled);" "let _ = enabled;"
            '';
        });
      };
      t3code-nightly = final.callPackage ./pkgs/t3code-nightly {};
      # nixpkgs ships 1.6.7; drop this once it catches up to 1.7.0.
      rapidraw = prev.rapidraw.overrideAttrs (finalAttrs: old: {
        version = "1.7.0";
        src = final.fetchFromGitHub {
          owner = "CyberTimon";
          repo = "RapidRAW";
          tag = "v${finalAttrs.version}";
          hash = "sha256-VysHU8f67u+eDBDUet4iK2t++MWhZAxrKI6o3x6HjL4=";
        };
        cargoHash = "sha256-ZwiVvHEFzpqJ/NfTrhAZn8KEkrfYWFlT71ThQWPL+xk=";
        npmDeps = final.fetchNpmDeps {
          inherit (finalAttrs) src;
          hash = "sha256-MbecY5iU1Swc1gCPsIaiiOJ2/BZx7j5+qSW9tH5tyKs=";
        };
      });
    };

    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      inherit system;

      modules = [
        home-manager.nixosModules.home-manager
        sops-nix.nixosModules.sops
        inputs.plasmazones.nixosModules.default
        inputs.openlogi.nixosModules.default

        {
          nixpkgs.overlays = [self.overlays.default];
          # The upstream module also manages the OpenLogi agent's autostart.
          disabledModules = ["programs/openlogi.nix"];
        }

        {
          nix.settings.experimental-features = [
            "nix-command"
            "flakes"
          ];
        }

        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.users.cameron = import ./home-manager/home.nix;

          home-manager.sharedModules = [
            sops-nix.homeManagerModules.sops
            plasma-manager.homeModules.plasma-manager
          ];
        }

        ./nixos/configuration.nix
      ];

      specialArgs = {
        inherit inputs;
      };
    };

    homeConfigurations.cameron = home-manager.lib.homeManagerConfiguration {
      pkgs = import nixpkgs {
        inherit system;
        overlays = [self.overlays.default];
      };
      modules = [
        ./home-manager/home.nix
      ];
    };
  };
}

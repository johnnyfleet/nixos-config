{
  description = "VM";

  inputs = {
    ############ Official NixOS & Home Manager Package Sources #################

    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    #nixpkgs.url = "github:nixos/nixpkgs/nixos-24.11";

    # Pinned stable channel, used only by nixosConfigurations.dad-photos (the photo
    # server at dad's house). It stays on a NixOS *release* so that box doesn't get
    # breaking changes from unstable. See hosts/dad-photos/README.md.
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager";
      #url = "github:nix-community/home-manager/release-24.11";

      # The `follows` keyword in inputs is used for inheritance.
      # Here, `inputs.nixpkgs` of home-manager is kept consistent with
      # the `inputs.nixpkgs` of the current flake,
      # to avoid problems caused by different versions of nixpkgs.
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ############################ Utilities #####################################

    # Secrets management. See ./docs/secretsmgmt.md
    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      # IMPORTANT: we're using "libgbm" and is only available in unstable so ensure
      # to have it up to date or simply don't specify the nixpkgs input
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # To control the look and feel of the desktop environment.
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Custom config for devices.
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    # To be able to use comma we need an index to query.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Run M365 via docker vm.
    # winapps = {
    #   url = "github:winapps-org/winapps";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # Manage provisioning through Nixos Anywhere.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Remote deploys with magic rollback: if a deploy cuts off SSH, the host reverts itself.
    # See docs/deploy.md.
    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Niri scrollable-tiling Wayland compositor.
    niri = {
      url = "github:YaLTeR/niri";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-desktop = {
      url = "github:aaddrick/claude-desktop-debian";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Privacy-first voice dictation / transcription app.
    openwhispr = {
      url = "github:OpenWhispr/openwhispr";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    nixpkgs,
    nixpkgs-stable,
    self,
    home-manager,
    plasma-manager,
    sops-nix,
    zen-browser,
    nixos-hardware,
    nix-index-database,
    #winapps,
    disko,
    niri,
    claude-desktop,
    deploy-rs,
    ...
  }: let
    system = "x86_64-linux";

    # john-laptop's config minus its hardware - shared by john-laptop and john-laptop-test.
    johnLaptopModules = [
      ./hosts/john-laptop/default.nix
      nix-index-database.nixosModules.nix-index
      # optional to also wrap and install comma
      {programs.nix-index-database.comma.enable = true;}

      # make home-manager as a module of nixos
      # so that home-manager configuration will be deployed automatically when executing `nixos-rebuild switch`
      home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "HMBackup"; # backup existing config before HM manages.
        home-manager.sharedModules = [
          plasma-manager.homeModules.plasma-manager
          inputs.sops-nix.homeManagerModules.sops
          nix-index-database.homeModules.nix-index
        ];

        home-manager.users.john = import ./home/john/john-laptop.nix;
        home-manager.extraSpecialArgs = {
          inherit inputs;
          system = "x86_64-linux";
        };
        # Optionally, use home-manager.extraSpecialArgs to pass arguments to home.nix
      }
    ];
  in {
    apps."x86_64-linux" = let
      sops-tools = nixpkgs.legacyPackages.x86_64-linux.callPackage ./scripts/sops-tools.nix {};
      app = name: {
        type = "app";
        program = "${sops-tools.${name}}/bin/${name}";
        meta.description = "sops helper: ${name} (see docs/sops.md)";
      };
    in {
      default = {
        type = "app";
        program = "${self.nixosConfigurations.vm.config.system.build.vm}/bin/run-nixos-vm";
      };
      # sops workflow helpers - see docs/sops.md
      sops-config = app "sops-config";
      sops-new-host = app "sops-new-host";
      sops-breakglass = app "sops-breakglass";
    };

    # Sets formatter option
    formatter.x86_64-linux = let
      pkgs = import nixpkgs {system = "x86_64-linux";};
    in
      pkgs.alejandra;
    # Alternatives:
    # in pkgs.nixfmt       # classic nixfmt
    # in pkgs.alejandra    # widely used opinionated formatter

    # Development shell with linting and formatting tools
    devShells.x86_64-linux = let
      pkgs = import nixpkgs {system = "x86_64-linux";};
    in {
      default = pkgs.mkShell {
        name = "nixos-config";
        buildInputs = with pkgs; [
          # Nix tools
          alejandra # Nix formatter
          statix # Nix linter
          deadnix # Find dead code in Nix
          nix-tree # Visualize nix dependencies

          # Git hooks
          pre-commit

          # Remote deploys (docs/deploy.md)
          deploy-rs.packages.x86_64-linux.default

          # Secrets management (docs/sops.md)
          sops
          age
          age-plugin-yubikey
          ssh-to-age

          # Useful utilities
          nil # Nix LSP
          nixfmt # Alternative formatter (RFC style; nixfmt-classic was removed from nixpkgs)
        ];

        shellHook = ''
          # Any registered YubiKey can decrypt secrets/ (works on the live USB too).
          export SOPS_AGE_KEY_FILE="$PWD/secrets/yubikey-identities.txt"
          echo "NixOS Config Development Shell"
          echo ""
          echo "Available commands:"
          echo "  nix fmt        - Format all Nix files"
          echo "  statix check   - Lint Nix files"
          echo "  deadnix        - Find dead code"
          echo "  nix flake check - Verify flake"
          echo ""
          echo "To set up pre-commit hooks: pre-commit install"
        '';
      };
    };

    # Expose custom library functions
    lib = import ./lib {
      inherit (nixpkgs) lib;
      pkgs = import nixpkgs {system = "x86_64-linux";};
      inherit inputs;
    };

    # Export overlays for external use
    overlays = import ./overlays;

    # Export NixOS modules for external use
    nixosModules = {
      # Optional feature modules
      docker = ./hosts/common/optional/docker.nix;
      syncthing = ./hosts/common/optional/syncthing.nix;
      virtualisation = ./hosts/common/optional/virtualisation.nix;
      _1password = ./hosts/common/optional/1password.nix;
      steam = ./hosts/common/optional/steam.nix;
      flatpak = ./hosts/common/optional/flatpak.nix;
      printing = ./hosts/common/optional/printing.nix;
      niri = ./hosts/common/optional/niri.nix;
      tlp = ./hosts/common/optional/tlp.nix;
      fwupd = ./hosts/common/optional/fwupd.nix;

      # Core modules (every host) + one profile per host type
      core = ./hosts/common/core/default.nix;
      desktop = ./hosts/common/desktop/default.nix;
      server = ./hosts/common/server/default.nix;
    };

    # Export Home Manager modules for external use
    homeManagerModules = {
      devTools = ./home/john/optional/dev-tools.nix;
      codingAgents = ./home/john/optional/coding-agents.nix;
      tmux = ./home/john/optional/tmux.nix;
      gaming = ./home/john/optional/gaming.nix;
      regularPrograms = ./home/john/optional/regular-programs.nix;
      #workApplications = ./home/john/optional/work-applications.nix;
      vmTools = ./home/john/optional/vm-tools.nix;
      obsStudio = ./home/john/optional/obs-studio.nix;
      plasmaManager = ./home/john/optional/plasma-manager.nix;
      rcloneMount = ./home/common/optional/rclone-mount.nix;
    };

    # Remote deploys: `deploy .#<node>` (docs/deploy.md). Builds here, copies the closure
    # over SSH, activates, then must reconnect over a fresh SSH session within
    # confirmTimeout or the host rolls back to its previous generation.
    deploy.nodes.agent-box = {
      hostname = "agent-box"; # Tailscale MagicDNS
      sshUser = "john"; # NOPASSWD sudo (server profile); root SSH is off
      user = "root";
      magicRollback = true;
      autoRollback = true;
      confirmTimeout = 60;
      profiles.system.path =
        deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations.agent-box;
    };

    # Photo server at dad's house (docs/remote-install.md). Deploys go over
    # Tailscale SSH; a longer confirm timeout because it's across the world.
    deploy.nodes.dad-photos = {
      hostname = "dad-photos"; # Tailscale MagicDNS
      sshUser = "john";
      user = "root";
      magicRollback = true;
      autoRollback = true;
      confirmTimeout = 120;
      profiles.system.path =
        deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations.dad-photos;
    };

    # Flake checks for validation
    checks.x86_64-linux = let
      pkgs = import nixpkgs {system = "x86_64-linux";};
    in
      deploy-rs.lib.x86_64-linux.deployChecks self.deploy
      // {
        # Verify all configurations build
        vm = self.nixosConfigurations.vm.config.system.build.toplevel;
        john-laptop = self.nixosConfigurations.john-laptop.config.system.build.toplevel;
        john-sony-laptop = self.nixosConfigurations.john-sony-laptop.config.system.build.toplevel;
        agent-box = self.nixosConfigurations.agent-box.config.system.build.toplevel;

        # Formatting check
        formatting = pkgs.runCommand "check-formatting" {} ''
          ${pkgs.alejandra}/bin/alejandra --check ${./.} && touch $out
        '';
      };

    nixosConfigurations.vm = nixpkgs.lib.nixosSystem {
      specialArgs = {inherit inputs;};
      modules = [
        disko.nixosModules.disko
        ./hosts/nixos-anywhere-vm/default.nix
        nix-index-database.nixosModules.nix-index
        # optional to also wrap and install comma
        {programs.nix-index-database.comma.enable = true;}

        # make home-manager as a module of nixos
        # so that home-manager configuration will be deployed automatically when executing `nixos-rebuild switch`
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "HMBackup"; # backup existing config before HM manages.
          home-manager.sharedModules = [
            plasma-manager.homeModules.plasma-manager
            inputs.sops-nix.homeManagerModules.sops
            nix-index-database.homeModules.nix-index
          ];

          home-manager.users.john = import ./home/john/nixos-anywhere-vm.nix;
          home-manager.extraSpecialArgs = {
            inherit inputs;
            system = "x86_64-linux";
          };

          # Optionally, use home-manager.extraSpecialArgs to pass arguments to home.nix
        }
      ];
    };

    # Oracle Cloud (aarch64) Minecraft Bedrock server. No home-manager - headless box.
    # Test locally (x86_64): nix build .#nixosConfigurations.minecraft-server.config.system.build.vm
    nixosConfigurations.minecraft-server = nixpkgs.lib.nixosSystem {
      specialArgs = {inherit inputs;};
      modules = [
        disko.nixosModules.disko
        ./hosts/minecraft-server/default.nix
      ];
    };

    # Headless VM on Unraid (big-john) for long-lived coding-agent sessions.
    # Test locally: nix build .#nixosConfigurations.agent-box.config.system.build.vm
    # See hosts/agent-box/README.md.
    nixosConfigurations.agent-box = nixpkgs.lib.nixosSystem {
      specialArgs = {inherit inputs system;};
      modules = [
        disko.nixosModules.disko
        ./hosts/agent-box/default.nix
        nix-index-database.nixosModules.nix-index
        {programs.nix-index-database.comma.enable = true;}

        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "HMBackup";
          home-manager.sharedModules = [
            inputs.sops-nix.homeManagerModules.sops
            nix-index-database.homeModules.nix-index
          ];

          home-manager.users.john = import ./home/john/agent-box.nix;
          home-manager.extraSpecialArgs = {
            inherit inputs;
            system = "x86_64-linux";
          };
        }
      ];
    };

    # Photo server at dad's house: Immich + Samba + CrashPlan. Built from the
    # pinned *stable* channel (nixpkgs-stable, nixos-26.11) so it doesn't take
    # breaking changes from unstable, and on the LTS kernel (see the host file).
    # Headless, so no home-manager. See hosts/dad-photos/README.md and
    # docs/remote-install.md. Not in `checks` (heavy) - test with:
    #   nix build .#nixosConfigurations.dad-photos.config.system.build.vm
    nixosConfigurations.dad-photos = nixpkgs-stable.lib.nixosSystem {
      specialArgs = {inherit inputs system;};
      modules = [
        disko.nixosModules.disko
        ./hosts/dad-photos/default.nix
      ];
    };

    nixosConfigurations.john-sony-laptop = nixpkgs.lib.nixosSystem {
      specialArgs = {inherit inputs;};
      modules = [
        disko.nixosModules.disko
        ./hosts/john-sony-laptop/default.nix
        nix-index-database.nixosModules.nix-index
        # optional to also wrap and install comma
        {programs.nix-index-database.comma.enable = true;}

        # make home-manager as a module of nixos
        # so that home-manager configuration will be deployed automatically when executing `nixos-rebuild switch`
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "HMBackup"; # backup existing config before HM manages.
          home-manager.sharedModules = [
            plasma-manager.homeModules.plasma-manager
            inputs.sops-nix.homeManagerModules.sops
            nix-index-database.homeModules.nix-index
          ];

          home-manager.users.john = import ./home/john/john-sony-laptop.nix;
          #home-manager.users.kiran = import ./home/kiran/john-sony-laptop.nix; # removed Dec 2026
          home-manager.extraSpecialArgs = {
            inherit inputs;
            system = "x86_64-linux";
          };
          # Optionally, use home-manager.extraSpecialArgs to pass arguments to home.nix
        }
      ];
    };

    nixosConfigurations.john-laptop = nixpkgs.lib.nixosSystem {
      specialArgs = {inherit inputs system;};
      modules =
        johnLaptopModules
        ++ [
          ./hosts/john-laptop/hardware-configuration.nix
          nixos-hardware.nixosModules.lenovo-thinkpad-x1-9th-gen

          /*
             (
            {
              pkgs,
              system ? pkgs.system,
              ...
            }: {
              # set up binary cache (optional)
              nix.settings = {
                substituters = ["https://winapps.cachix.org/"];
                trusted-public-keys = ["winapps.cachix.org-1:HI82jWrXZsQRar/PChgIx1unmuEsiQMQq+zt05CD36g="];
              };

              environment.systemPackages = [
                winapps.packages."${system}".winapps
                winapps.packages."${system}".winapps-launcher # optional
              ];
            }
          )
          */
        ];
    };

    # john-laptop's software on a QEMU VM, for testing new-machine installs with
    # nixos-anywhere + sops-new-host. Not built in CI. See hosts/john-laptop-test/default.nix.
    nixosConfigurations.john-laptop-test = nixpkgs.lib.nixosSystem {
      specialArgs = {inherit inputs system;};
      modules =
        johnLaptopModules
        ++ [
          disko.nixosModules.disko
          ./hosts/john-laptop-test/default.nix
        ];
    };
  };
}

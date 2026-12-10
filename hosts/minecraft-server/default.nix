# Minecraft Bedrock server - Oracle Cloud (Ampere A1, aarch64), replacing the
# Ubuntu 22.04 box. See ./README.md for testing, secrets and migration.
#
# Local test VM (x86_64, no secrets needed, backups go to a local repo):
#   nix build .#nixosConfigurations.minecraft-server.config.system.build.vm
#   ./result/bin/run-minecraft-server-vm
#   ssh -p 2222 john@localhost      # game on localhost:19132/udp
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  testVm = config.minecraftServer.testVm;
in {
  imports = [
    ./hardware-configuration.nix
    ./disk-config.nix

    ../common/core/default.nix
    ../common/server/default.nix

    ../common/users/john.nix

    ../common/optional/minecraft-bedrock-server.nix
  ];

  options.minecraftServer.testVm = lib.mkOption {
    type = lib.types.bool;
    # The server profile sets modules.server.testVm in virtualisation.vmVariant.
    default = config.modules.server.testVm;
    description = "Swaps secrets/R2/tailscale auth for local stand-ins (on in the local test VM).";
  };

  config = lib.mkMerge [
    {
      ######################### MINECRAFT ##########################

      modules.minecraftBedrock = {
        enable = true;
        # Mirrors the old docker-compose.yml. Everything else lives in
        # server.properties inside the data dir (restored from backup).
        environment = {
          VERSION = "LATEST";
          GAMEMODE = "creative";
          LEVEL_TYPE = "default";
          ALLOW_CHEATS = "true";
          ALLOW_LIST = "true"; # keeps the existing allowlist.json in the data dir
          # Fresh 1.26.x installs default to transport=nethernet, which doesn't
          # listen for RakNet on 19132 (tested in the VM). Pin the classic transport
          # so clients connecting by IP:port keep working.
          TRANSPORT = "raknet";
        };

        backup = {
          enable = true;
          pruneOpts = [
            "--keep-daily 7"
            "--keep-weekly 5"
            "--keep-monthly 12"
            "--tag automated"
          ];
        };
      };

      ######################### NETWORK / FIREWALL #################
      # Matches the ufw rules on the Ubuntu box (tailscale0: allow everything, public:
      # 19132/udp only). core trusts tailscale0; ../common/server keeps SSH off the
      # public interface, sets key-only auth, NOPASSWD sudo and zram.
      # 19132/udp is opened by modules.minecraftBedrock.openFirewall.

      networking.hostName = "minecraft-server";

      environment.systemPackages = with pkgs; [
        btop
        curl
        duf
        git
        htop
        mosh # firewall: only reachable via tailscale (trusted interface)
        ncdu
        neovim
        restic
        tmux
      ];

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      system.stateVersion = "25.05";
    }

    ######################### PRODUCTION SECRETS (sops) ###########
    (lib.mkIf (!testVm) {
      # Host-only secrets (see docs/sops.md). Edit with: sops secrets/minecraft-server.yaml
      sops.defaultSopsFile = ../../secrets/minecraft-server.yaml;
      sops.secrets."minecraft-server/restic-repository" = {};
      sops.secrets."minecraft-server/restic-password" = {};
      sops.secrets."minecraft-server/restic-env" = {}; # AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY / HEALTHCHECK_URL
      sops.secrets."minecraft-server/tailscale-authkey" = {};

      modules.minecraftBedrock.backup = {
        repositoryFile = config.sops.secrets."minecraft-server/restic-repository".path;
        passwordFile = config.sops.secrets."minecraft-server/restic-password".path;
        environmentFile = config.sops.secrets."minecraft-server/restic-env".path;
      };

      # Only used for first login; afterwards the node state in /var/lib/tailscale is kept.
      services.tailscale.authKeyFile = config.sops.secrets."minecraft-server/tailscale-authkey".path;
    })

    ######################### LOCAL TEST VM #######################
    (lib.mkIf testVm {
      modules.minecraftBedrock.backup = {
        repository = "/var/backup/restic-minecraft";
        passwordFile = toString (pkgs.writeText "restic-test-password" "test-only-not-a-secret");
        initialize = true;
      };
    })

    {
      virtualisation.vmVariant = {
        nixpkgs.hostPlatform = lib.mkForce "x86_64-linux"; # build/run natively on the laptop
        virtualisation = {
          graphics = false; # serial console in the terminal
          cores = 2;
          memorySize = 4096;
          diskSize = 10240; # MB - image + server binaries + world
          forwardPorts = [
            {
              from = "host";
              host.port = 2222;
              guest.port = 22;
            }
            {
              from = "host";
              proto = "udp";
              host.port = 19132;
              guest.port = 19132;
            }
          ];
        };
      };
    }
  ];
}

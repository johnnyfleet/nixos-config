# agent-box - headless NixOS VM on the Unraid server (big-john) for long-lived
# coding-agent sessions: Claude Code, opencode (OpenRouter / DeepSeek), herdr, tmux.
# A separate machine: it mounts nothing from the Unraid host. See ./README.md.
#
# Local test VM (no secrets needed, see modules.server.testVm):
#   nix build .#nixosConfigurations.agent-box.config.system.build.vm
#   ./result/bin/run-agent-box-vm
#   ssh -p 2222 john@localhost
{
  config,
  lib,
  pkgs,
  ...
}: let
  testVm = config.modules.server.testVm;

  # Host-only secrets, nested under `agent-box:` in secrets/agent-box.yaml.
  hostSecret = name: {
    sopsFile = ../../secrets/agent-box.yaml;
    key = "agent-box/${name}";
  };
in {
  imports = [
    ./hardware-configuration.nix
    ./disk-config.nix

    ../common/core/default.nix
    ../common/server/default.nix

    ../common/users/john.nix

    ../common/optional/docker.nix
  ];

  config = lib.mkMerge [
    {
      networking.hostName = "agent-box"; # must match secrets/keys.nix (sops-new-host)

      # beets sandbox container for beet-music-cleanup, etc.
      modules.docker = {
        enable = true;
        users = ["john"];
        enableOnBoot = false;
      };

      # Tailscale SSH: tailscaled takes over port 22 on the tailnet IP and authorises by
      # tailnet identity + the ACL's "ssh" rules, so it needs a rule for dst tag:agent
      # (see README) - without one every tailnet SSH connection is refused, including
      # deploys. sshd keeps running but only sees tailnet traffic if this is turned off.
      # extraSetFlags re-applies on every start, unlike extraUpFlags (first login only).
      services.tailscale.extraSetFlags = ["--ssh"];
      # nixpkgs only starts tailscaled-set alongside tailscaled, so `nixos-rebuild switch`
      # wouldn't apply changed flags until a reboot. Keep it active after it exits and
      # hang it off multi-user.target: switch then restarts it whenever its flags change.
      systemd.services.tailscaled-set = {
        wantedBy = ["multi-user.target"];
        serviceConfig.RemainAfterExit = true;
      };

      # deploy-rs smoke test (docs/deploy.md) - remove once deploys are proven.
      environment.systemPackages = [pkgs.cowsay];

      services.qemuGuest.enable = true;

      boot.loader.systemd-boot.enable = true; # Unraid VM uses OVMF (UEFI)
      boot.loader.efi.canTouchEfiVariables = true;

      system.stateVersion = "27.05";
    }

    ######################### PRODUCTION SECRETS (sops) ###########
    (lib.mkIf (!testVm) {
      # Edit with: sops secrets/agent-box.yaml
      sops.secrets.tailscale-authkey = hostSecret "tailscale-authkey";
      # Read by john at runtime (home/john/optional/opencode.nix, coding-agents.nix).
      sops.secrets.openrouter-api-key = hostSecret "openrouter-api-key" // {owner = "john";};
      sops.secrets.github-token = hostSecret "github-token" // {owner = "john";};

      # Only used for first login (tag:agent comes from the key); afterwards the node
      # state in /var/lib/tailscale is kept.
      services.tailscale.authKeyFile = config.sops.secrets.tailscale-authkey.path;
    })

    ######################### LOCAL TEST VM #######################
    {
      virtualisation.vmVariant.virtualisation = {
        graphics = false; # serial console in the terminal
        cores = 4;
        memorySize = 4096;
        diskSize = 20480; # MB - docker images + devshells
        forwardPorts = [
          {
            from = "host";
            host.port = 2222;
            guest.port = 22;
          }
        ];
      };
    }
  ];
}

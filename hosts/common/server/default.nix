# Headless server profile: import alongside ../core on any box without a desktop
# (agent-box, minecraft-server). Desktops import ../desktop instead.
#
# - SSH: keys only, no root login, not opened publicly (reachable over tailscale0,
#   which core trusts).
# - john's password comes from the john-password secret (common.yaml, a crypt hash),
#   only used for console login - sudo is passwordless.
# - `nix build .#nixosConfigurations.<host>.config.system.build.vm` sets
#   modules.server.testVm, which drops the sops secrets and opens SSH on eth0 so
#   QEMU port-forwarding works. Hosts guard their own secrets with the same flag.
{
  config,
  lib,
  ...
}: let
  cfg = config.modules.server;
in {
  options.modules.server.testVm = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Set inside virtualisation.vmVariant: no sops secrets, SSH reachable on eth0.";
  };

  config = lib.mkMerge [
    {
      services.openssh = {
        enable = true;
        openFirewall = lib.mkDefault false; # tailscale only
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "no";
        };
      };

      # Key-only boxes: wheel gets passwordless sudo.
      security.sudo.wheelNeedsPassword = false;

      zramSwap.enable = true;

      # Deploys arrive over Tailscale SSH, whose sessions live in tailscaled's cgroup: a
      # restart mid-switch kills the activation, including deploy-rs's rollback watchdog
      # (docs/deploy.md). Keep the running daemon; a new tailscale takes over at next boot.
      systemd.services.tailscaled.restartIfChanged = false;

      virtualisation.vmVariant.modules.server.testVm = true;
    }

    (lib.mkIf (!cfg.testVm) {
      sops.secrets.john-password = {
        sopsFile = ../../../secrets/common.yaml; # hosts may point defaultSopsFile elsewhere
        neededForUsers = true;
      };
      users.users.john = {
        hashedPasswordFile = config.sops.secrets.john-password.path;
        initialHashedPassword = lib.mkForce null; # john.nix's fallback; the secret is the only source here
      };
    })

    (lib.mkIf cfg.testVm {
      # Port-forwarded SSH arrives on eth0, not tailscale0.
      services.openssh.openFirewall = lib.mkForce true;
    })
  ];
}

# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  config,
  lib,
  pkgs,
  secrets,
  ...
}: {
  ###################### ESSENTIAL CONFIG ########################

  # Enable the Flakes feature and the accompanying new nix command-line tool
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];

    # Allow john to configure binary caches at runtime (e.g. per-project
    # devenv `cachix.pull`). Untrusted users have their substituters ignored.
    trusted-users = [
      "root"
      "john"
    ];

    # Binary caches - tries in order, falls back if unavailable
    substituters = [
      "http://big-john.zapus-interval.ts.net:8085/nixos-config" # Self-hosted Attic (via Tailscale)
      "https://cache.nixos.org/" # Fallback
    ];

    trusted-public-keys = [
      "nixos-config:rjFIX22X+ouzAFC483PIwXqF1/2XQ059C+QSoUq+XWo="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    ];

    # Don't fail if self-hosted cache is unreachable
    fallback = true;
    connect-timeout = 5;
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  ############################ NETWORKING ########################

  # Tailscale everywhere. NetworkManager, avahi, exit-node routing and public SSH
  # are desktop-only (../desktop).
  services.tailscale.enable = true;

  #Switch to more modern nftables implementation
  networking.nftables.enable = true;
  networking.firewall = {
    # enable the firewall
    enable = true;

    # always allow traffic from your Tailscale network
    trustedInterfaces = ["tailscale0"];

    # allow the Tailscale UDP port through the firewall
    allowedUDPPorts = [config.services.tailscale.port];
  };

  ############################## LOCALE ############################
  console.keyMap = "us";

  # Set your time zone.
  time.timeZone = "Pacific/Auckland";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_GB.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_NZ.UTF-8";
    LC_IDENTIFICATION = "en_NZ.UTF-8";
    LC_MEASUREMENT = "en_NZ.UTF-8";
    LC_MONETARY = "en_NZ.UTF-8";
    LC_NAME = "en_NZ.UTF-8";
    LC_NUMERIC = "en_NZ.UTF-8";
    LC_PAPER = "en_NZ.UTF-8";
    LC_TELEPHONE = "en_NZ.UTF-8";
    LC_TIME = "en_NZ.UTF-8";
  };

  # Enable ntp sync (use mkDefault to allow VM modules to override)
  services.timesyncd.enable = lib.mkDefault true;

  ############################# SSH ###############################

  # Enable ssh & fail2ban
  services.sshd.enable = true;
  services.fail2ban.enable = true;
}

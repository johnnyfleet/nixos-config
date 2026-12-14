# Build this VM with nix build  ./#nixosConfigurations.vm.config.system.build.vm
# Then run is with: ./result/bin/run-nixos-vm
# To be able to connect with ssh enable port forwarding with:
# QEMU_NET_OPTS="hostfwd=tcp::2222-:22" ./result/bin/run-nixos-vm
# Then connect with ssh -p 2222 guest@localhost
{
  lib,
  config,
  inputs,
  pkgs,
  ...
}: let
  kindoS3 = config.home-manager.users.john.kindo.s3.enable;
in {
  # ./hardware-configuration.nix is imported in flake.nix, so john-laptop-test can reuse this file.
  imports = [
    ##### Core Configuration
    ../common/core/default.nix
    ../common/desktop/default.nix

    ##### Set up users
    ../common/users/john.nix
    #../common/users/guest.nix

    ##### Optional Configuration - Converted modules (use options below to enable)
    ../common/optional/1password.nix
    ../common/optional/docker.nix
    ../common/optional/muteme.nix
    #../common/optional/syncthing.nix
    ../common/optional/steam.nix
    ../common/optional/virtualisation.nix
    ../common/optional/qtqr.nix

    ##### Optional Configuration - Legacy modules (not yet converted)
    ../common/optional/flatpak.nix
    #../common/optional/gnome.nix
    ../common/optional/tlp.nix
    #../common/optional/power-profiles.nix
    ../common/optional/plasma-minimal.nix
    #../common/optional/niri.nix
    ../common/optional/printing.nix
    ../common/optional/displaylink.nix
    #../common/optional/fwupd.nix
    #../common/optional/virtualisation-bridge.nix
    #../common/optional/xfce-full.nix
    #../common/optional/xfce-minimal.nix
    #../common/optional/minecraft-bedrock-client.nix
    ../common/optional/node-sonos-http-firewall.nix
    #../common/optional/cloudflare-warp.nix
    ../common/optional/yubikey-u2f-authentication.nix
    ../common/optional/noise-cancelling.nix
    ../common/optional/openwhispr.nix
    ../common/optional/claude-desktop.nix
    ../common/optional/md-view.nix # markdown viewer (pandoc -> browser) + fonts + default for .md
  ];

  # Trying Plasma Login Manager in place of SDDM (set by plasma-minimal.nix).
  # Its PAM service substacks `login`, so the greeter is password-only and
  # unlocks kwallet the same way a TTY login does. Remove this block to revert.
  services.displayManager = {
    sddm.enable = lib.mkForce false;
    plasma-login-manager.enable = true;
  };

  ######################### MODULE CONFIGURATION ##########################
  # Configure converted modules using the new options system

  modules._1password = {
    enable = true;
    polkitPolicyOwners = ["john"];
  };

  modules.docker = {
    enable = true;
    users = ["john"];
  };

  /*
     modules.syncthing = {
    enable = true;
    user = "john";
    dataDir = "/home/john/Pictures/Syncthing";
    configDir = "/home/john/.config/syncthing";
  };
  */

  # Setup support for controlling Logitech mouse and customise buttons.
  hardware.logitech.wireless = {
    enable = true;
    enableGraphical = true;
  };

  modules.steam = {
    enable = true;
  };

  # MuteMe Mini illuminated mute button (USB 20a0:42db).
  modules.muteme = {
    enable = true;
  };

  modules.virtualisation = {
    enable = true;
    users = ["john"];
  };

  # Voice dictation. Enables ydotool + uinput so Wayland auto-paste works.
  modules.openwhispr = {
    enable = true;
    users = ["john"];
  };

  modules.qtqr.enable = true;

  /*
     modules.voice-dictate = {
    enable = true;
  };
  */

  ######################### NIX-SOPS ############################

  # Shared wiring is in hosts/common/core/sops.nix; this host's key is in secrets/keys.nix.
  sops.secrets.john-password = {
    owner = "john";
    neededForUsers = true;
  };

  # Kindo dev AWS SSO profile (home/john/optional/kindo-s3.nix). Rendered to
  # /run/secrets/rendered/kindo-aws-config and symlinked to ~/.aws/config.
  # Skipped when the home-manager module is disabled (e.g. john-laptop-test, which can't
  # read secrets/john-laptop.yaml).
  sops.secrets."kindo-s3/aws-account-id" = lib.mkIf kindoS3 {sopsFile = ../../secrets/john-laptop.yaml;};
  sops.secrets."kindo-s3/aws-role-name" = lib.mkIf kindoS3 {sopsFile = ../../secrets/john-laptop.yaml;};
  sops.templates."kindo-aws-config" = lib.mkIf kindoS3 {
    owner = "john";
    content = config.home-manager.users.john.kindo.s3.awsConfigTemplate {
      accountId = config.sops.placeholder."kindo-s3/aws-account-id";
      roleName = config.sops.placeholder."kindo-s3/aws-role-name";
    };
  };

  # OpenRouter API key for opencode (home/john/optional/opencode.nix). Owned by john so
  # opencode can read /run/secrets/openrouter-api-key at runtime. Only on the real
  # john-laptop: john-laptop-test reuses this file but can't read john-laptop.yaml.
  sops.secrets.openrouter-api-key = lib.mkIf (config.networking.hostName == "john-laptop") {
    owner = "john";
    sopsFile = ../../secrets/john-laptop.yaml;
  };

  # Force update passwords for users on each run.
  users.mutableUsers = true;

  ############################ NETWORKING ########################

  # Set hostname - the rest of networking is taken care of by the common config.
  networking.hostName = "john-laptop";
  time.hardwareClockInLocalTime = true;

  ##################### BOOTLOADER ##########################
  # After switching bootloader - reinstall with
  # sudo nixos-rebuild --install-bootloader boot

  # Grub Bootloader
  #boot.loader.systemd-boot.enable = false;
  #boot.loader.efi.canTouchEfiVariables = true;
  #boot.loader.grub.enable = true;
  #boot.loader.grub.devices = [ "nodev" ];
  #boot.loader.grub.efiSupport = true;
  #boot.loader.grub.useOSProber = true;

  # Systemd-boot Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.grub.enable = false;
  boot.loader.efi.efiSysMountPoint = "/efi";
  boot.loader.systemd-boot.xbootldrMountPoint = "/boot";

  # Switch to Zen linux kernel for slightly smoother gameplay.
  #boot.kernelPackages = pkgs.linuxPackages_zen;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  ########################## PACKAGES ##############################

  # Overlays are applied for all hosts via hosts/common/core/overlays.nix
  /*
     # Enable fingerprint
  services.fprintd = {
    enable = true;
    tod.enable = true;
    tod.driver = pkgs.libfprint-2-tod1-goodix;
  };
  security.pam.services.login.fprintAuth = false; #disable fingerprint login - but allow everything else.
  */

  # Included packages here
  #environment.systemPackages = with pkgs; [ ];

  virtualisation.vmVariant = {
    virtualisation = {
      memorySize = 4096; # Set memory to 4GB
      cores = 2; # You can also set the number of CPU cores here
    };
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.05"; # Did you read the comment?
}

# Desktop / laptop profile: import alongside ../core on machines with a GUI.
# Headless boxes import ../server instead.
{
  lib,
  pkgs,
  ...
}: {
  imports = [
    ./yubikey.nix
    #./desktop-regular-programs.nix
  ];

  ############################ NETWORKING ########################

  networking.networkmanager.enable = true;
  services.tailscale.useRoutingFeatures = "client"; # Ensures that exit node functionality works. See: https://discourse.nixos.org/t/tailscale-exit-node-not-working-on-nixos/39897

  services.avahi.enable = true;

  # let you SSH in over the public internet
  networking.firewall.allowedTCPPorts = [22];

  ############################ SOUND ##############################

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;
  };

  ############################ FONTS ##############################

  # Configure system wide fonts.
  fonts = {
    enableDefaultPackages = true;
    fontDir.enable = true;

    packages = with pkgs; [
      nerd-fonts.dejavu-sans-mono
      nerd-fonts.jetbrains-mono
      nerd-fonts.space-mono
    ];
  };

  ######################## Enable Numlock ##########################

  systemd.services.numLockOnTty = {
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      # /run/current-system/sw/bin/setleds -D +num < "$tty";
      ExecStart = lib.mkForce (
        pkgs.writeShellScript "numLockOnTty" ''
          for tty in /dev/tty{1..6}; do
              ${pkgs.kbd}/bin/setleds -D +num < "$tty";
          done
        ''
      );
    };
  };
}

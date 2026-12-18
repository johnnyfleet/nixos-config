# dad-photos - the photo server at dad's house.
#
# Purpose: give dad a network drive (Samba) to copy scanned photos to and from,
# serve them back through Immich, and keep an offsite copy with CrashPlan. Built
# from the pinned *stable* channel (flake.nix, nixos-26.11) on the LTS kernel, so
# it doesn't take breaking changes from unstable.
#
# Access model:
#   - SSH / deploys are Tailscale-only (core trusts tailscale0; ../common/server
#     keeps SSH off the LAN).
#   - Samba (137-139,445) and Immich (2283) are opened on the LAN so dad's
#     devices work.
#   - CrashPlan's web UI runs with host networking, so it is reachable on
#     tailscale0 only (the firewall blocks everything else).
#
# The library lives on its own partition mounted at /srv (see ./disk-config.nix).
# See ./README.md for the install runbook and docs/remote-install.md for the
# JetKVM / live-ISO side. Headless: no home-manager.
#
# Local test VM (no secrets needed):
#   nix build .#nixosConfigurations.dad-photos.config.system.build.vm
#   ./result/bin/run-dad-photos-vm
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.dadPhotos;

  # Everything the box serves lives on the data partition, mounted at /srv.
  dataDir = "/srv";
  photosDir = "${dataDir}/photos"; # dad's side: Samba shares + Immich external library
  immichDir = "${dataDir}/immich"; # Immich's own store (app uploads, thumbs, transcodes)

  # Host-only secrets, nested under `dad-photos:` in secrets/dad-photos.yaml.
  # That file is created after `sops-new-host dad-photos` (see README.md) and
  # must be `git add`ed so the flake can see it. Until it exists the host's own
  # secrets are left out, so the repo still evaluates.
  hasSecrets = builtins.pathExists ../../secrets/dad-photos.yaml;
  hostSecret = name: {
    sopsFile = ../../secrets/dad-photos.yaml;
    key = "dad-photos/${name}";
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

  options.dadPhotos = {
    hddSpindown = {
      enable = lib.mkEnableOption "putting the data disk into standby when idle (hdparm)";
      device = lib.mkOption {
        type = lib.types.str;
        default = "/dev/sda";
        description = "Disk to apply the idle timer to.";
      };
      timeoutSeconds = lib.mkOption {
        type = lib.types.int;
        default = 1200; # 20 minutes
        description = "Idle time before the disk is put into standby.";
      };
    };

    netThrottle = {
      enable = lib.mkEnableOption "a blunt egress bandwidth cap (so backups can't saturate the link)";
      interface = lib.mkOption {
        type = lib.types.str;
        default = "eth0";
        description = "Egress interface to shape.";
      };
      rate = lib.mkOption {
        type = lib.types.str;
        default = "20mbit";
        description = "tc rate, e.g. \"20mbit\".";
      };
    };
  };

  config = lib.mkMerge [
    {
      networking.hostName = "dad-photos"; # must match secrets/keys.nix (sops-new-host)

      # Stable + LTS: nixpkgs is pinned to nixos-26.11 in flake.nix, and this is
      # the release's long-term-support kernel (nixpkgs keeps `linuxPackages` on
      # the LTS, so it doesn't jump to a new major within the release).
      boot.kernelPackages = pkgs.linuxPackages;

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      # --- the library lives on its own partition, mounted by label ------------
      fileSystems."/srv" = {
        device = "/dev/disk/by-label/photos";
        fsType = "ext4";
        options = ["defaults" "noatime"];
      };

      # --- never sleep ---------------------------------------------------------
      systemd.targets.sleep.enable = false;
      systemd.targets.suspend.enable = false;
      systemd.targets.hibernate.enable = false;
      systemd.targets.hybrid-sleep.enable = false;
      services.logind.settings.Login = {
        HandleLidSwitch = "ignore";
        HandlePowerKey = "ignore";
        IdleAction = "ignore";
      };

      # --- users / groups for the shared library -------------------------------
      # `photos` owns the shared area; john (admin) + dad (Samba) + immich (reads
      # the external library) are members. dad's *Samba* password is set once with
      # `sudo smbpasswd -a dad` (Samba keeps its own password database).
      users.groups.photos = {};
      users.users.dad = {
        isNormalUser = true;
        description = "Dad (Samba access to the photo library)";
        group = "photos";
      };
      users.users.john.extraGroups = ["photos"];
      users.users.immich.extraGroups = ["photos"];

      # The data tree, created on first boot on the mounted /srv. 2775 + setgid so
      # whatever dad copies in stays group-readable/writable for Immich.
      systemd.tmpfiles.rules = [
        "d ${immichDir} 0750 immich immich -"
        "d ${photosDir} 2775 root photos -"
        "d ${photosDir}/incoming 2775 root photos -"
        "d ${photosDir}/library 2775 root photos -"
        "d ${photosDir}/shared 2775 root photos -"
        "d ${dataDir}/crashplan 0750 root root -"
      ];

      ############################ IMMICH #######################################
      services.immich = {
        enable = true;
        # Immich's own store (app uploads, generated thumbs/videos). Must be
        # writable by the immich user; created by the tmpfiles rule above.
        mediaLocation = immichDir;
        host = "0.0.0.0"; # reachable on the LAN for dad's browser + mobile app
        port = 2283;
        openFirewall = true; # LAN + tailscale (the firewall blocks everything else)
        # Face/object recognition. Wants a few GB of RAM and some CPU.
        machine-learning.enable = true;
        # Hardware transcoding: uncomment if the CPU has an Intel/AMD iGPU:
        # accelerationDevices = ["/dev/dri/renderD128"];
      };

      ############################ SAMBA ########################################
      services.samba = {
        enable = true;
        openFirewall = true; # dad's devices are on the LAN
        settings = {
          global = {
            workgroup = "WORKGROUP";
            "server string" = "dad-photos";
            "netbios name" = "dad-photos";
            security = "user";
            "map to guest" = "never";
            "socket options" = "TCP_NODELAY IPTOS_LOWDELAY";
          };
          incoming = {
            comment = "Drop newly scanned photos here";
            path = "${photosDir}/incoming";
            browseable = "yes";
            "read only" = "no";
            "valid users" = "dad john";
            "force group" = "photos";
            "create mask" = "0664";
            "directory mask" = "2775";
            "vfs objects" = "catia fruit streams_xattr"; # macOS-friendly
          };
          photos = {
            comment = "Sorted photo library (also scanned by Immich)";
            path = "${photosDir}/library";
            browseable = "yes";
            "read only" = "no";
            "valid users" = "dad john";
            "force group" = "photos";
            "create mask" = "0664";
            "directory mask" = "2775";
            "vfs objects" = "catia fruit streams_xattr";
          };
          shared = {
            comment = "General back-and-forth";
            path = "${photosDir}/shared";
            browseable = "yes";
            "read only" = "no";
            "valid users" = "dad john";
            "force group" = "photos";
            "create mask" = "0664";
            "directory mask" = "2775";
            "vfs objects" = "catia fruit streams_xattr";
          };
        };
      };
      # Makes the box show up in Windows Explorer's Network view.
      services.samba-wsdd = {
        enable = true;
        openFirewall = true;
      };

      ############################ CRASHPLAN (docker) ##########################
      # No NixOS package (proprietary Java app), so run the community image. Host
      # networking means the NixOS firewall - not Docker's own iptables rules -
      # governs access: its web UI (5800) is reachable only over Tailscale.
      modules.docker = {
        enable = true;
        enableOnBoot = true;
      };
      virtualisation.oci-containers.containers.crashplan = {
        image = "jlesage/crashplan-pro:latest";
        extraOptions = ["--network=host"];
        environment = {
          TZ = "Pacific/Auckland";
          USER_ID = "0";
          GROUP_ID = "0";
        };
        volumes = [
          "${dataDir}/crashplan:/config"
          "${photosDir}:/storage/photos:ro"
        ];
      };

      ############################ SYNCTHING ###################################
      # Syncs the library back to the Unraid box. Pairing (device IDs) is done in
      # the GUI - reach it through an SSH tunnel / over tailscale on 127.0.0.1:8384.
      services.syncthing = {
        enable = true;
        user = "john";
        group = "users";
        dataDir = "${dataDir}/syncthing";
        openDefaultPorts = true;
      };

      # --- HDD spindown (optional) --------------------------------------------
      # NOTE: while the OS lives on the same disk, the disk won't stay idle long
      # enough to actually spin down - this only helps once the library is on a
      # separate HDD. Off by default.
      systemd.services.hdd-spindown = lib.mkIf cfg.hddSpindown.enable {
        description = "Put ${cfg.hddSpindown.device} into standby when idle";
        wantedBy = ["multi-user.target"];
        after = ["local-fs.target"];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        path = [pkgs.hdparm];
        script = let
          # hdparm -S counts 5-second units and tops out at 255 (~21 min).
          ticks = builtins.min 255 (cfg.hddSpindown.timeoutSeconds / 5);
        in ''
          hdparm -S ${toString ticks} -B 127 ${cfg.hddSpindown.device}
        '';
      };

      # --- egress bandwidth cap (optional) ------------------------------------
      # Blunt: caps *all* uploads from the box, so CrashPlan can't saturate the
      # link. CrashPlan's own bandwidth limit (in its web UI) is more surgical.
      systemd.services.net-throttle = lib.mkIf cfg.netThrottle.enable {
        description = "Cap egress on ${cfg.netThrottle.interface} to ${cfg.netThrottle.rate}";
        wantedBy = ["multi-user.target"];
        after = ["network-online.target"];
        wants = ["network-online.target"];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        path = [pkgs.iproute2];
        script = ''
          tc qdisc replace dev ${cfg.netThrottle.interface} root tbf \
            rate ${cfg.netThrottle.rate} burst 64kb latency 400ms
        '';
      };

      environment.systemPackages = with pkgs; [
        btop
        curl
        duf
        hdparm
        ncdu
        restic
        tmux
      ];

      system.stateVersion = "26.11";
    }

    ######################### PRODUCTION SECRETS (sops) ###########
    (lib.mkIf hasSecrets {
      sops.defaultSopsFile = ../../secrets/dad-photos.yaml;
      sops.secrets."dad-photos/tailscale-authkey" = {};
      # Persistent, pre-approved, tagged key: the node comes up on the tailnet on
      # first boot with no interaction. See README.md.
      services.tailscale.authKeyFile = config.sops.secrets."dad-photos/tailscale-authkey".path;
    })

    ######################### LOCAL TEST VM #######################
    {
      virtualisation.vmVariant.virtualisation = {
        graphics = false; # serial console in the terminal
        cores = 4;
        memorySize = 6144; # Immich + ML is memory-hungry
        diskSize = 40960; # MB - Immich + Postgres + Docker images
        forwardPorts = [
          {
            from = "host";
            host.port = 2222;
            guest.port = 22;
          }
          {
            from = "host";
            host.port = 2283;
            guest.port = 2283;
          }
        ];
      };
    }
  ];
}

# Single-disk UEFI layout for the box at dad's house.
#
#   ESP   512M vfat  -> /boot
#   root  120G ext4  -> /
#   data  rest ext4  -> labelled `photos`, mounted at /srv by default.nix
#
# The data partition is deliberately given NO `mountpoint` here: /srv is mounted
# by label from default.nix. That means re-installing the OS does not depend on
# disko re-creating the partition. To reinstall without wiping the library,
# delete the `data` partition below before running disko/nixos-anywhere - the
# partition, its `photos` label and everything on it survive, and /srv remounts
# from the label. (Take a restic backup first anyway; the library is also synced
# to the Unraid box with Syncthing.)
{lib, ...}: {
  disko.devices = {
    disk.main = {
      # Override if the disk isn't /dev/sda, e.g. for an NVMe:
      #   disko.devices.disk.main.device = "/dev/nvme0n1";
      device = lib.mkDefault "/dev/sda";
      type = "disk";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "512M";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = ["umask=0077"];
            };
          };
          root = {
            # Fixed so there is room left for `data` below. 120G is roomy for
            # nix + Immich + Postgres + Docker images; shrink it if the disk is
            # small.
            size = "120G";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
              mountOptions = ["defaults" "noatime"];
            };
          };
          data = {
            size = "100%";
            content = {
              type = "filesystem";
              format = "ext4";
              # disko has no `label` option for ext4; pass it to mkfs directly.
              extraArgs = ["-L" "photos"];
              # No mountpoint - default.nix mounts /dev/disk/by-label/photos at /srv.
            };
          };
        };
      };
    };
  };
}

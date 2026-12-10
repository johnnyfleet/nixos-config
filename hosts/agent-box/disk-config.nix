# Unraid VM, VirtIO vdisk -> /dev/vda (60G), OVMF/UEFI. Based on
# ../nixos-anywhere-vm/disk-config.nix minus the BIOS boot partition:
# GPT with a 512M ESP and the rest as LVM (ext4 root), so the disk can grow later.
{lib, ...}: {
  disko.devices = {
    disk.main = {
      device = lib.mkDefault "/dev/vda";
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
            size = "100%";
            content = {
              type = "lvm_pv";
              vg = "pool";
            };
          };
        };
      };
    };
    lvm_vg.pool = {
      type = "lvm_vg";
      lvs.root = {
        size = "100%FREE";
        content = {
          type = "filesystem";
          format = "ext4";
          mountpoint = "/";
          mountOptions = ["defaults"];
        };
      };
    };
  };
}

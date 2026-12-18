# Placeholder - regenerated on the real machine during install by nixos-anywhere:
#
#   nixos-anywhere --generate-hardware-config nixos-generate-config \
#     ./hosts/dad-photos/hardware-configuration.nix \
#     --flake .#dad-photos root@<live-iso-tailnet-name>
#
# The disk layout lives in ./disk-config.nix (disko), so only the CPU / kernel
# module side of this file matters. The defaults below are a sane generic
# x86_64 SATA/NVMe machine; the real file will replace them.
{
  lib,
  modulesPath,
  ...
}: {
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = [
    "ahci"
    "nvme"
    "sd_mod"
    "usb_storage"
    "xhci_pci"
  ];
  boot.initrd.kernelModules = [];
  boot.kernelModules = [];
  boot.extraModulePackages = [];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}

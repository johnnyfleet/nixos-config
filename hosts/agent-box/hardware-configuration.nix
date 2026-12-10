# Unraid KVM guest (q35, OVMF, VirtIO disk + net).
# Placeholder until install: overwritten by
#   nixos-anywhere --generate-hardware-config nixos-generate-config ./hosts/agent-box/hardware-configuration.nix ...
{
  lib,
  modulesPath,
  ...
}: {
  imports = [(modulesPath + "/profiles/qemu-guest.nix")];

  boot.initrd.availableKernelModules = ["ahci" "xhci_pci" "virtio_pci" "virtio_blk" "virtio_scsi" "sr_mod"];

  networking.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}

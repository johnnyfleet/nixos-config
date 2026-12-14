# QtQR - QR code generator and decoder GUI
#
# Usage:
#   Import this module and set modules.qtqr.enable = true;
{
  pkgs,
  lib,
  config,
  ...
}: {
  options.modules.qtqr = {
    enable = lib.mkEnableOption "QtQR QR code generator and decoder";
  };

  config = lib.mkIf config.modules.qtqr.enable {
    environment.systemPackages = with pkgs; [
      qtqr

      # Optional: command-line tools for QR codes
      # qrencode  # Generate QR codes from terminal
      # zbar      # Decode QR codes from terminal
    ];

    # Optional: Set up file associations for common QR code operations
    # (This would go in home-manager if you want per-user associations)
  };
}

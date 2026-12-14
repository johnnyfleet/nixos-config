# QtQR Quick Start

## Install

Add to any host configuration:

```nix
# hosts/<hostname>/default.nix

imports = [
  ../common/optional/qtqr.nix
];

modules.qtqr.enable = true;
```

Then rebuild:

```bash
sudo nixos-rebuild switch --flake ~/.config/nixos-config#<hostname>
```

## Run

```bash
qtqr
```

Or find in app launcher: **Utilities** → **QtQR**

## Common Tasks

### Generate QR Code for WiFi

1. Open QtQR
2. Select **WiFi Network** from dropdown
3. Fill in:
   - SSID: Your network name
   - Password: Your WiFi password
   - Security: WPA/WPA2
4. Save the QR code
5. Guests can scan to connect!

### Decode QR from Screenshot

1. Take screenshot of QR code
2. Open QtQR
3. Click **Decode** → **From File**
4. Select your screenshot
5. Copy the decoded text

### Generate URL QR Code

1. Open QtQR
2. Select **URL**
3. Enter your URL
4. Adjust size/error correction as needed
5. Save or screenshot the preview

## Keyboard Shortcuts

- `Ctrl+S` - Save QR code
- `Ctrl+Q` - Quit
- `F1` - Help (if available)

## Tips

- **Error Correction Levels**:
  - L (7%) - Smallest QR code
  - M (15%) - Default
  - Q (25%) - Better for damaged codes
  - H (30%) - Best error correction

- **Pixel Size**: Larger = easier to scan from distance

- **Webcam**: Application auto-detects non-IR cameras

## Need CLI Instead?

```bash
# Generate QR code
echo "Hello World" | qrencode -o qr.png

# Decode QR code
zbarimg qr.png
```

Install these with:

```nix
environment.systemPackages = with pkgs; [
  qrencode
  zbar
];
```

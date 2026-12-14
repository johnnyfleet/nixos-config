# QtQR Installation and Usage Guide

## Installation

The qtqr package has been added to your NixOS configuration through a custom overlay. 

### System-wide Installation

Add to any host configuration in `hosts/<hostname>/default.nix`:

```nix
environment.systemPackages = with pkgs; [
  qtqr
  # ... other packages
];
```

### Per-User Installation (Home Manager)

Add to your user configuration in `home/<username>/<hostname>.nix`:

```nix
home.packages = with pkgs; [
  qtqr
];
```

### Quick Test

You can test the package without installing it:

```bash
nix run nixpkgs#qtqr
```

Or build it locally from this flake:

```bash
cd ~/.config/nixos-config
nix build .#qtqr
./result/bin/qtqr
```

## Applying the Changes

After adding qtqr to your configuration:

```bash
# For system packages
sudo nixos-rebuild switch --flake ~/.config/nixos-config#<hostname>

# For home-manager packages (if using standalone home-manager)
home-manager switch --flake ~/.config/nixos-config
```

## Using QtQR

### Launch the Application

```bash
qtqr
```

Or find it in your application launcher under "Utilities" or "Graphics".

### Generating QR Codes

1. Open QtQR
2. Select the type of content you want to encode from the dropdown:
   - Text
   - URL
   - Email
   - WiFi Network
   - etc.
3. Fill in the form fields
4. The QR code is generated in real-time
5. Save the QR code image using the "Save" button

### Decoding QR Codes

#### From an Image File
1. Click "Decode" → "From File"
2. Select an image file containing a QR code
3. The decoded content will be displayed

#### From Webcam
1. Click "Decode" → "From Webcam"
2. Select your camera if you have multiple
3. Point the camera at a QR code
4. The app will automatically detect and decode it

### Tips

- **WiFi Sharing**: Create a QR code with your WiFi credentials that guests can scan
- **Business Cards**: Generate QR codes with contact information (vCard format)
- **Testing**: The sample files in the `samples/` directory (from source) can be used for testing decoding

## Troubleshooting

### Webcam Issues

If you have multiple cameras and qtqr picks the wrong one:
- The latest version detects IR cameras and defaults to visible-light cameras
- You can manually select the correct camera from the dropdown

### ZBar Errors

If you get errors about ZBar when decoding:
- Make sure the image quality is good
- Try adjusting the lighting or camera angle
- Some very small or damaged QR codes may not decode

### Qt/Display Issues

If the application doesn't start or has display issues:
- Make sure you have a Qt5-compatible desktop environment
- Try setting `QT_QPA_PLATFORM=xcb` if using Wayland

## Package Details

- **Version**: 2.1 (unstable, 2026-10-25)
- **Source**: https://github.com/gjedeer/qtqr
- **License**: GPL-3.0-or-later
- **Location in config**: `pkgs/qtqr/default.nix`

## Related Tools

If you need command-line QR code generation:
- `qrencode` - for generating QR codes from the terminal
- `zbar-tools` - for decoding QR codes from the terminal

Both are available in nixpkgs:

```nix
environment.systemPackages = with pkgs; [
  qrencode
  zbar
];
```

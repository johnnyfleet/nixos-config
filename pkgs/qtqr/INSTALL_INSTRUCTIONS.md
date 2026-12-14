# Installing QtQR on Your NixOS System

## ✅ Package Status

The qtqr derivation has been successfully built and integrated into your NixOS configuration through an overlay. It's ready to use!

## 🚀 Quick Install (Recommended)

### Option 1: Using the Module (Easiest)

1. Edit your host configuration (e.g., `hosts/john-laptop/default.nix`):

```nix
{
  imports = [
    # ... existing imports ...
    ../common/optional/qtqr.nix
  ];

  # Enable qtqr
  modules.qtqr.enable = true;
}
```

2. Rebuild your system:

```bash
sudo nixos-rebuild switch --flake ~/.config/nixos-config#john-laptop
```

### Option 2: Direct Package Installation

Add directly to your host's package list:

```nix
# In hosts/<hostname>/default.nix
environment.systemPackages = with pkgs; [
  qtqr
  # ... other packages ...
];
```

### Option 3: Home Manager (User-Level)

Add to your home configuration (e.g., `home/john/john-laptop.nix`):

```nix
home.packages = with pkgs; [
  qtqr
];
```

## 📦 What's Included

The package includes:
- Main application: `qtqr`
- Desktop launcher entry
- Icons (PNG and SVG)
- Multiple language translations
- All required dependencies (PyQt5, zbar, qrencode, etc.)

## 🧪 Testing Before Install

You can test qtqr without installing it:

```bash
# Test from local build
cd ~/.config/nixos-config
nix-build -E 'with import <nixpkgs> {}; callPackage ./pkgs/qtqr/default.nix {}'
./result/bin/qtqr

# Or test with the overlay
nix run --impure --expr 'let overlay = (import ~/.config/nixos-config/overlays/default.nix).default; pkgs = import <nixpkgs> { overlays = [ overlay ]; }; in pkgs.qtqr'
```

## 🎯 Usage

After installation, run:

```bash
qtqr
```

Or find it in your application launcher under **Utilities** or **Graphics**.

## 📚 Documentation

- **Quick Start**: See `QUICK_START.md` for common tasks
- **Full Guide**: See `USAGE.md` for detailed usage instructions
- **Build Details**: See `BUILD_SUMMARY.md` for technical information

## 🔧 Troubleshooting

### "Command not found: qtqr"

Make sure you've rebuilt your system after adding the package:

```bash
sudo nixos-rebuild switch --flake ~/.config/nixos-config#<hostname>
```

### "Cannot find zbar" or similar errors

The dependencies should be automatically included. If you see this error, try:

```bash
# Check that qtqr is properly wrapped
which qtqr
readlink -f $(which qtqr)
```

### Application won't start

Check if Qt5 is properly set up:

```bash
# Should show qt libraries
ldd $(which qtqr) | grep -i qt
```

For Wayland users, you may need:

```bash
QT_QPA_PLATFORM=wayland qtqr
```

## 🎨 Integration Examples

### Add to Gaming Setup

```nix
# hosts/common/optional/gaming.nix or similar
environment.systemPackages = with pkgs; [
  steam
  mangohud
  qtqr  # For sharing friend codes
];
```

### Add to Productivity Suite

```nix
# Create a productivity module
environment.systemPackages = with pkgs; [
  libreoffice
  thunderbird
  qtqr  # For quick QR generation
];
```

## 🌟 Features Highlights

- ✅ Generate QR codes for WiFi, URLs, contacts, text
- ✅ Decode QR codes from files or webcam
- ✅ Real-time preview with adjustable parameters
- ✅ Multiple language support
- ✅ Save QR codes as PNG images
- ✅ Modern Qt5 interface

## 📝 Next Steps

1. **Install**: Choose one of the options above
2. **Rebuild**: Run `nixos-rebuild switch`
3. **Test**: Run `qtqr` or find it in your app launcher
4. **Enjoy**: Start generating and decoding QR codes!

## 🔗 Resources

- **Source**: https://github.com/gjedeer/qtqr
- **Blog Post**: https://cubiclenate.com/2024/10/09/qtqr-encode-and-decode-qr-codes-on-linux/
- **Local Derivation**: `~/.config/nixos-config/pkgs/qtqr/default.nix`
- **Optional Module**: `~/.config/nixos-config/hosts/common/optional/qtqr.nix`

## ✨ That's It!

You now have a fully-integrated QR code generator and decoder in your NixOS configuration. The package is available through the overlay and can be easily enabled on any host.

---

**Built with ❤️ for your NixOS configuration**

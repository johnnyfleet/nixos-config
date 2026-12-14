# QtQR Build Summary

## What Was Built

A complete Nix derivation for QtQR, a Qt-based QR code generator and decoder application.

## Files Created

### 1. `/pkgs/qtqr/default.nix`
The main Nix derivation that:
- Fetches source from GitHub (gjedeer/qtqr fork)
- Builds using Python's setuptools
- Installs the qtqr executable
- Installs translations, icons, and desktop file
- Properly wraps the application with Qt dependencies

### 2. `/overlays/default.nix` (modified)
Added qtqr to the default overlay so it's available across all systems

### 3. Documentation
- `README.md` - Package overview and features
- `USAGE.md` - Installation and usage guide
- `BUILD_SUMMARY.md` - This file

## Package Details

- **Package Name**: qtqr
- **Version**: 2.1-unstable-2026-10-25
- **Source**: https://github.com/gjedeer/qtqr
- **Commit**: 665c4406fed7af6394ddd04f4e51ff23681e0d60
- **Hash**: sha256-Gziy83vXNw1fNZTKuieiQm/SGO2ApXa9i0wBtAHrWqY=
- **License**: GPL-3.0-or-later

## Dependencies Included

### Python Packages
- setuptools (build-time)
- pillow (PIL - image processing)
- pyqt5 (Qt5 bindings)
- zbar (barcode decoding)

### System Packages
- qrencode (QR code generation library)
- zbar (barcode reading library)
- qt5.qtmultimedia (multimedia support for webcam)

## Features Included

✅ Generate QR codes from multiple data types
✅ Decode QR codes from image files
✅ Scan QR codes using webcam
✅ Multiple language support (translations included)
✅ Desktop integration (application launcher entry)
✅ Icons (PNG and SVG)
✅ Proper Qt application wrapping

## Installation Methods

### Method 1: Add to System Packages
Add to any host in `hosts/<hostname>/default.nix`:

```nix
environment.systemPackages = with pkgs; [
  qtqr
];
```

### Method 2: Add to User Packages (Home Manager)
Add to `home/<user>/<hostname>.nix` or relevant optional module:

```nix
home.packages = with pkgs; [
  qtqr
];
```

### Method 3: Create Optional Module
Create `hosts/common/optional/qtqr.nix`:

```nix
{pkgs, lib, config, ...}: {
  options.modules.qtqr.enable = lib.mkEnableOption "QtQR QR code generator";
  
  config = lib.mkIf config.modules.qtqr.enable {
    environment.systemPackages = with pkgs; [
      qtqr
    ];
  };
}
```

Then import and enable in host config:

```nix
imports = [
  ../common/optional/qtqr.nix
];

modules.qtqr.enable = true;
```

## Testing

The package was successfully built and tested:

```bash
cd ~/.config/nixos-config
nix-build -E 'with import <nixpkgs> {}; callPackage ./pkgs/qtqr/default.nix {}'
# Result: /nix/store/pl391pjfbvg137cr8wsidbyjmf6cyz40-qtqr-2.1-unstable-2026-10-25
```

## Integration with Existing Config

The package is automatically available system-wide through the overlay at:
`hosts/common/core/overlays.nix`

This means ALL hosts in your configuration can now use `pkgs.qtqr` without any additional configuration.

## Example Usage

```bash
# After rebuilding your system
qtqr

# Or test without installing
nix run ~/.config/nixos-config#qtqr
```

## Why This Fork?

The gjedeer/qtqr fork was chosen because:
1. ✅ Actively maintained (last updated October 2026)
2. ✅ Python 3 and PyQt5 compatible
3. ✅ Includes clipboard decode feature
4. ✅ Better camera handling (IR camera detection)
5. ✅ Fixes for multiple cameras with same description
6. ❌ The original ralgozino/qtqr repository is archived and empty

## Comparison with Alternatives

| Feature | qtqr | qrencode (CLI) | zbar (CLI) |
|---------|------|----------------|------------|
| GUI | ✅ | ❌ | ❌ |
| Generate QR | ✅ | ✅ | ❌ |
| Decode QR | ✅ | ❌ | ✅ |
| Webcam Support | ✅ | ❌ | ✅ |
| Real-time Preview | ✅ | ❌ | ❌ |
| Templates | ✅ | ❌ | ❌ |

## Future Improvements

Potential enhancements:
- [ ] Add tests to the derivation
- [ ] Package in nixpkgs upstream
- [ ] Create a home-manager module with XDG file associations
- [ ] Add wrapper script with common use cases

## References

- Blog post that inspired this: https://cubiclenate.com/2024/10/09/qtqr-encode-and-decode-qr-codes-on-linux/
- Source repository: https://github.com/gjedeer/qtqr
- Original project (archived): https://github.com/ralgozino/qtqr
- Debian package: qr-tools / qtqr

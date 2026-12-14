# QtQR Package Changelog

## [2.1-unstable-2026-10-25] - 2024-12-14

### Added
- Initial Nix derivation for qtqr
- Based on gjedeer/qtqr fork (commit 665c4406)
- Integrated into nixos-config overlay system
- Created optional NixOS module for easy enabling
- Full documentation suite:
  - README.md - Package overview
  - USAGE.md - Usage guide  
  - QUICK_START.md - Quick reference
  - BUILD_SUMMARY.md - Technical details
  - INSTALL_INSTRUCTIONS.md - Installation guide
  - CHANGELOG.md - This file

### Package Details
- Python 3.14 compatible
- PyQt5 based GUI
- Includes all language translations (de, en, es, fr, is, it, ja, ru, zh)
- Desktop file for application launcher
- Icons (PNG and SVG formats)
- Proper Qt application wrapping with wrapQtAppsHook

### Dependencies
- Python packages: setuptools, pillow, pyqt5, zbar
- System packages: qrencode, zbar, qt5.qtmultimedia
- Build tools: qt5.wrapQtAppsHook

### Integration
- Added to `overlays/default.nix` - available on all hosts
- Created `hosts/common/optional/qtqr.nix` module
- Ready for immediate use via `modules.qtqr.enable = true`

### Features Supported
- ✅ Generate QR codes from multiple data types
  - Text, URLs, Email, Phone numbers
  - WiFi credentials, Contacts (vCard)
  - GPS coordinates, SEPA payments, Bitcoin addresses
- ✅ Decode QR codes from image files
- ✅ Scan QR codes via webcam
- ✅ Real-time preview with adjustable parameters
- ✅ Multiple error correction levels
- ✅ Export as PNG images

### Why This Fork
Chose gjedeer/qtqr over the archived ralgozino/qtqr because:
- Active maintenance (last updated October 2026)
- Python 3 and PyQt5 compatibility
- Clipboard decode support
- Better camera handling with IR detection
- Fixes for multi-camera systems

### Installation Methods
1. Enable module: `modules.qtqr.enable = true`
2. Add to systemPackages: `environment.systemPackages = [ pkgs.qtqr ]`
3. Add to home packages: `home.packages = [ pkgs.qtqr ]`

### Build Verification
- ✅ Successfully builds with nix-build
- ✅ Overlay integration verified
- ✅ All dependencies resolved
- ✅ Qt wrapping functional
- ✅ Binary executable created at `$out/bin/qtqr`

### Notes
- Package is not yet submitted to nixpkgs upstream
- Currently maintained as part of this nixos-config
- Uses pyproject = true with setuptools build system
- Tested on NixOS unstable with Python 3.14

### Future Considerations
- [ ] Add automated tests to derivation
- [ ] Consider upstreaming to nixpkgs
- [ ] Create home-manager module with XDG file associations
- [ ] Add wrapper scripts for common CLI use cases
- [ ] Package zbar-gui scanner separately if needed

---

## Package Metadata

**Maintainer**: Local nixos-config  
**License**: GPL-3.0-or-later  
**Homepage**: https://github.com/gjedeer/qtqr  
**Source Hash**: sha256-Gziy83vXNw1fNZTKuieiQm/SGO2ApXa9i0wBtAHrWqY=  
**Platforms**: Linux (x86_64, aarch64)  
**Main Program**: qtqr

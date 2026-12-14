# QtQR

A Qt-based GUI for generating and decoding QR codes on Linux.

## Overview

QtQR is a desktop application built with PyQt5 that provides an easy-to-use interface for:
- **Generating QR codes** from various data types (text, URLs, emails, WiFi credentials, contacts, etc.)
- **Decoding QR codes** from image files
- **Scanning QR codes** using your webcam
- Real-time preview of generated codes with adjustable error correction and size

## Usage

After installing, you can run qtqr from your application menu or terminal:

```bash
qtqr
```

## Features

- Multiple QR code types supported:
  - Plain text
  - URLs and bookmarks
  - Email addresses
  - Phone numbers and SMS
  - Contact information (vCard)
  - WiFi network credentials
  - GPS coordinates
  - SEPA payments
  - Bitcoin addresses

- Decode from:
  - Image files (drag & drop supported)
  - Webcam (live scanning)
  
- Adjustable parameters:
  - Pixel size
  - Error correction level (L, M, Q, H)
  - Margin size

## Installation in NixOS

This package is available through the custom overlay in this configuration.

To add it to your system, include it in your `environment.systemPackages`:

```nix
environment.systemPackages = with pkgs; [
  qtqr
];
```

Or to install it in your Home Manager configuration:

```nix
home.packages = with pkgs; [
  qtqr
];
```

## Dependencies

- Python 3
- PyQt5
- qrencode (for encoding)
- zbar (for decoding)
- PIL/Pillow (for image processing)

All dependencies are automatically handled by the Nix derivation.

## Source

This package is based on the fork by gjedeer: https://github.com/gjedeer/qtqr

The fork includes improvements such as:
- Clipboard decode support
- Better camera selection (with IR camera detection)
- Updated for Python 3 and PyQt5

## License

GPL-3.0-or-later

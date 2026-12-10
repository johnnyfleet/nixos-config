# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a NixOS flake-based configuration repository managing multiple machines with Home Manager integration and SOPS secrets management.

## Common Commands

```bash
# Rebuild and switch to new configuration
sudo nixos-rebuild switch --flake ~/.config/nixos-config#<hostname>

# Available hostnames: john-laptop, john-sony-laptop, vm, minecraft-server, agent-box
# (john-laptop-test: john-laptop on a QEMU VM for rehearsing installs - docs/sops.md)

# Check flake for errors
nix flake check

# Format nix files (uses alejandra formatter)
nix fmt

# Update flake inputs
nix flake update

# Build VM for testing
nix build ./#nixosConfigurations.vm.config.system.build.vm
./result/bin/run-nixos-vm

# Secrets (full guide: docs/sops.md). Recipients live in secrets/keys.nix; .sops.yaml is generated.
sops secrets/common.yaml                  # edit (YubiKey PIN + touch)
sops-new-host <hostname>                  # pre-generate host key, register it, rekey
nix run .#sops-config                     # regenerate .sops.yaml after editing keys.nix
```

## Architecture

### Directory Structure

- `flake.nix` - Main entry point defining all nixosConfigurations
- `hosts/` - Machine-specific configurations
  - `hosts/<hostname>/default.nix` - Host entry point, imports core + optional modules
  - `hosts/<hostname>/hardware-configuration.nix` - Hardware-specific settings
  - `hosts/common/core/` - Imported by every host, desktop or headless (nix settings, locale, tailscale + firewall, sshd, sops, gc, CLI tools)
  - `hosts/common/desktop/` - Profile for GUI machines (networkmanager, pipewire, fonts, yubikey/pcscd, public SSH)
  - `hosts/common/server/` - Profile for headless boxes (key-only SSH over tailscale, NOPASSWD sudo, zram, `john-password`, `modules.server.testVm`)
  - `hosts/common/optional/` - Feature modules (desktop environments, docker, steam, etc.)
  - `hosts/common/users/` - User account definitions
- `home/` - Home Manager configurations per user
  - `home/<user>/core/` - Core user config, headless-safe (zsh, gnupg, editor, git identity)
  - `home/<user>/desktop/` - GUI-only user config (vscode, 1Password ssh agent, commit signing, desktop shell helpers)
  - `home/<user>/optional/` - Optional user features (gaming, dev-tools, work apps)
  - `home/<user>/<hostname>.nix` - Per-host user configuration entry point
- `secrets/` - SOPS secrets: `common.yaml` (all hosts), `<host>.yaml` (one host), `keys.nix` (recipients)

### Key Patterns

**New host**: import `hosts/common/core` plus either `hosts/common/desktop` or `hosts/common/server` (see `hosts/agent-box/` for a headless template); its home config imports `home/john/core` plus `home/john/desktop` on GUI machines only.

**Adding features to a host**: Import the module in `hosts/<hostname>/default.nix` from `hosts/common/optional/`

**Adding user features**: Import the module in `home/<user>/<hostname>.nix` from `home/<user>/optional/`

**Secrets**: Managed via sops-nix, wired up in `hosts/common/core/sops.nix`. Recipients are in `secrets/keys.nix` (`.sops.yaml` is generated from it - never hand-edit). Secrets accessed via `sops.secrets.<name>`. Home-manager secrets: declare at system level with `owner`, reference `osConfig.sops.secrets.<name>.path`. See `docs/sops.md`.

### Flake Inputs

- `nixpkgs` - nixos-unstable channel
- `home-manager` - User environment management
- `sops-nix` - Secrets management
- `plasma-manager` - KDE Plasma configuration
- `nixos-hardware` - Hardware-specific optimizations
- `disko` - Declarative disk partitioning
- `nix-index-database` - Command-not-found with comma
- `zen-browser`, `niri` - Additional packages

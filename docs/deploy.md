# Remote deploys with deploy-rs

`nixos-anywhere` installs a machine once (wipes the disk). After that, every change goes out
with [deploy-rs](https://github.com/serokell/deploy-rs): it builds on this machine, copies the
closure over SSH, activates it, then **must reconnect over a fresh SSH session** within
`confirmTimeout`. If it can't (you broke sshd, tailscale, the firewall...) the host rolls itself
back to the previous generation. `autoRollback` does the same if activation itself fails.

Nodes live in `flake.nix` under `deploy.nodes`.

## Deploy

```bash
cd ~/.config/nixos-config
nix develop                      # puts `deploy` on PATH (or: nix run github:serokell/deploy-rs -- ...)
deploy .#agent-box               # build here, copy, activate, confirm
deploy .#agent-box --dry-activate   # show what would change, activate nothing
deploy .#agent-box --boot        # only takes effect on next reboot
```

Like any flake command, it deploys the **working tree** (tracked files, committed or not).
Commit or stash unrelated WIP first.

`nix flake check` also runs deploy-rs's schema/activation checks for every node.

## tailscaled is never restarted by a deploy

Deploys go over Tailscale SSH, and those sessions are children of `tailscaled.service`
(`KillMode=control-group`). If a switch restarted tailscaled it would kill `activate-rs`
partway through the activation, rollback watchdog included. The server profile therefore sets
`systemd.services.tailscaled.restartIfChanged = false`: a switch shows "NOT restarting
tailscaled.service" and a tailscale upgrade takes effect at the next reboot. To apply it
sooner, run the restart outside the SSH session so it survives the drop:

```bash
ssh john@<host> 'sudo systemd-run --on-active=5 systemctl restart tailscaled'
```

## Before risky changes

1. Build it: `nix build .#nixosConfigurations.<host>.config.system.build.toplevel`
2. Boot it locally: `nix build .#nixosConfigurations.<host>.config.system.build.vm`
3. Deploy. If you're touching networking/SSH/tailscale, raise the timeout so you have time
   to check things by hand: `deploy .#<host> --confirm-timeout 120`.

## Rolling back by hand

```bash
ssh john@<host> 'sudo nix-env -p /nix/var/nix/profiles/system --rollback \
  && sudo /nix/var/nix/profiles/system/bin/switch-to-configuration switch'
```

Or pick an older generation from the systemd-boot menu on the console.

## Adding a node

```nix
deploy.nodes.<host> = {
  hostname = "<host>";   # Tailscale MagicDNS name
  sshUser = "john";      # needs NOPASSWD sudo + trusted-users (server profile + core)
  user = "root";
  magicRollback = true;
  autoRollback = true;
  confirmTimeout = 60;
  profiles.system.path = deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations.<host>;
};
```

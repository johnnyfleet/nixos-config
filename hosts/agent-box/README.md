# agent-box (Unraid VM on big-john, x86_64)

Headless NixOS VM for long-lived coding-agent sessions: SSH in over Tailscale, start
Claude Code / opencode / herdr inside tmux, detach, reattach later. First job: the
`beet-music-cleanup` repo (flake devshell via direnv + a local beets sandbox in Docker).

It is a **separate machine**: no virtiofs / 9p shares, nothing from `/mnt/user` is mounted.

| What | Where |
| --- | --- |
| Base system (nix, locale, tailscale, firewall trusting `tailscale0`, sops, CLI tools) | `hosts/common/core` |
| Headless profile: SSH keys only / no root / not public, NOPASSWD sudo, zram, `john-password` | `hosts/common/server` |
| Docker (`john` in the `docker` group) | `modules.docker` |
| Home: zsh, git, gnupg, neovim | `home/john/core` |
| Home: claude-code, opencode (OpenRouter, DeepSeek), herdr, tmux + agent markers, direnv/nix-direnv, gh | `home/john/optional/coding-agents.nix` |

Not on this box: desktop, flatpak, steam, tlp, 1Password, commit signing (agent commits are
unsigned - review them in PRs).

## Unraid VM settings

VMs → Add VM → Linux:

- **Machine:** Q35 (latest). **BIOS:** OVMF (no TPM). Matches `disk-config.nix` (GPT + ESP)
  and systemd-boot.
- **CPU:** host passthrough, 4 vCPUs. **Memory:** 8192 MB initial = max.
- **Primary vDisk:** Manual → `/mnt/cache/domains/agent-box/vdisk1.img`, 60G, raw, bus
  **VirtIO** (appears as `/dev/vda`). Use your cache pool's name if it isn't `cache` - keep it
  off the array.
- **Unraid Share / virtiofs:** none.
- **Network:** bridge `br0`, model virtio-net. It gets its own LAN IP from DHCP.
- **OS install ISO:** `isos/my-nixos-live.iso`, graphics VNC (to read the IP off the console).

The custom ISO doesn't need rebuilding for this install: nixos-anywhere runs from the laptop
and only needs root SSH with the GitHub keys, which the ISO already has (the YubiKey bits are
unused here). Copy it to Unraid's ISO share:

```bash
cd ~/.config/nixos-config/nixos-iso
ls result/iso/my-nixos-live.iso || nix build .#iso   # rebuild if the result link was GC'd
rsync -L --progress result/iso/my-nixos-live.iso root@big-john:/mnt/user/isos/
```

(Any stock NixOS ISO would work too.)

## Test locally

```bash
nix build .#nixosConfigurations.agent-box.config.system.build.vm
./result/bin/run-agent-box-vm          # serial console in the terminal; Ctrl-a x to quit
ssh -p 2222 john@localhost
```

The VM sets `modules.server.testVm = true`: no sops secrets, SSH open on eth0 for the port
forward. Disk state is in `./agent-box.qcow2` (delete it to start fresh). Tailscale is
enabled but not logged in.

## Secrets

`secrets/agent-box.yaml` (host-only), nested under `agent-box:`. Fill in the `REPLACE_ME`s
with `sops secrets/agent-box.yaml`:

```yaml
agent-box:
  tailscale-authkey: tskey-auth-...   # one-off, for first login
  openrouter-api-key: sk-or-v1-...
  github-token: github_pat_...
```

- **tailscale-authkey:** Tailscale admin → Settings → Keys → Generate auth key: not reusable,
  not ephemeral, **pre-approved**, tags `tag:agent`. Add `"tag:agent": ["autogroup:admin"]`
  to `tagOwners` in the ACL first. Tagged nodes don't expire, so there's no re-login later.
- **openrouter-api-key:** openrouter.ai → Keys. Give it a credit limit.
- **github-token:** a fine-grained PAT (github.com → Settings → Developer settings →
  Fine-grained tokens). Repository access: only selected repos (start with
  `beet-music-cleanup`). Permissions: Contents read/write, Pull requests read/write
  (Metadata read is automatic). Expiry 90 days. It's exported as `GH_TOKEN` in zsh, so `gh`
  and `git push` over https (gh's credential helper) both use it.
  A PAT rather than a deploy key: a deploy key covers one repo and can push but can't
  open PRs, so you'd need one per repo plus a token for `gh` anyway.

Also from `common.yaml`: `john-password`. It must be a crypt **hash**, because the server
profile sets `hashedPasswordFile`. It's only used for console login (sudo is passwordless).
Check it with `sops -d --extract '["john-password"]' secrets/common.yaml | cut -c1-3` (expect
`$y$` or `$6$`). Make a new one with `mkpasswd -m yescrypt`.

Where they end up: `/run/secrets/{tailscale-authkey,openrouter-api-key,github-token}`
(the last two owned by `john`), `/run/secrets-for-users/john-password`. opencode reads the
OpenRouter key via `{file:...}` in its config, and zsh reads the token at shell start. Neither
value goes into the Nix store.

To rotate one: `sops secrets/agent-box.yaml`, deploy, then open a new shell.

## Install (docs/sops.md path A, from john-laptop)

1. Create the VM (above) and boot the ISO. Note its LAN IP from the VNC console (`ip a`).
2. Register the host key (YubiKey PIN + touch). This replaces the `agent-box = null`
   placeholder in `secrets/keys.nix` and re-encrypts `common.yaml` and `agent-box.yaml`:
   ```bash
   cd ~/.config/nixos-config
   sops-new-host agent-box
   #   -> Host key is in: /tmp/sops-new-host-agent-box.XXXXXX/etc/ssh/
   sops secrets/agent-box.yaml        # paste the three values
   git add -A secrets .sops.yaml
   ```
3. Install:
   ```bash
   nixos-anywhere --extra-files /tmp/sops-new-host-agent-box.XXXXXX \
     --generate-hardware-config nixos-generate-config ./hosts/agent-box/hardware-configuration.nix \
     --phases disko,install \
     --flake .#agent-box root@<vm-lan-ip>
   ```
   `--phases disko,install` skips kexec (the ISO is already an installer) and the reboot (it
   would boot the ISO again).
4. In Unraid: stop the VM, remove the ISO from the VM's settings, start it.
5. Commit: `git add hosts/agent-box/hardware-configuration.nix && git commit -m "feat (agent-box): hardware config from install"`.

The first boot decrypts the secrets with the pre-generated key and runs `tailscale up` with
the auth key, so the VM shows up as `agent-box` (tagged `tag:agent`).

## SSH access

Only over Tailscale: port 22 on the LAN IP is dropped by the firewall, so `ssh john@<lan-ip>`
just hangs. Use the VNC console in Unraid if Tailscale is down.

**Tailscale SSH** is on (`services.tailscale.extraSetFlags = ["--ssh"]`). tailscaled answers
port 22 on the tailnet IP itself and checks your tailnet identity against the ACL's `ssh`
rules, so no SSH keys are involved. The default `ssh` rule only covers your own untagged
devices (`autogroup:self`), not `tag:agent`. Add a rule to the tailnet policy (Access
controls), or every tailnet SSH connection to the box is refused:

```jsonc
"ssh": [
  // ...the existing autogroup:self rule...
  {
    "action": "accept",                 // "check" re-prompts in the browser every 12h -
    "src":    ["autogroup:member"],     //   that breaks unattended nixos-rebuild deploys
    "dst":    ["tag:agent"],
    "users":  ["john"]                  // never root
  }
]
```

`autogroup:member` lets every member of your tailnet in. If others share the tailnet, use
your login email instead. Then either of these works:

```bash
tailscale ssh john@agent-box
ssh john@agent-box        # plain ssh to the tailnet name: also handled by Tailscale SSH
```

## First login

```bash
ssh john@agent-box
claude          # log in interactively: it prints a URL to open on the laptop
```

Claude Code's login is **not** a sops secret. It's stored in `~/.claude` on the box.

## Post-install checks

```bash
ssh john@agent-box
sudo ls -l /run/secrets /run/secrets-for-users     # all four present
tailscale status                                   # agent-box online, tag:agent
docker run --rm hello-world
herdr --version
claude --version
opencode run "reply with the word ok"              # DeepSeek via OpenRouter
gh auth status                                     # token from GH_TOKEN
```

## Cleanup

- Save `/tmp/sops-new-host-agent-box.*/etc/ssh/ssh_host_ed25519_key` to 1Password, so a
  reinstall keeps the same identity (`sops-new-host agent-box --out <dir>` reuses it), then
  `rm -rf /tmp/sops-new-host-agent-box.*`.
- Revoke the Tailscale auth key in the admin console. The node keeps its own state in
  `/var/lib/tailscale`.

## Later deploys

Build on the box itself: it has the CPU, and the laptop then doesn't upload closures over
Tailscale. Both are x86_64, so building on the laptop (drop `--build-host`) works too.

```bash
nixos-rebuild switch --flake .#agent-box --target-host john@agent-box --build-host john@agent-box --sudo
```

## Follow-up (not done here)

- **Read-only access to big-john:** a Tailscale ACL so `tag:agent` can only reach a
  read-only SSH endpoint on big-john, never root. Until then the default ACL decides what
  `tag:agent` can reach.
  Note that `core` lists the Attic cache on big-john (`:8085`) as a substituter. If the ACL
  blocks it, builds fall back to cache.nixos.org after the 5 s connect timeout. Allow
  `tag:agent` → `big-john:8085` if you want the cache.

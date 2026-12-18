# Installing a machine you can't physically reach

For a NixOS box at a remote site (e.g. `dad-photos`, at a relative's house in
another country) where you have a **JetKVM** (KVM-over-IP + virtual media, itself
on the tailnet) but nobody technical on site.

The shape of the problem:

- The JetKVM's Tailscale membership gets you to the **JetKVM web UI** (screen,
  keyboard, virtual media). It does **not** put the *machine's* OS on your
  tailnet.
- So to run `nixos-anywhere` from your laptop, the **live ISO** must join the
  tailnet too. `nixos-iso/` is configured for this (`services.tailscale`); you
  bring an **ephemeral** auth key and enable it once on the console.
- **No YubiKey can be on site.** Do every `sops` step on your laptop *before*
  shipping anything; the machine only receives a pre-generated host key.

This is the `docs/sops.md` "path A" flow, with Tailscale replacing the LAN IP.

## 1. Prepare everything in git (on john-laptop)

```bash
cd ~/.config/nixos-config
# host config already exists: hosts/<host>/{default,disk-config,hardware-configuration}.nix

sops-new-host <host>          # YubiKey PIN + touch: generates the host key,
                              # registers its age recipient, rekeys secrets
sops secrets/<host>.yaml      # fill in the tailscale-authkey etc.
git add -A secrets .sops.yaml
git commit -m "feat: add <host> sops recipient"
```

`--generate-hardware-config` fills in `hardware-configuration.nix` during the
install, so you don't need to know the CPU beforehand.

## 2. Make a tailnet key for the *live* session

Tailscale admin → **Settings → Keys → Generate auth key**:

- **Ephemeral: on** (the node disappears when it goes offline - you don't want a
  throwaway `my-nixos-live` lingering in the tailnet).
- **Pre-approved: on**; tagged if your ACL uses tags.
- Single-use is fine - this is one boot.

Keep it to paste in step 4. (Alternatively use interactive `tailscale up` and
paste the login URL into your browser, but the ephemeral key is fewer steps.)

## 3. Boot the live ISO at the remote site

1. In the JetKVM web UI, mount `nixos-iso/result/iso/my-nixos-live.iso` as
   virtual media and boot it. Rebuild it first if `nixos-iso/` changed:
   `cd nixos-iso && nix build .#iso`.
   > Virtual media streams the ISO over the WAN - a multi-GB image is slow and
   > can drop. A small USB stick mailed to site (or mounting from a fast URL) is
   > more reliable if you have the option.
2. Wait for the graphical ISO to reach the desktop.

## 4. Put the live ISO on the tailnet

On the JetKVM console (this is the only step that needs the console):

```bash
sudo tailscale up --authkey=<ephemeral-key> --ssh
tailscale status            # confirm it's up; note the name (my-nixos-live)
```

`--ssh` turns on **Tailscale SSH**: tailscaled takes over port 22 on the tailnet
IP, authenticating by your tailnet identity against the ACL's `ssh` rules (so no
GitHub keys / `authorized_keys` are involved *for tailnet connections*). The
default tailnet ACL already allows your own untagged devices (`autogroup:self`) in
**check mode**, which means the first connection pops a re-auth URL in your browser
(once per 12 h). If you'd rather not deal with that, add a rule with
`"action": "accept"` for `src: autogroup:member` → `dst: autogroup:self`.

This does **not** disable the ISO's normal SSH: its `sshd` keeps your GitHub keys
and `openFirewall` is on, so when you're on the same LAN you can still use plain
key-based `ssh root@<lan-ip>`. Tailscale SSH only claims port 22 for tailnet
traffic.

From here on, everything is from your laptop over Tailscale - no more console.

## 5. Install over Tailscale

```bash
ssh root@my-nixos-live      # or: tailscale ssh root@my-nixos-live
```

(The live ISO only has `root` and `nixos`, so name the user explicitly - a bare
`ssh my-nixos-live` would ask for your local username, which doesn't exist there.)

then

```bash
nixos-anywhere \
  --extra-files /tmp/sops-new-host-<host>.XXXXXX \
  --generate-hardware-config nixos-generate-config ./hosts/<host>/hardware-configuration.nix \
  --phases disko,install \
  --flake .#<host> root@my-nixos-live
```

- Because Tailscale SSH claims port 22, `nixos-anywhere` connects through it -
  satisfy the check-mode re-auth first (step 4) so it doesn't stall.
- `--extra-files` drops the pre-generated host key at `/etc/ssh/` on the new
  disk, so sops-nix decrypts on the **first** boot - no second round trip.
- `--phases disko,install` skips kexec (the ISO is already an installer) and the
  reboot.
- If your tailnet ACL requires a specific user, connect as your own tailnet user
  instead of `root` (`nixos-anywhere ... john@my-nixos-live`).

Then commit the generated hardware config:

```bash
git add hosts/<host>/hardware-configuration.nix && git commit -m "feat (<host>): hardware config"
```

## 6. First boot

The installed system comes up on the tailnet as `<host>` (the persistent auth key
from `secrets/<host>.yaml` is used on first boot). From then on:

```bash
ssh john@<host>
deploy .#<host>          # docs/deploy.md
```

## Recovery

The JetKVM is your out-of-band path if Tailscale/SSH on the installed system ever
breaks: mount the ISO again (or just use the console), and you can fix the
running system by hand. The `deploy` flow's magic rollback (`docs/deploy.md`)
covers the common case of a bad deploy.

## Notes / gotchas

- The live ISO gets a fresh host key every boot and its hostname is
  `my-nixos-live`; ephemeral nodes may get a `-1` suffix. Reach it by tailnet name.
- Tailscale SSH is also re-applied on start by `tailscaled-set`. On the live ISO
  that unit can run before you've logged in (`tailscaled-autoconnect` doesn't
  exist without a baked auth key), which is exactly why the `--ssh` flag belongs
  on the `tailscale up` command in step 4 - if you see a failed
  `tailscaled-set.service` on the live ISO, it's cosmetic.
- Don't bake the auth key into the ISO. Provision it at runtime (step 4) so the
  secret isn't in the image, and so you can rotate it per install.
- Keep all `sops` operations on your laptop; `sops-new-host` must run where a
  YubiKey is. (The ISO ships `sops-breakglass` via 1Password as a fallback, but
  you shouldn't need it.)

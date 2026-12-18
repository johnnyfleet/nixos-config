# dad-photos

Photo server at dad's house: **Immich** (view/search) + **Samba** (drop box) +
**CrashPlan** (offsite backup) + **Syncthing** (sync to the Unraid box). Built
from the pinned **stable** channel (`nixpkgs-stable` = nixos-26.11, see
`flake.nix`) on the **LTS** kernel, and managed remotely over **Tailscale**.

Because there's no YubiKey at dad's house, all `sops` work happens on your laptop
*first*; the machine only ever receives a pre-generated host key (see
`docs/sops.md` and `docs/remote-install.md`).

## Layout

Everything the box serves is on a separate partition mounted at **`/srv`** (its
own partition so a reinstall of `/` doesn't touch it - see `disk-config.nix`):

| Path | What | Owner |
|---|---|---|
| `/srv/photos/incoming` | Samba share **`incoming`** - drop fresh scans here | `root:photos` 2775 |
| `/srv/photos/library`  | Samba share **`photos`** + Immich *external library* (read-only scan) | `root:photos` 2775 |
| `/srv/photos/shared`   | Samba share **`shared`** - general back-and-forth | `root:photos` 2775 |
| `/srv/immich`          | Immich's own store (mobile-app uploads, thumbs, transcodes) | `immich:immich` |
| `/srv/crashplan`       | CrashPlan's config/state | `root:root` |
| `/srv/syncthing`       | Syncthing's state | `john:users` |

Suggested workflow with dad:

1. Dad scans to a folder and copies it into **`incoming`** (Windows: `\\dad-photos\incoming`).
2. You both triage: keepers move to **`library`**, junk gets deleted.
3. In Immich → *Administration → External Libraries*, add `/srv/photos/library`
   (read-only). Immich scans it in place, so the originals stay exactly where dad
   put them. Immich's own uploads (from the phone app) live under `/srv/immich`.

## Ports / access

| Service | Port | Reachable from |
|---|---|---|
| SSH, deploys, CrashPlan UI (5800) | 22 / 5800 | **Tailscale only** |
| Immich | 2283 | LAN + Tailscale |
| Samba | 137-139, 445 (+ 3702, 5357 wsdd) | LAN |
| Syncthing | 22000 (+ 21027) | LAN + Tailscale |

## Secrets

`secrets/dad-photos.yaml` (host-only), nested under `dad-photos:`:

```yaml
dad-photos:
  tailscale-authkey: tskey-auth-...   # persistent, pre-approved, tagged, non-expiring
```

- **tailscale-authkey:** Tailscale admin → Settings → Keys → Generate auth key:
  *not* reusable, *not* ephemeral, **pre-approved**, tagged (e.g. `tag:server`).
  Add `"tag:server": ["autologin"]` / the tag to `tagOwners` in the ACL first.
  Tagged nodes don't expire, so there's no re-login later.
- The host's own secrets are only declared once `secrets/dad-photos.yaml` exists
  (see `hasSecrets` in `default.nix`), so the repo evaluates before then.
- **Samba** is *not* sops-managed: set dad's SMB password once with
  `sudo smbpasswd -a dad` (Samba has its own password database).

## Install (from john-laptop)

Follow `docs/remote-install.md`. Short version:

```bash
cd ~/.config/nixos-config
sops-new-host dad-photos            # YubiKey PIN + touch; registers the host key
sops secrets/dad-photos.yaml        # paste the tailscale-authkey
git add -A secrets .sops.yaml
# boot the live ISO at dad's (via JetKVM) and `sudo tailscale up --authkey=<ephemeral>`
nixos-anywhere \
  --extra-files /tmp/sops-new-host-dad-photos.XXXXXX \
  --generate-hardware-config nixos-generate-config ./hosts/dad-photos/hardware-configuration.nix \
  --phases disko,install \
  --flake .#dad-photos root@my-nixos-live
git add hosts/dad-photos/hardware-configuration.nix
git commit -m "feat: add dad-photos"
```

After first boot the box is on the tailnet as `dad-photos`. Then:

```bash
ssh john@dad-photos 'sudo smbpasswd -a dad'   # set the SMB password
deploy .#dad-photos                            # subsequent changes (docs/deploy.md)
```

## To turn on later

Set these in `default.nix`:

- `dadPhotos.hddSpindown.enable = true;` (+ `device`) once the library is on a
  *separate* HDD - it does nothing while the OS shares the disk.
- `dadPhotos.netThrottle = { enable = true; interface = "eth0"; rate = "20mbit"; };`
  as a blunt upload cap. Prefer CrashPlan's own bandwidth limit in its web UI.
- `services.immich.accelerationDevices = ["/dev/dri/renderD128"];` if the CPU has
  an iGPU, for hardware transcoding.

## Reinstalling without losing the library

`/srv` is its own partition, mounted by label (`photos`). To reinstall just the
OS, delete the `data` partition from `disk-config.nix` before running
disko/nixos-anywhere: the partition and its label survive, and `/srv` remounts.
Take a restic backup first regardless.

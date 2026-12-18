# Installing Astra, switching back, and recovery

> Status: pre-release. Astra is built on Fedora Kinoite 45 for x86_64 and aarch64 (ARM64).
> An installer ISO is not available yet; today you switch an existing Fedora Kinoite 45 system.

## Switch from Fedora Kinoite

1. Download the switch script and run it — it checks first and asks before changing anything:

   ```bash
   curl -fsSLO https://raw.githubusercontent.com/cristiparaschiv/astra/main/tools/switch-to-astra.sh
   bash switch-to-astra.sh --check     # only the checks
   bash switch-to-astra.sh             # checks, explanation, confirmation, switch
   ```

   It checks: Fedora Atomic, Fedora 45, x86_64/aarch64, `bootc` present, about 12 GB free space. It notes (but
   doesn't stop on) a pending update, packages you added with `rpm-ostree install` (they are kept), and NVIDIA
   graphics (Astra doesn't include NVIDIA's own driver yet).

2. Restart, then choose **Astra** on the login screen.

**Updates are signed.** The switch script installs Astra's public key first and switches with signature
checking on, so this download and every later update must be signed by Astra's build
(`/etc/containers/policy.json`, key in `/etc/pki/containers/astra.pub`).

**Channels.** `ghcr.io/cristiparaschiv/astra:latest` is what users receive. New builds (weekly, Mondays) first go
to `:testing`; to try them: `sudo bootc switch --enforce-container-sigpolicy ghcr.io/cristiparaschiv/astra:testing`
(and back with `:latest`).

**What is kept:** your files, your accounts, your apps from Flathub, packages you added with `rpm-ostree`.

**What Astra asks about:** if your apps use your own look (for example Breeze Dark), the welcome asks whether
Astra may change how apps look. If you agree, your current settings are copied to
`~/.local/state/astra/look-backup/` first, and **Appearance › Apps › Restore my previous look** puts them back.
If you decline, Astra changes only the desktop itself (panel, dock, menus), not your apps.

## Switch back to Fedora Kinoite

```bash
bash ~/astra/tools/switch-back.sh     # or download it like the switch script
```

It removes Astra's boot-menu addition (automatic recovery counting in `/boot/grub2/custom.cfg`), then makes your
previous system the default again — or, if that's no longer installed, downloads Fedora Kinoite. Restart to
finish. Your files are kept. Astra's settings in your home folder stay but do nothing under plain Plasma; your
own look is restored from the backup above if you used **Restore my previous look** first.

## When something goes wrong

| What you see | What happens / what to do |
|---|---|
| An update didn't start correctly | Nothing to do. Astra restarts into the previous version automatically (within about a minute) and tells you so on the desktop. The update is retried when a fixed one is available. |
| The desktop (panel and dock) is missing after login | Log out and choose **Plasma (Wayland)** at the login screen — the standard KDE desktop is always installed. Please report the problem. |
| The computer doesn't reach the login screen | At power-on, press **Esc** (or hold **Shift**) to show the boot menu and pick the second entry — that's the previous version. |
| You want to undo the last update yourself | `sudo rpm-ostree rollback`, then restart. |
| You added a package with `rpm-ostree install` and updates stopped | `rpm-ostree status` shows it; `sudo rpm-ostree uninstall <package>` removes it. Prefer Flathub apps or a Toolbx container for extra software (see PRD §6.9). |

## Known limitations (pre-release)

- No installer ISO yet; switch from Fedora Kinoite 45.
- Tested in a virtual machine (aarch64) and built for x86_64; real-hardware testing is next.
- NVIDIA's proprietary driver isn't included (open `nouveau` driver only).
- Shell text is English; translations can be added (`shell/translations/`).

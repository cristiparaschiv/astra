# Phase 0 Spike Report

**Date:** 2026-12-18
**Status:** Complete. Decisions taken 2026-12-18 (§7).
**Detailed log:** [`README.md`](README.md) (commands, evidence, incident write-up)

---

## 1. Summary

All five spike questions were answered with working code in the development VM.

| Step | Question | Result |
|---|---|---|
| 0 | Can we develop on Apple Silicon in a VM? | ✅ Fedora Kinoite 45 aarch64 in UTM with GPU-accelerated Wayland (virgl → Metal), SSH access |
| 1 | Can we build an Astra image, switch to it and back? | ✅ Single-layer build in ~4 min; `bootc switch` works; return to stock works via `rpm-ostree rollback` |
| 2 | Can Quickshell build a panel and dock on KWin? | ✅ With KDE's `org.kde.taskmanager` models: live window list, activation, virtual desktops |
| 3 | Can Quickshell replace plasmashell entirely? | ✅ Notifications, tray, wallpaper work; session survives shell crashes; auto-restart works |
| 4 | Does a broken update recover automatically? | ✅ Broken image → 4 failed boots → automatic rollback → working system in ~70 s, no user action |

**Recommendation:** adopt **shell option C′**. Quickshell replaces plasmashell and draws all of Astra's
shell UI; KDE's QML models and background services supply the data and system integration. Details in §3.

---

## 2. What we learned

### 2.1 Platform facts

- **Fedora 45** is current. `quay.io/fedora-ostree-desktops/kinoite:45` is multi-arch (amd64, arm64); an
  official aarch64 Kinoite installer ISO exists.
- **KWin 6.8.1 / Qt 6.11.2.** Fedora 45 KDE uses **Plasma Login Manager**, not SDDM.
- **KWin exposes to ordinary clients:** `zwlr_layer_shell_v1`, `org_kde_plasma_window_management`,
  `org_kde_plasma_virtual_desktop_management`, `org_kde_plasma_shell`, `kde_screen_edge_manager_v1`.
  **Not exposed:** `wlr-foreign-toplevel-management`, `ext-foreign-toplevel-list`, `ext-workspace`,
  `ext-session-lock`. So Quickshell's own window list, workspace and lock-screen integrations do not work on
  KWin. KDE's equivalents must be used.
- **KDE QML modules on the base system:** task manager (windows, desktops), notification manager, system tray,
  network management, BluezQt, volume, battery, Kirigami. They all work inside Quickshell.
- **Services that outlive plasmashell:** kded6 (owns the tray watcher), polkit agent, KRunner, lock screen and
  logout greeters, Plasma Login Manager, KWin.

### 2.2 Shell (steps 2–3)

| Capability | Status | Note |
|---|---|---|
| Panels / dock surfaces | ✅ | layer-shell |
| Window list, icons, activation | ✅ | `TasksModel` + `Kirigami.Icon` |
| Virtual desktop list | ✅ | `VirtualDesktopInfo` |
| Virtual desktop switching | ⚠️ | No QML method; KWin D-Bus works. **Needs a small native helper** |
| Notification server | ✅ | Quickshell takes over `org.freedesktop.Notifications` automatically |
| System tray | ✅ | Quickshell SNI host with kded6 watcher; menus not yet exercised |
| Wallpaper | ✅ | background layer; JPEG XL supported |
| Shell crash | ✅ | session and windows survive; systemd restarts the shell and it re-takes notifications |
| Live development | ✅ | edit on Mac → `rsync` → Quickshell reloads in ~1 s; a broken edit keeps the last good config |

### 2.3 Image and updates (steps 1 and 4)

- **Build:** one `RUN` layer (`image/build.sh`), ~4 min in the VM. Each extra layer cost ~5 min because podman
  diffs the ~8 GB tree. `bootc container lint` passes clean (14 checks).
- **Switch:** `bootc switch` from local storage stages in ~2 min.
- **Return to stock:** `bootc rollback` **refuses** for ISO-installed Kinoite (not container-based);
  **`rpm-ostree rollback` works**, home untouched. README updated.
- **Automatic recovery needs two Astra additions on top of greenboot:**
  1. **Boot counting in GRUB.** Fedora Atomic's `grub.cfg` is generated once by bootupd and never regenerated when
     the image changes, so greenboot's counting fragment never reaches GRUB. Without it a failing check reboots
     forever (this caused the incident on the first attempt). `astra-boot-counting.service` installs the fragment
     into `/boot/grub2/custom.cfg` early at boot, including the first Astra boot after switching from stock.
  2. **Correct health checks**, tested on a live system before they go into an image.
- **Verified end to end:** a broken image (desktop shell removed) failed 4 times, the counter ran out, greenboot
  ran `bootc rollback`, and the working image booted and passed, in ~70 s.

### 2.4 Problems found along the way

| Problem | Status |
|---|---|
| Reboot loop: wrong health check (SDDM) + GRUB not counting | Fixed, tested; incident recorded |
| Fedora mirror served bad zchunk metadata in CI | Mitigated: zchunk off + retries |
| `bootc container lint` can't run under CPU emulation | `BOOTC_LINT=0` for emulated local builds only |
| Copied files owned by build user; dnf leftovers in `/var` | Fixed |
| Quickshell in COPR moved 0.3.1 → 0.3.2 during the day | Open: needs pinning (§7, decision 2) |
| greenboot's optional `01_update_platforms_check` fails (looks for ostree remotes) | Open: replace with an Astra registry check |
| `systemd-remount-fs.service` fails | Pre-existing on stock Kinoite; not ours |
| A failing update shows 3–4 visible reboots | Open: product requirement for calm recovery UX (§5) |

---

## 3. Shell recommendation: option C′

| | **A** Full custom | **B** Customised Plasma | **C′** Quickshell UI + KDE data and services (**recommended**) |
|---|---|---|---|
| Who draws the shell | Quickshell | plasmashell | Quickshell |
| Data (windows, network, Bluetooth, audio, battery) | Re-implemented, or Quickshell's modules | Plasma | **KDE QML models**, used from Quickshell |
| Background services | Re-implemented | Plasma | **Kept**: kded6, polkit agent, KRunner, lock/logout greeters, login manager |
| Distinct look and behaviour (H3) | High | Low–medium | High |
| Effort | Highest | Lowest | Medium |
| Proven in the spike | Partly (KWin lacks the protocols Quickshell's own window and workspace support need) | Not tested | **Yes** |

**Why C′:** the spike showed that A, done on KWin, inevitably becomes C′. Quickshell's own window-list and
workspace integrations rely on protocols KWin doesn't offer, while KDE's models work fine inside Quickshell. B is
cheapest, but it leaves us with Plasma's layout and configuration model, which is exactly what H3 (one coherent
desktop) wants to move past. C′ keeps KDE's tested plumbing and gives Astra full control of every surface the user
sees.

**What C′ means in practice:**

- **Astra builds:** panel/dock, launcher, quick settings, notification popups and center, on-screen displays
  (volume/brightness, i.e. implement `org.kde.osdService`), desktop background and context menu, first-boot welcome,
  and a small native helper for gaps such as desktop switching.
- **Astra reuses:** KWin, KDE QML models (task manager, network, BluezQt, volume, battery, notifications), KRunner
  (as a search backend, at least initially), lock screen, polkit agent, Plasma Login Manager, KDE System Settings
  (MVP), Discover (MVP).
- **Astra replaces in the session:** `plasma-plasmashell.service` with an Astra shell user service (restart on
  failure).

---

## 4. Effort estimate (MVP, relative sizes)

There is no velocity history yet, so these are relative sizes, not dates. S ≈ a day or two of focused work,
M ≈ several days, L ≈ one to two weeks, each including tests and review.

| Work package | Size | Depends on |
|---|---|---|
| Pin and package Quickshell (our own RPM, both architectures) | S | decision 2 |
| Session integration: Astra shell service replaces plasmashell, crash restart | M | — |
| Native helper module (KWin D-Bus: desktops, plus later gaps) | S | — |
| Panel and dock (windows, pinning, desktops, multi-monitor) | M | helper |
| Notifications: popups, center, history, Do Not Disturb | M | — |
| Quick settings: Wi-Fi, Bluetooth, volume and output, brightness, power profile, night light | L | — |
| On-screen displays (volume, brightness) | S | — |
| Launcher (apps, recents, settings search, keyboard navigation) | M | — |
| Design system tokens + Qt/GTK theme alignment | L | UX spec |
| First-boot welcome with layout presets (H2) | M | shell, tokens |
| Recovery UX: boot-splash message, post-rollback notification, health checks (H1) | M | — |
| Image hardening: Astra registry check, signing, switch-back cleanup | M | — |
| CI: native amd64 + arm64 builds, VM boot test, publish | M | — |

Rough total: **about 10–14 weeks** of implementation for the MVP shell and image, before user testing. This
assumes C′, no major KWin/Quickshell surprises, and reuse of KDE apps as listed. The UX/UI specification is the
main input that could change the total.

---

## 5. New requirements and PRD changes from the spike

1. **Recovery UX (H1):** during health-check failures, show a calm boot-splash message ("Checking the update…
   restoring the previous version"); after a rollback, a plain-language notification. Review the number of attempts
   (`GREENBOOT_MAX_BOOT_ATTEMPTS`, currently 3) for desktops.
2. **Switch back (PRD §6.1):** document `rpm-ostree rollback` for ISO installs, and remove Astra's
   `/boot/grub2/custom.cfg` block for a clean uninstall.
3. **Login screen:** theme Plasma Login Manager (already corrected in the PRD).
4. **Health checks** must be tested live before any image that enables automatic reboots.

---

## 6. Risks still open

| Risk | Severity | Mitigation |
|---|---|---|
| **x86_64 never built natively.** Only an emulated local build so far; CI's first run failed on a mirror | High until done | Push and run CI once now (decision 4) |
| Quickshell is young, and the COPR changes daily | Medium | Build our own pinned RPM; track upstream releases deliberately |
| KDE QML models are partly private APIs (e.g. `org.kde.plasma.private.*`) and may change between Plasma releases | Medium | Pin through the image; test every Fedora/Plasma bump in a beta image first; wrap usage behind Astra components |
| VM-only testing hides real-hardware issues (GPU, sleep, firmware, NVIDIA) | Medium | x86_64 reference hardware before MVP release |
| `ostree-unverified-image`: images aren't signed yet | Medium | Signing and verification policy in the architecture doc |
| A KWin crash still ends the Wayland session (not shell-specific) | Low | Upstream behaviour; out of scope |

---

## 7. Decisions (product owner, 2026-12-18)

| # | Decision | Outcome |
|---|---|---|
| 1 | Shell approach | **C′ approved** |
| 2 | Quickshell source | **Build our own pinned RPM** in CI from a chosen upstream release |
| 3 | Next document | Technical Architecture and Implementation Plan |
| 4 | Confirm x86_64 | **Push and run CI** |

Original questions:

1. **Shell approach:** approve **C′** (recommended), or choose A or B.
2. **Quickshell source:** build and pin **our own RPM** from a chosen upstream release in our CI (recommended),
   or use the community COPR, or Fedora's older official package.
3. **Next document:** proceed to the Technical Architecture and Implementation Plan based on these results.
4. **Confirm x86_64 now:** push the 8 local commits to GitHub and run the CI build once, so both architectures are
   proven natively before the architecture is fixed (recommended).

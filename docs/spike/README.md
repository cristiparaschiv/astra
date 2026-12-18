# Phase 0 technical spike

Plan from PRD §15. Each step records the question, what was done, the result and evidence.

| Step | Question | Status |
|---|---|---|
| 0 | Fedora Kinoite aarch64 in UTM with accelerated Wayland + SSH | Done |
| 1 | Derived image: build locally + multi-arch CI, switch, roll back | Done |
| 2 | Quickshell on KWin: panel, dock + window list, virtual desktops, notifications, tray | Done |
| 3 | Coexistence: Quickshell without `plasmashell` (A) or alongside Plasma services (C) | Done |
| 4 | Automatic rollback when the session fails to start (H1) | Done |

## Log

### 2026-12-18 — step 0 facts

- Current Fedora release: **45**.
- `quay.io/fedora-ostree-desktops/kinoite:45` (and `:44`) is a multi-arch image: `linux/amd64`, `linux/arm64`. There is no `:latest` tag, so versions are always pinned.
- An official aarch64 installer exists: `Fedora-Kinoite-Installer-45-1.4.aarch64.iso`
  at `https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Kinoite/aarch64/iso/`.
- Development host: Apple M5 Pro, 64 GB RAM, UTM installed.

### 2026-12-18 — step 1: first image build

- First CI run failed on arm64 at `dnf install`: `Librepo error: ... Unable to validate zchunk checksums`
  (a Fedora mirror served mismatched zchunk metadata; transient, not our bug).
  Fix: `--setopt=zchunk=False` plus up to 3 retries.
- Local build on the Mac (Docker, arm64 native): passes, `bootc container lint` 11 checks passed.
- Local amd64 build under emulation: package install passes (`fastfetch-2.68.1-1.fc45.x86_64`);
  `bootc container lint` fails with `Function not implemented (os error 38)` because the emulator lacks a syscall.
  Added `BOOTC_LINT=0` build arg for emulated local builds only; CI builds natively with lint on.
- Working rule: validate locally first, push only once confident.
- Still to do for step 1: switch the VM to the image and roll back (needs the VM from step 0).

### 2026-12-18 — development loop decided

- Work live in the VM (QML hot reload via rsync, config edits, `bootc usr-overlay` for package experiments).
- Build the image in the VM only to lock in working changes; switch the VM to the local image to confirm.
- CI set to manual trigger (`workflow_dispatch`) for Phase 0.

### 2026-12-18 — step 0 done, step 2 started

**VM (`ssh astra-dev`, 192.168.64.12):** Fedora Kinoite 45.1.4 aarch64, 8 vCPU, 8 GB RAM, 62 GB `/var`.
Plasma Wayland session; KWin 6.8.1, Qt 6.11.2.
GPU acceleration confirmed: `OpenGL renderer string: virgl (ANGLE (Apple, Apple M5 Pro, OpenGL 4.1 Metal))`,
compositing type OpenGL ES 3.0 (Mesa 26.2.3). → **Step 0 complete.**

**Host OS has no `dnf`** (only container images do), so `bootc usr-overlay` + dnf can't install packages
on the host. Package experiments on the host need `rpm-ostree install --apply-live` (layering, reversible).

**Quickshell availability (aarch64):** Fedora 45 official repos carry `quickshell-0.2.1^git20260209`;
COPR `errornointernet/quickshell` carries `0.3.1`. An official-repo package means the image may not need a COPR.

**Wayland globals KWin advertises to an ordinary client** (`wayland-info`):
- present: `zwlr_layer_shell_v1`, `org_kde_plasma_window_management`, `org_kde_plasma_virtual_desktop_management`,
  `org_kde_plasma_shell`, `kde_screen_edge_manager_v1`, `ext_idle_notifier_v1`, `ext_data_control_manager_v1`
- absent: `zwlr_foreign_toplevel_management_v1`, `ext_foreign_toplevel_list_v1`, `ext_workspace_manager_v1`, `ext_session_lock_manager_v1`

⇒ Quickshell's built-in toplevel/workspace support (wlr/ext protocols) is expected **not** to work on KWin.

**KDE QML modules present on the base system:** `org.kde.taskmanager`, `org.kde.notificationmanager`,
`org.kde.plasma.private.systemtray`, `org.kde.plasma.networkmanagement`, `org.kde.bluezqt`,
`org.kde.plasma.private.volume`, `org.kde.plasma.private.battery`, `org.kde.kirigami`.

⇒ **Hypothesis C′:** Quickshell renders Astra's UI; KDE's QML models supply data (windows, desktops,
network, Bluetooth, volume, battery). Test: `shell/spike/shell.qml` (panel with desktop switcher + clock,
dock with live window list via `TaskManager.TasksModel`). Waiting on Quickshell installation in the VM.

### 2026-12-18 — step 2: panel, dock, windows, desktops (first results)

Quickshell **0.3.1** layered in the VM from COPR `errornointernet/quickshell` (`rpm-ostree install --apply-live`;
pulls in `cpptrace`, `jemalloc`, `libdwarf`). An earlier `bootc usr-overlay` is still mounted until the next reboot.

Running `shell/spike/shell.qml` alongside plasmashell (see `shell/spike/README.md`):

| Capability | Result | How |
|---|---|---|
| Panel / dock surfaces on KWin | ✅ works | `PanelWindow` over `zwlr_layer_shell_v1` |
| Live window list with icons | ✅ works | `org.kde.taskmanager` `TasksModel` inside Quickshell; icons via `Kirigami.Icon { source: model.decoration }` |
| Activate a window from the dock | ✅ works | `TasksModel.requestActivate()`; verified Discover → Konsole active |
| Virtual desktop list, live updates | ✅ works | `VirtualDesktopInfo`; a desktop created via KWin D-Bus appeared immediately |
| Switch virtual desktop | ⚠️ works with workaround | `VirtualDesktopInfo` has no QML-callable switch method (`requestActivate ... is not a function`); KWin D-Bus `org.kde.KWin.setCurrentDesktop(int)` works. Spike calls it via `Quickshell.execDetached(qdbus-qt6 …)`; production needs a small native module |
| Live reload from the Mac | ✅ works | `rsync` → Quickshell reloads; a failed reload keeps the previous working config running |
| Scripted testing | ✅ | `IpcHandler` + `qs … ipc call spike <fn>`; screenshots via `spectacle -b -n -f` over SSH |

Not yet tested (step 3, conflicts with plasmashell's ownership): notification server, system tray host.
Observation: the dock's exclusive zone stacks with Plasma's panel; irrelevant once plasmashell is replaced.

### 2026-12-18 — step 3: Quickshell as the only shell (plasmashell stopped)

`systemctl --user stop plasma-plasmashell`, spike shell kept running. Before stopping, service owners were:
notifications → plasmashell; `org.kde.StatusNotifierWatcher` → **kded6** (unaffected); polkit agent →
`plasma-polkit-agent.service` (unaffected).

| Capability | Result | Notes |
|---|---|---|
| Notification server | ✅ works | Quickshell `NotificationServer` claimed `org.freedesktop.Notifications` automatically when plasmashell released it; `notify-send` with markup rendered as a popup card |
| System tray | ✅ works | `Quickshell.Services.SystemTray` sees both registered SNI items (Discover notifier, Xwayland video bridge); menus not yet exercised |
| Wallpaper | ✅ works | Background-layer `PanelWindow`; JPEG XL via `kimg_jxl` |
| Session without plasmashell | ✅ stable | Windows, KWin, polkit agent unaffected |
| Shell crash (SIGKILL) | ✅ session survives | KWin and all windows keep running |
| Auto-restart | ✅ works | `Restart=on-failure`: after SIGSEGV the shell restarted (`NRestarts=1`) and re-took the notification service |

Lost with plasmashell and **to be provided by Astra** (option A/C′ scope): application launcher (Meta key),
volume/brightness OSDs (`org.kde.osdService`), desktop right-click menu / desktop icons, Plasma's quick-settings
applets (network, Bluetooth, audio, battery were plasmoids, not SNI items).
Still separate processes (kept): KRunner, lock screen greeter, logout greeter, polkit agent, kded6.

Quickshell 0.3.1 also ships native `Bluetooth`, `Networking`, `WlSessionLock` (no `ext_session_lock` in KWin, so
lock screen stays KDE's) and `DBusMenu` modules — to compare with KDE's models for quick settings.

**Interim conclusion:** option A/C′ is technically viable on KWin 6.8. The remaining shell risk is effort
(launcher, quick settings, OSDs), not feasibility. Desktop switching needs a small native helper.

### 2026-12-18 — step 1/4: first switch to Astra → reboot loop (incident) and fix

**What happened.** First Astra image (Quickshell + greenboot + Astra health check) built in the VM
(~35 min: 7 layers × ~5 min, podman diffing the ~8 GB tree per layer) and switched to with
`bootc switch --transport containers-storage localhost/astra:dev` (staging took ~2 min).
After reboot the VM **rebooted endlessly**. Recovered by choosing the previous deployment in the GRUB menu.

**Cause 1 — wrong health check.** `astra-health: display manager (sddm) is not enabled`.
Fedora 45 KDE uses **Plasma Login Manager** (`display-manager.service → plasmalogin.service`); `sddm.service`
does not exist. The check had never been run on a live system. Fixed: check whatever
`display-manager.service` points to. Verified on the live host and inside the image before rebuilding.

**Cause 2 — GRUB never counted boot attempts.** greenboot logged `Boot counter is 3, rebooting to try again`
on every boot. Fedora Atomic's `/boot/grub2/grub.cfg` is generated once by bootupd from static fragments and is
**not regenerated when the image changes**; greenboot ships its counting fragment
(`/usr/lib/bootupd/grub2-static/configs.d/08_greenboot.cfg`) in the image, but it never reaches `/boot`.
`bootupctl update` only updates EFI binaries. Also, on the *first* switch from stock Kinoite the old system has
no greenboot to arm the counter.
Fix: `astra-boot-counting.service` (early boot, before greenboot) installs greenboot's fragment into
`/boot/grub2/custom.cfg` (sourced by grub.cfg via 41_custom) between markers; idempotent; restores `/boot` to ro.
Verified live: install + idempotent re-run + `grub2-script-check` OK; armed `boot_counter=2`, rebooted once →
`boot_counter=1`. **GRUB counting works with this fragment on aarch64 EFI.**

**Recovery note.** `bootc rollback` while booted into the *rollback* entry made the broken image default again
(it swaps relative to the booted deployment). Used `rpm-ostree cleanup -p -r` to remove it instead.

**Build speed.** Containerfile restructured to a single `RUN --mount=type=bind ... build.sh` layer.

**Lessons (process).** Run every health check and boot-path script on the live system before it goes into an
image; never enable automatic reboots without first proving the fallback path (counter decrements) works.

### 2026-12-18 — step 1 complete

- Single-layer build: **3 min 46 s** (was ~35 min). Fixed root ownership of copied files
  (`cp -a --no-preserve=ownership`) and dnf leftovers flagged by `bootc container lint`.
- Switched to `localhost/astra:dev` (45.dev.3) after deleting `/boot/grub2/custom.cfg`, so the first boot had to
  install boot counting itself: `astra: installed boot counting into /boot/grub2/custom.cfg`,
  `astra-health: OK (display manager: plasmalogin.service)`, `greenboot health-check passed`, `boot_success=1`.
  Single boot, Plasma session up.
- **`bootc rollback` cannot return to stock Kinoite** installed from the ISO: `Rollback is not container image
  based` (the ISO deployment tracks the ostree remote `fedora:fedora/45/aarch64/kinoite`).
  **`rpm-ostree rollback` works**: stock booted (no Astra files, no quickshell, home intact); rolling forward
  restored Astra. README updated. For the ISO-installed user base this matters for PRD §6.1 "switch back".
- Notes: optional greenboot check `01_update_platforms_check` fails ("No update platforms found": it looks for
  ostree remotes; bootc images update from a registry) → replace with an Astra registry check later.
  `systemd-remount-fs.service` fails on **stock** Kinoite too (fstab remount of the composefs root) — pre-existing.
- Leftover after switching back: `/boot/grub2/custom.cfg` keeps the counting block (inert unless `boot_counter`
  is set). Switch-back procedure should remove it for a clean uninstall.

### 2026-12-18 — step 4: broken update → automatic fallback (mostly proven)

Built `localhost/astra:broken` (`ASTRA_BREAK=1`: `/usr/bin/qs` removed); lint clean (14 checks, 0 warnings).
Its health check fails in the container as intended. Staged with `bootc switch`; `ostree-finalize-staged` and
`greenboot-set-rollback-trigger` confirmed active before rebooting.

Observed (journal, per boot):
- broken boot 1: `astra-health: desktop shell binary (qs) is missing` → reboot
- broken boot 2: same; `Boot counter is 2, rebooting to try again` → **counter decrementing**
- the product owner then picked the previous entry in GRUB by hand (the repeated reboots looked like the
  earlier loop — I had not warned clearly that several reboots were expected)
- on the previous deployment greenboot logged `GRUB kernel fallback detected - new deployment failed to boot` →
  `Making GRUB fallback permanent by rolling back to the currently booted deployment` → `astra:dev` default again,
  counter cleared.

Proven: failing check → reboot; counter decrements (Astra's `custom.cfg` counting works); greenboot detects a
fallback boot and makes it permanent. **Not yet observed:** GRUB selecting the previous entry on its own when the
counter reaches 0 (needed ~2 more failed boots, ~1 min). Broken deployment removed afterwards.

**Product finding (H1):** a failing update shows the user 3–4 rapid reboots before recovery. For a new Linux user
that looks like a broken computer. Requirements for the real implementation: show a calm boot-splash message during
health-check failures ("Checking the update… restoring the previous version"), and after fallback a plain-language
notification explaining what happened. Consider fewer attempts (`GREENBOOT_MAX_BOOT_ATTEMPTS`) for desktop use.

### 2026-12-18 — step 4 complete: fully automatic recovery

Rerun with the VM left alone. Staged `astra:broken`, trigger armed, one reboot. Journal:

| Boot | Image | greenboot |
|---|---|---|
| 1 (10:10:39) | broken | `qs is missing` → reboot |
| 2 (10:10:56) | broken | `Boot counter is 2, rebooting to try again` |
| 3 (10:11:13) | broken | `Boot counter is 1, rebooting to try again` |
| 4 (10:11:29) | broken | `Boot counter exhausted and next-deployment-id is set - initiating rollback` → `Deployment manager 'bootc' detected, attempting rollback` |
| 5 (10:11:49) | `astra:dev` | `greenboot health-check passed` |

**Broken update → working system in ~70 s with no user action.** In this run greenboot itself performed the
`bootc rollback` when the counter ran out; in the interrupted run, booting the previous entry was detected as a GRUB
fallback and made permanent. Both paths work. Broken deployment removed afterwards. **Step 4 complete.**

### 2026-12-18 — x86_64 confirmed natively (CI)

CI run 50256255912 (manual trigger), commit 88626ef: **Build amd64 ✅ (5 min 16 s), Build arm64 ✅ (8 min 52 s),
multi-arch manifest ✅.** Both: `bootc container lint` 14 checks passed, quickshell 0.3.2 installed for the native
arch, `uname -m` = x86_64 / aarch64. Published `ghcr.io/cristiparaschiv/astra:latest` and `:45`
(linux/amd64 + linux/arm64); the package is publicly pullable (anonymous manifest fetch: HTTP 200).

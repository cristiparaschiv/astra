# Astra — Technical Architecture and Implementation Plan

**Status:** Draft v0.1 (2026-12-18)
**Inputs:** [`PRD.md`](../PRD.md) v0.2, [`docs/spike/REPORT.md`](spike/REPORT.md) and its decisions (shell option C′,
Astra-built Quickshell).
**Scope:** Phase 1 (MVP). Later phases are mentioned only where the MVP design must leave room for them.

Items marked **[verify]** are design choices that rest on an assumption not yet tested; each has a task in §11.

---

## 1. Goals and constraints

| Source | Constraint |
|---|---|
| PRD §1, §6.1 | Delivered as a **bootc OS image** derived from Fedora Kinoite; existing Kinoite users switch with one command and can go back. |
| PRD §3.1 | MVP user is the **new Linux user**: no terminal, calm behaviour, no broken states. |
| PRD §3.3 | Differentiation: **H1** unbreakable updates, **H2** familiar first run, **H3** one coherent desktop. |
| PRD §5.5 | **x86_64 and aarch64** from every build; no architecture-specific code outside the build. |
| PRD §5.4 | No changes to Fedora outside the image build; Fedora kernel and signed boot chain (Secure Boot). |
| Spike decision 1 | **Shell option C′**: Quickshell draws the shell; KDE QML models and services supply data and integration. |
| Spike decision 2 | **Quickshell built and pinned by Astra.** |
| PRD §9 | One implementer (Claude), product owner reviews; work in small, verifiable increments; live development in the VM. |

---

## 2. System overview

```mermaid
flowchart TB
    subgraph User session
        SHELL["Astra Shell<br/>(QML on Quickshell)"]
        BRIDGE["astra-shell-bridge<br/>(C++ QML plugin)"]
        APPS["Applications<br/>(Flatpak, KDE apps)"]
    end
    subgraph KDE / Plasma platform kept
        KWIN["KWin (Wayland compositor)"]
        MODELS["KDE QML models<br/>taskmanager, plasma-nm, bluez,<br/>volume, battery"]
        KSVC["KDE services<br/>kded6, polkit agent, KRunner,<br/>lock screen, Plasma Login Manager"]
    end
    subgraph System
        UPD["astra-update-agent<br/>(bootc + Flatpak updates)"]
        HEALTH["Health and recovery<br/>greenboot + Astra checks + boot counting"]
        OS["Fedora Kinoite base<br/>kernel, systemd, PipeWire, NetworkManager, BlueZ"]
    end
    SHELL --> MODELS
    SHELL --> BRIDGE
    BRIDGE -- D-Bus --> KWIN
    KSVC -- "org.kde.osdService (D-Bus)" --> BRIDGE
    SHELL -- "layer-shell, KDE window protocols" --> KWIN
    APPS -- "notifications, tray (D-Bus)" --> SHELL
    SHELL -- D-Bus --> UPD
    UPD --> OS
    HEALTH --> OS
```

The image contains everything above. Nothing is installed or changed on a user's system outside a bootc deployment,
except per-user state in the home directory and the GRUB boot-counting block (§3.6).

---

## 3. Components

### 3.1 OS image (`image/`)

- **Base:** `quay.io/fedora-ostree-desktops/kinoite:<fedora>`, **pinned by digest** in `image/Containerfile` (`BASE_IMAGE`). A scheduled CI
  job opens a change that bumps the digest; the bump goes through the normal build and tests. Rebasing to a new
  Fedora release is a deliberate change, tested in the `testing` channel first.
- **Build:** a multi-stage `Containerfile`:
  1. **`builder` stage**, `FROM` the same pinned base plus build dependencies: builds Astra's RPMs (Quickshell,
     astra-shell-bridge, and so on) against **the exact Qt and KDE libraries in the image** (§6.2).
  2. **Final stage**, `FROM` the pinned base: installs the RPMs from `builder` and Fedora packages, copies system
     files, enables units, cleans up and runs `bootc container lint`. All in **one `RUN` layer** (the spike measured
     ~5 min per extra layer on 8 GB images).
- **Contents added to Kinoite (MVP):** Quickshell (Astra build), Astra shell, bridge, update agent, branding and theme
  packages, greenboot and Astra health checks, boot-counting guard, session integration, default configuration.
- **Not in the image:** user applications beyond Kinoite's defaults (Flathub is enabled; apps install as Flatpaks).

### 3.2 Session integration

The Astra session is the **Plasma Wayland session with plasmashell replaced by the Astra shell**. KWin, kded6,
KRunner, the polkit agent, the lock screen and the rest of the Plasma session stay as they are.

- `astra-shell.service` (systemd **user** unit): runs `qs -c astra` (Quickshell with Astra's config), `Restart=on-failure`
  with a start limit, `PartOf=graphical-session.target`, `WantedBy=plasma-core.target`.
- `plasma-plasmashell.service` gets a drop-in from the image that stops it from starting in the Astra session.
- **Two session entries** at the login screen:
  - **Astra** (default).
  - **Plasma** (fallback): the unmodified Plasma session. If the Astra shell is ever broken in a way health checks
    didn't catch, the user can still log in and use the computer. Also useful for development and comparisons.
- The drop-in tells the sessions apart with `ConditionEnvironment=!ASTRA_SESSION=1`; the Astra entry runs
  `env ASTRA_SESSION=1 startplasma-wayland`, and startplasma syncs it into the user manager (verified, V1).
- The shell replaces plasmashell's other session duties found so far: claiming `org.kde.plasmashell` (OSD, Meta key)
  and signalling the login splash (`org.kde.KSplash.setStage("desktop"|"ready")`).

### 3.3 Astra Shell (`shell/`, QML on Quickshell)

The shell is a Quickshell configuration installed at `/usr/share/astra/shell` and run with `qs -p`. It owns every
surface the user sees outside application windows.

```
shell/
  shell.qml                 # entry point: one ShellRoot, per-screen Variants
  surfaces/                 # what the user sees
    Panel/                  # top or bottom bar, per layout preset
    Dock/                   # pinned + running apps
    Launcher/
    QuickSettings/
    Notifications/          # popups + center + Do Not Disturb
    Osd/                    # volume, brightness, keyboard layout
    Desktop/                # wallpaper, desktop context menu
    Welcome/                # first-boot window (H2)
  services/                 # Astra.Services: adapter singletons (the only layer that touches data providers)
    Windows.qml  Desktops.qml  Network.qml  Bluetooth.qml  Audio.qml
    Power.qml  Notifications.qml  Updates.qml  Apps.qml  Settings.qml
  style/                    # Astra.Style: design tokens (generated, §3.7), shared controls
  config/                   # user preferences + layout presets (JsonAdapter-backed)
  tests/                    # Qt Quick Test cases for services and components
```

**Rules:**

1. **Surfaces never import data providers directly.** They use `services/` singletons. Each service exposes Astra's own
   small API, for example `Audio.volume`, `Audio.setVolume()` and `Audio.outputs`, and hides whether the data comes from a
   Quickshell module, a KDE model or the bridge. This contains the risk of KDE private-API changes (spike §6) and lets
   providers be swapped per domain.
2. **Data provider per domain** is chosen by evaluation in milestone M2 (§10), defaulting as follows:

   | Domain | First choice | Alternative | Notes |
   |---|---|---|---|
   | Windows, virtual desktops | KDE `org.kde.taskmanager` | — | Proven in spike; switching via bridge |
   | Notifications | Quickshell `NotificationServer` | — | Proven in spike |
   | Tray | Quickshell `SystemTray` | — | Proven; menus to test |
   | Audio | Quickshell `Pipewire` | KDE `plasma.private.volume` | Prefer public APIs |
   | Network | KDE `plasma.networkmanagement` | Quickshell `Networking` | plasma-nm covers VPN, Wi-Fi security, captive portals |
   | Bluetooth | KDE `org.kde.bluezqt` | Quickshell `Bluetooth` | BluezQt is a public KDE Framework |
   | Battery, power profiles | Quickshell `UPower` | KDE `plasma.private.battery` | |
   | Brightness | KDE PowerDevil (D-Bus) via bridge | — | One owner of brightness avoids conflicts |
   | Apps (launcher) | Quickshell `DesktopEntries` | — | |
   | Search beyond apps | KRunner (D-Bus runners) via bridge | — | **[verify]** |
   | Media | Quickshell `Mpris` | — | |

3. **Configuration:** system defaults in `/usr/share/astra/defaults/` (JSON); user overrides in `~/.config/astra/`;
   state (for example "welcome completed") in `~/.local/state/astra/`. Users never need to edit these files (PRD §6.14).
4. **Test hooks:** each surface exposes an `IpcHandler` (as in the spike) so automated tests can drive it and read its
   state. These are local to the user session and expose no privileged actions.

### 3.4 astra-shell-bridge (`bridge/`, C++ QML plugin)

A small Qt 6 QML module (`Astra.Bridge`) loaded by the shell. It covers what QML cannot do directly:

- **KWin control** over D-Bus: switch, create and remove virtual desktops (spike gap); later, window actions that the task
  manager model doesn't expose.
- **`org.kde.osdService` compatibility:** registers `/org/kde/osdService` under the bus name `org.kde.plasmashell` and
  forwards calls (volume, brightness, keyboard layout, …) to the shell's OSD surface. Without this, volume and
  brightness keys work but show no feedback. **[verify]** Which other callers expect `org.kde.plasmashell`.
- **Brightness and KRunner access** over D-Bus, if the evaluation in M2 confirms the need.

C++, not Rust: it is an in-process Qt plugin, and Qt's QML plugin tooling is C++-native. It uses **public Qt APIs only**,
so unlike Quickshell it does not need a rebuild for every Qt patch release, but it is still built in the `builder`
stage against the image's Qt.

### 3.5 astra-update-agent (`services/update-agent/`, Rust)

Updates the system without surprises (H1). A system service with a small D-Bus API on the system bus, plus timers:

- **OS image:** periodically `bootc upgrade` (download and **stage only**; never reboot by itself), on unmetered
  connections, with randomised delay. `bootc-fetch-apply-updates.timer`, which reboots, stays disabled.
- **Applications:** `flatpak update --noninteractive` (system and user installations) on the same schedule.
- **D-Bus `org.astra.Updates1`:** state (idle, checking, downloading, staged, error), staged version, and a
  "restart to update" action. Read access for everyone; actions through polkit. The shell's `Updates` service shows
  the "Restart when convenient" notification (PRD §6.7).
- **After a rollback:** reads the marker left by the health system (§3.6) and exposes it, so the shell can explain in
  plain language what happened.

Rust (PRD §5.2 preference) with `zbus`; it is the only long-running privileged Astra process. It drives `bootc` and
`flatpak` through their command-line interfaces, as documented, and parses `bootc status --json`.

### 3.6 Health and recovery (`image/system_files`, greenboot)

Proven end to end in the spike (broken image → automatic recovery in ~70 s).

- **greenboot** (Fedora package): `greenboot-healthcheck.service` enabled; `GREENBOOT_MAX_BOOT_ATTEMPTS` set by Astra
  (3 today; to be reviewed against the recovery UX).
- **`astra-boot-counting.service`:** installs greenboot's GRUB counting fragment into `/boot/grub2/custom.cfg` between
  markers, early at every boot (idempotent). Needed because bootupd never regenerates `grub.cfg` when the image
  changes. This is the **one Astra change outside the image**; the switch-back procedure removes it.
- **Required checks (Astra):** desktop shell runtime present and runnable; display manager configured; Astra shell
  configuration loads (headless QML load test) **[verify]**; essential units enabled.
- **Wanted checks:** Astra update registry reachable (replaces greenboot's `01_update_platforms_check`, which looks
  for ostree remotes and always fails on bootc images).
- **Recovery UX:** a `red.d` script shows a calm message on the boot splash during failed attempts
  (`plymouth display-message`) **[verify]**; a `green.d` script detects that a fallback happened and leaves a
  marker for the update agent, which surfaces a plain-language notification after login.
- **Rule:** every check and boot-path script is run on a live system before it goes into an image that can reboot
  automatically (spike incident).

### 3.7 Design system and theming (`design/`, `branding/`)

- **Single source of truth:** `design/tokens.json` (colour, type, spacing, radius, elevation, motion), light and dark.
- **Generated outputs** (build step, committed or generated in CI):
  - `shell/style/Tokens.qml` (QML singleton) for the shell;
  - a KDE colour scheme and `kdeglobals` defaults for Qt/KDE apps (Breeze style with Astra colours);
  - GTK 3/4 and libadwaita colour CSS, so Flatpak and GTK apps match as far as their toolkits allow;
  - Plymouth theme, Plasma Login Manager theme, lock-screen look, wallpaper and cursor defaults.
- **Icons:** Breeze for the MVP; Astra-specific icons only where the shell needs them.
- The UX/UI Design Specification (PRD follow-up document 2) defines token values; until then a placeholder token set
  keeps all surfaces consistent and easy to restyle.

### 3.8 Welcome (H2)

A window of the shell (`surfaces/Welcome`, Quickshell `FloatingWindow`), not a separate application: same runtime, same
tokens, same services. Shown on first login, when `~/.local/state/astra/welcome-completed` is absent; can be reopened
from the launcher. It applies a **layout preset** (Windows-like, macOS-like, Astra default) by writing shell
configuration plus a small set of KWin and KDE settings through documented configuration mechanisms (`kwriteconfig6`
and the relevant D-Bus reloads).

### 3.9 Kept and themed KDE applications (MVP)

KDE System Settings (reachable from quick settings), Discover (Flatpak-only configuration), Dolphin, Konsole, Spectacle,
and the rest of Kinoite's default set. Astra configures them through `/etc/xdg` defaults and theming; it does not fork
them.

---

## 4. Interfaces and contracts

| Interface | Owner | Consumers | Notes |
|---|---|---|---|
| `org.freedesktop.Notifications` (session bus) | Astra shell | All apps | Quickshell `NotificationServer` |
| `org.kde.StatusNotifierWatcher` | kded6 (KDE) | Shell (tray host), apps | Unchanged |
| `org.kde.plasmashell` + `/org/kde/osdService` | astra-shell-bridge | KDE kded modules (audio shortcuts, …) | Compatibility shim |
| `org.astra.Updates1` (system bus) | astra-update-agent | Shell, later Settings | polkit for actions |
| KWin D-Bus (`/KWin`, `/VirtualDesktopManager`) | KWin | Bridge | Desktop switching and management |
| Wayland: `zwlr_layer_shell_v1`, `org_kde_plasma_window_management`, `org_kde_plasma_virtual_desktop_management` | KWin | Shell | Verified available in spike |
| Quickshell IPC targets (per surface) | Shell | Tests, developer tools | Session-local |
| `/usr/share/astra/image-info` | Image | Shell, update agent, support | Version and channel |
| `/usr/share/astra/defaults/*.json`, `~/.config/astra/*.json` | Image / user | Shell | Versioned schema |
| `~/.local/state/astra/` | Shell | Shell | First-run and UI state |
| `/var/lib/astra/` | Health and update agent | Update agent | e.g. rollback marker |
| `/boot/grub2/custom.cfg` (marked block) | Boot-counting guard | GRUB | Only change outside the image |

Configuration files carry a `"schema": <n>` field; the shell migrates older schemas forward and never deletes user
settings it doesn't understand (PRD §6.1, "preserve user settings").

---

## 5. Repository structure

```
astra/
  PRD.md  README.md  LICENSE
  docs/
    ARCHITECTURE.md        # this document
    adr/                   # one file per decision (§12), numbered
    spike/                 # spike log and report
  image/
    Containerfile          # multi-stage: builder + final
    build.sh               # final-stage single-layer build
    system_files/          # files copied into the image (units, greenboot checks, defaults)
  packaging/
    quickshell/            # quickshell.spec + pinned source reference
    astra-shell/           # astra-shell.spec (noarch QML)
    astra-shell-bridge/    # spec
    astra-update-agent/    # spec
    astra-branding/        # spec (themes, wallpaper, plymouth, login theme)
  shell/                   # QML (§3.3)
  bridge/                  # C++ QML plugin (§3.4), CMake
  services/update-agent/   # Rust crate (§3.5)
  design/                  # tokens.json + generators (§3.7)
  tests/
    image/                 # checks run against a built image (podman run)
    vm/                    # boot tests: greenboot result, shell running, screenshots, broken-update scenario
  tools/dev/               # VM sync, deploy, screenshot helpers (dev loop, PRD §9.3)
  .github/workflows/       # CI (§7)
```

---

## 6. Packaging and versions

### 6.1 Packages (RPMs built by Astra)

| Package | Arch | Contents |
|---|---|---|
| `quickshell` | x86_64, aarch64 | Pinned upstream release (§6.2) |
| `astra-shell` | noarch | QML shell, default config, session unit, session entry |
| `astra-shell-bridge` | x86_64, aarch64 | `Astra.Bridge` QML plugin |
| `astra-update-agent` | x86_64, aarch64 | Agent, units, D-Bus and polkit policy |
| `astra-system` | noarch | Health checks, boot-counting guard, greenboot config, `/etc/xdg` and other defaults |
| `astra-branding` | noarch | Tokens output, colour schemes, GTK CSS, Plymouth and login themes, wallpaper |

RPMs give clean file ownership, `rpm -q` provenance in the image, and a natural boundary for each component's version
(PRD §5.4). They are built in the `builder` stage and are also uploaded as CI artifacts.

### 6.2 Quickshell (spike decision 2)

- **Source:** upstream release tag (currently **v0.3.2**), referenced by tag and checksum in `packaging/quickshell/`.
  Upgrades are deliberate changes, tested like any other.
- **Spec:** based on Fedora's `quickshell.spec` (dependencies confirmed in Fedora 45: Qt 6 incl. private devel,
  Wayland, PipeWire, PAM, polkit-agent, jemalloc, CLI11, libdrm, gbm). The **crash reporter is disabled**, because its
  dependency `cpptrace` is not in Fedora 45; crashes go to the journal and systemd-coredump.
- **Built against the image's exact Qt:** Quickshell uses Qt private APIs, so a binary built against Qt 6.11 can break on
  6.12. (Fedora 45's repositories already carry Qt 6.12.1, while the VM's base had 6.11.2.) Building it in the `builder`
  stage from the same pinned base guarantees a match, and the spec requires the exact Qt version it was built with.
- **Guard:** `packaging/build-rpms.sh` fails the build if installing build dependencies would change any package already
  in the base (i.e. the repos are ahead of the pinned base). The fix is to bump the base digest.
- The community COPR is no longer used once this package exists.

### 6.3 Versions and channels

- **Image version:** `<fedora>.<yyyymmdd>.<n>`, with the git commit in image labels and `/usr/share/astra/image-info`.
- **Channels (registry tags):** `testing` (every merge to `main`), `stable` (promoted from a tested `testing` build).
  `latest` is an alias of `stable`. MVP testers use `testing`.
- **Component versions** follow SemVer inside their RPMs; the image is the unit of release.

---

## 7. Build, CI and release

| Workflow | Trigger | Does |
|---|---|---|
| `build-image` | Manual now; on pull requests and merges once M0 is done | Native amd64 + arm64 builds (builder + final), lint, image checks; publish on `main` |
| `boot-test` | After `build-image` on `main`; nightly | Converts the image to a disk (bootc-image-builder), boots it in QEMU/KVM, checks greenboot status, that the shell is running, a screenshot; nightly also runs the broken-update scenario |
| `promote` | Manual | Retags a tested `testing` image as `stable` |
| `bump-base` | Scheduled | Opens a change updating the pinned `BASE_IMAGE` digest in `image/Containerfile` |

- **Signing:** images are signed with Sigstore cosign (keyless, GitHub OIDC). The image ships a
  `containers-policy` that requires valid signatures for Astra's registry, so `bootc upgrade` refuses unsigned images
  **[verify]** with bootc's signature enforcement. Local development images keep using `ostree-unverified-image`.
- **CI stays manual during M0** (PRD §9.3); pull-request builds are switched on once the multi-stage build is stable.
- **Runner notes:** amd64 and arm64 builds both use native GitHub runners (spike: 5 and 9 min). VM boot tests need KVM:
  x86_64 first; arm64 KVM availability on hosted runners is **[verify]** (V7).

---

## 8. Security and privacy

- **Privilege:** only `astra-update-agent` runs as root; user-facing actions go through polkit. The shell, bridge and
  welcome run as the user.
- **Boot chain:** Fedora kernel, shim and GRUB unchanged (Secure Boot works); no out-of-tree kernel modules in MVP.
- **Supply chain:** pinned base digest; pinned upstream sources with checksums; signed images; SBOM generation
  (`syft`) for each release image (Phase 1 hardening).
- **Network:** only the update agent connects out (registry, Flathub) plus user-initiated actions. Documented in
  `docs/network.md` (MVP deliverable). No telemetry.
- **IPC:** Quickshell IPC is session-local; the bridge's D-Bus services are on the session bus; the update agent's
  actions require polkit authorisation.

---

## 9. Testing strategy

| Level | What | Where |
|---|---|---|
| Unit | QML services and components (Qt Quick Test with mocked providers); bridge (QtTest); update agent (`cargo test`) | builder stage and CI, both architectures |
| Image | Contents and configuration: units enabled, files owned by root, versions, lint, health checks run inside the image | `tests/image/`, every build |
| VM boot | Boots cleanly, greenboot green, Astra shell running, screenshots of key surfaces via IPC + Spectacle | `tests/vm/`, CI on `main` and nightly |
| Recovery | Broken-update scenario (spike step 4) must recover automatically | nightly |
| Manual | MVP core task set (PRD §12.3) on VM and on x86_64 reference hardware | before each `stable` promotion |
| Performance | PRD §7.1 targets | x86_64 reference hardware only |

The development loop (PRD §9.3) stays the main way to see changes: sync QML to the VM, Quickshell reloads live.

---

## 10. Implementation plan (milestones)

Sizes as in the spike report (S ≈ 1–2 days, M ≈ several days, L ≈ 1–2 weeks). Each milestone ends with something the
product owner can see in the VM.

### M0 — Foundations (≈ 1.5–2 weeks)

1. Repository restructure (§5); the spike prototype stays in `shell/spike/` until M1 replaces it.
2. **Quickshell RPM** from v0.3.2 in the `builder` stage; image uses it instead of COPR (S–M).
3. Multi-stage Containerfile; pinned base digest; `image-info` versioning (S).
4. `astra-system` package: health checks, boot-counting guard, greenboot config (moved from `system_files`) (S).
5. CI on pull requests, both architectures; image checks (`tests/image/`) (M).
6. Signing in CI; signature policy **[verify]** (S–M).

*Demo:* VM switched to a CI-built, signed image with our own Quickshell; health checks green.

### M1 — Session and shell skeleton (≈ 2 weeks)

1. Astra session entry + `astra-shell.service` + plasmashell drop-in + Plasma fallback session **[verify]** (M).
2. `Astra.Bridge`: desktop switching; `osdService` shim (S–M).
3. `services/` adapter layer for windows, desktops, notifications, tray (S).
4. Placeholder tokens + `Astra.Style` (S).
5. Panel and dock, multi-monitor, from the spike prototype (M).

*Demo:* log in to "Astra": Astra panel and dock instead of Plasma's; "Plasma" still selectable.

### M2 — Notifications, quick settings, OSD (≈ 2.5 weeks)

1. Provider evaluation per domain (§3.3 table) and decision recorded as an ADR (S).
2. Notification popups, center, history, Do Not Disturb (M).
3. Quick settings: Wi-Fi, Bluetooth, volume and output, brightness, power profile, night light (L).
4. OSD surface wired to the `osdService` shim (S).

*Demo:* core task-set items 1, 2, 7, 8 (PRD §12.3) work without Plasma's shell.

### M3 — Launcher (≈ 1.5 weeks)

Apps, recents, settings search, keyboard navigation; KRunner integration for wider search **[verify]** (M).

*Demo:* core task-set item 3.

### M4 — Updates and recovery UX (H1) (≈ 2 weeks)

1. `astra-update-agent`: staged updates, Flatpak updates, D-Bus API, polkit (M).
2. Shell: "Restart when convenient" notification; post-rollback explanation (S).
3. Boot-splash message during failed attempts; review of attempt count (S) **[verify]**.
4. Astra registry check replacing the ostree-remote check; switch-back cleanup documented and scripted (S).
5. `boot-test` workflow with the broken-update scenario (M).

*Demo:* core task-set items 9 and 10; nightly recovery test green.

### M5 — Welcome, presets, visual identity (H2, H3) (≈ 2–3 weeks; needs the UX spec)

1. Welcome window with layout presets (M).
2. Token values from the UX spec; generators for KDE colours, GTK CSS, Plymouth and login themes (L).
3. Discover Flatpak-only configuration; default apps; Flathub (S).

*Demo:* first-boot experience; consistent look across shell and default apps.

### M6 — MVP hardening (≈ 1.5 weeks)

Reference-hardware testing and performance targets; accessibility pass (keyboard navigation, screen reader basics);
documentation (install, switch back, recovery, known limitations, network); `stable` promotion.

**Total ≈ 13–15 weeks**, in line with the spike estimate plus M0 foundations. Order: M0 → M1 → (M2 ∥ M4 partly)
→ M3 → M5 → M6. The UX/UI Design Specification should be written during M1–M2 so M5 isn't blocked.

---

## 11. Verification tasks

Each **[verify]** above is checked early in the milestone that depends on it; if one fails, the affected design is
revised and recorded as an ADR before work continues.

| # | Assumption | Milestone | Fallback |
|---|---|---|---|
| V1 | Session variable reaches the systemd user manager in time for `ConditionEnvironment=` | M1 | **Verified 2026-12-18**: login entry `env ASTRA_SESSION=1 startplasma-wayland` → variable in user manager; astra-shell started, plasmashell skipped. Also found: the shell must send ksplash stages `desktop`/`ready` (else 31 s splash timeout → now 1.4 s) |
| V2 | Only `osdService` (and known callers) need `org.kde.plasmashell` | M1 | **Verified 2026-12-18** by bus monitoring: kded audio shortcuts → `volumeChanged`/`microphoneVolumeChanged`; powerdevil → `screenBrightnessChanged` (`issi(iiii)`); KWin Meta → `/PlasmaShell activateLauncherMenu`. Implemented in `Astra.Bridge` |
| V3 | Headless "config loads" check for the shell is feasible at boot | M0/M4 | Check files and units only |
| V4 | `plymouth display-message` works from greenboot `red.d` on Astra | M4 | **Result (2026-12-18): no** — the boot screen closes (7.11 s) before the health checks run (7.17 s). Fallback used: `astra-boot-message.service` shows the message on the *recovery* boot, before the boot screen closes, once; verified on the VM screen. |
| V5 | bootc enforces signature policy for registry images | M0 | Verify via `bootc status` in agent; document |
| V6 | KRunner usable as a search backend from the bridge | M3 | Settings search from a static index |
| V7 | KVM available for arm64 VM boot tests in CI | M4 | x86_64-only boot tests; arm64 tested in the dev VM |

---

## 12. Decision record

Initial decisions; each gets a file in `docs/adr/` when the work that depends on it starts.

| ADR | Decision | Status |
|---|---|---|
| 0001 | Deliver Astra as a bootc image derived from Fedora Kinoite, pinned by digest | Accepted (PRD v0.2) |
| 0002 | Shell option C′: Quickshell UI, KDE data and services | Accepted (spike) |
| 0003 | Build Quickshell ourselves, in a builder stage against the image's exact Qt | Accepted (spike; this doc) |
| 0004 | Install GRUB boot counting via `astra-boot-counting.service` into `custom.cfg` | Accepted (spike) |
| 0005 | Astra session = Plasma session with plasmashell replaced; Plasma session kept as fallback | Proposed (V1) |
| 0006 | Adapter layer (`services/`) between shell surfaces and data providers | Proposed |
| 0007 | Languages: QML (shell), C++ (Qt plugins), Rust (system services), Bash (build and boot scripts) | Proposed |
| 0008 | Components as RPMs built in the image pipeline | Proposed |
| 0009 | Images signed with cosign; signature policy shipped in the image | Proposed (V5) |
| 0010 | Update agent stages updates only; never reboots by itself | Proposed |

---

## 13. Out of scope for this document

UX layouts and interaction details (UX/UI Design Specification), per-component behaviour (component specifications),
and the full quality plan (Quality and Compatibility Plan). Phase 2 items (ISO installer, settings app, app center,
backup) are only constrained here to fit the same image, packaging and adapter-layer model.

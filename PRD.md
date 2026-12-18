# Product Requirements Document (PRD)
# Astra — A New Linux Desktop Experience

**Document status:** Draft v0.2 (supersedes v0.1, archived at `docs/archive/PRD-v0.1.md`)
**Product type:** Linux desktop platform delivered as an image-based OS
**Base platform:** Fedora Atomic — Fedora Kinoite (KDE Plasma / KWin)
**Delivery model:** Bootable OCI container image (bootc), derived from Fedora Kinoite
**Supported architectures:** x86_64 (primary user target), aarch64 (development and secondary target)
**Working name:** Astra (codename; see §14 — name conflict)

---

## 0. Changes since v0.1

| # | Change | Reason |
|---|---|---|
| 1 | Delivery switched from "add-on installer on Kinoite" to a **bootc image** that existing Kinoite users rebase onto, and that later ships as an installable ISO. | Package layering on Atomic systems is fragile, hard to uninstall cleanly and hard to keep consistent on failure. An image gives atomic install, rollback, uninstall and version pinning for free. Phase 1 and Phase 4 now share one delivery mechanism. |
| 2 | **Primary MVP audience is the new Linux user** (Persona D). Power users and developers move to later phases. | Product owner decision. Drives MVP scope toward onboarding, safety and zero-terminal use. |
| 3 | Added **§3.3 Differentiation hypotheses** to be validated, replacing an implicit "polished KDE" goal. | v0.1 listed features Plasma already has; differentiation was undefined. |
| 4 | Shell strategy is now an explicit **decision gated by a technical spike** (§5.3, §15). | Quickshell on KWin is unproven for us; it is the largest technical unknown. |
| 5 | Added **architecture neutrality** requirement: x86_64 and aarch64 from the first build. | Development happens on Apple Silicon; product must not be tied to either architecture. |
| 6 | Added **§9 Development model and environment**. | Implementation is done by an AI coding agent (Claude) on a Mac, with the product owner reviewing. |
| 7 | MVP rewritten with ordered priorities and measurable acceptance criteria. Uninstaller replaced by "rebase back to Fedora Kinoite". | v0.1 MVP had no prioritisation or testable criteria. |
| 8 | Added Secure Boot, NVIDIA, localisation and naming to risks/open questions. Resolved several v0.1 open questions. | Gaps in v0.1. |

---

## 1. Executive Summary

Astra is a Linux desktop designed to be a calm, safe and coherent alternative to Windows and macOS for people who have never used Linux.

Astra does not build a new distribution from scratch. Fedora provides the kernel, drivers, system services and package base. Astra builds on Fedora Kinoite and ships as a **bootable container image**: a complete, versioned, tested operating system image containing Fedora plus Astra's desktop shell, services, defaults and visual identity.

- Existing Fedora Kinoite users switch to Astra with **one command** (`bootc switch` / `rpm-ostree rebase`) and can switch back the same way.
- New users will later install Astra from an ISO generated from the same image.
- Every update is atomic and can be rolled back from the boot menu.

### Product vision

Create a Linux desktop that people actively choose over Windows and macOS because it offers a better everyday computing experience.

### Core principles

1. Simplicity without sacrificing functionality.
2. Consistency across the entire desktop.
3. Reliability and predictable system behaviour — the system should never be "broken".
4. Excellent performance and resource efficiency.
5. Privacy and user control by default.
6. Customisation without unnecessary complexity.
7. Reuse mature components; build only where it creates measurable user benefit.
8. Modular, architecture-neutral, maintainable.

---

## 2. Problem Statement

Linux is an excellent technical foundation but lacks the cohesive experience of commercial desktop operating systems. For a newcomer specifically:

- **Fear of breaking things.** Updates, drivers and settings feel risky; recovery requires expertise.
- **Inconsistency.** Components developed independently look and behave differently; settings are spread across many tools.
- **Poor discoverability.** It is unclear how to do common tasks, and where the equivalent of a familiar Windows/macOS feature lives.
- **Terminal dependence.** Help found online often assumes terminal use.
- **Software confusion.** Multiple package formats and sources; unclear which to use.
- **Hardware uncertainty.** Users cannot tell in advance whether their hardware will work.

Astra addresses these problems by integrating existing Linux technologies into one coherent, safe experience. It should not reinvent functionality that already works well.

---

## 3. Target Audience

### 3.1 MVP audience — the new Linux user (Persona D)

People switching from Windows or macOS who do not want to learn Linux internals.

Needs: a familiar, approachable desktop; installation without surprises; automatic and safe updates; working hardware; finding and installing apps without a terminal; understandable help when something goes wrong.

### 3.2 Later audiences

| Phase | Audience | Persona |
|---|---|---|
| 2 | Productivity users (home, students, remote workers) | B — needs multitasking, peripherals, straightforward settings |
| 3 | Developers and power users | A, C — terminal, containers, keyboard workflows, tiling, automation |
| Future | Creative professionals and gamers | — |

Design decisions for the MVP must not block later audiences (for example, keyboard navigation is still required for accessibility), but they are not optimised for them.

### 3.3 Differentiation hypotheses

A themed KDE installation is not enough. Astra must offer something the user can feel. The following hypotheses are candidates; each must be validated (prototype + user test) before it is committed to. At least two must hold for the MVP to be worth shipping.

| ID | Hypothesis | Why it matters to a new user | Possible MVP form |
|---|---|---|---|
| **H1 — Unbreakable** | Updates happen silently, are verified on boot, and roll back automatically if the desktop fails to start. The user never sees a broken system. | Fear of breaking things is the #1 newcomer barrier. | Image updates + boot health checks with automatic rollback (greenboot-style) + a plain-language "What changed" view. |
| **H2 — Familiar from minute one** | First boot asks "Where are you coming from?" and adapts layout, shortcuts and terminology (Windows-like or macOS-like) while staying one coherent Astra design. | Removes the learning curve without imitating another OS. | Welcome app with 2–3 layout presets, shortcut presets, app-equivalent suggestions ("You used Photoshop → try Krita / GIMP"). |
| **H3 — One coherent desktop** | Every surface the user touches in daily use (panel, launcher, notifications, quick settings, dialogs) looks and behaves as one designed system, with no configuration sprawl visible by default. | Inconsistency is what makes Linux feel unfinished. | Custom shell + design system + curated defaults; advanced options hidden behind a clear "Advanced" boundary. |
| **H4 — Help that fixes things** | A "Something's wrong" entry point diagnoses common problems (no sound, Wi-Fi, display, printer) and offers one-click fixes or plain-language guidance — never "open a terminal". | Online help assumes terminal use. | Troubleshooter with a small set of diagnostics; Phase 2 expands coverage. |

The MVP targets H1, H2 and H3. H4 is a Phase 2 candidate unless validation shows it is the strongest differentiator.

### 3.4 Personas (reference)

- **Persona A — The Developer:** reliable dev environment, powerful terminal, containers, IDE integration, SSH, predictable updates.
- **Persona B — The Productivity User:** intuitive desktop, reliable apps, multitasking, straightforward settings, seamless peripherals.
- **Persona C — The Power User:** advanced customisation, keyboard workflows, automation, window management, full control.
- **Persona D — The New Linux User:** familiar environment, straightforward installation, automatic updates, hardware compatibility, accessible troubleshooting. **(MVP focus)**

---

## 4. Product Scope and Phases

### Phase 0 — Foundations (current)

- Revised PRD (this document).
- Technical spike: shell feasibility on KWin, image build pipeline, multi-architecture build (§15).
- Technical architecture document.
- Design system foundations (tokens, typography, colour, iconography direction).

### Phase 1 — MVP: a safe, coherent desktop image

See §12. In short: the Astra image, the Astra shell (scope set by the spike), first-boot welcome, safe automatic updates, curated defaults and visual identity, distributed to existing Kinoite users by rebase.

### Phase 2 — Integrated desktop

- Installable ISO and graphical installer (from the same image).
- Unified settings experience (reusing KDE configuration modules where possible).
- Application center (custom front end or a deeply themed existing one).
- Update manager UI with history and release channels.
- Backup and recovery interface.
- Hardware and peripheral management; troubleshooter (H4).
- Search and indexing.

### Phase 3 — Productivity and power users

- Developer experience (Toolbx/Podman, containers, SSH, VMs).
- Keyboard-driven workflows, tiling, automation.
- Device synchronisation.
- Optional local AI integration.
- Extended customisation.

### Phase 4 — Platform maturity

- Release channels (stable / beta).
- Hardware compatibility certification.
- Recovery environment.
- Automated compatibility testing at scale on real hardware.
- Official update infrastructure and mirrors.

---

## 5. Product Architecture Principles

Astra is a modular platform, not a monolithic application.

### 5.1 Layers

1. **Operating system:** Fedora Atomic (Kinoite base image), kernel, drivers, system services.
2. **Desktop platform:** Wayland, KWin, PipeWire, systemd, D-Bus, XDG desktop portals.
3. **Desktop shell:** panel/dock, launcher, workspaces, notifications, quick settings, OSDs.
4. **System integration:** settings, hardware, applications, updates, backup.
5. **Applications:** native and third-party applications (Flatpak).
6. **Optional services:** AI, synchronisation, automation, extensions.

### 5.2 Technical direction

| Area | Direction | Status |
|---|---|---|
| Base OS | Fedora Kinoite, current stable release | Decided |
| Delivery | bootc OCI image built from the official Kinoite base image, published to a container registry | Decided |
| Compositor | KWin (Wayland) | Decided for MVP |
| Shell framework | **Option C′**: Quickshell draws the shell; KDE QML models and services supply data and system integration. Quickshell built and pinned by Astra (own RPM) | Decided 2026-12-18 after spike (`docs/spike/REPORT.md`) |
| System services | Rust | Preferred |
| Native apps | Qt 6 / QML (Kirigami where it fits) | Preferred |
| GUI app distribution | Flatpak, Flathub enabled by default | Decided |
| Dev environments | Podman, Toolbx | Phase 3 |
| Architectures | x86_64 and aarch64 built and tested from the start | Decided |

Detailed decisions are recorded as ADRs (architecture decision records) in the Technical Architecture document.

### 5.3 Shell strategy (decided: C′, see `docs/spike/REPORT.md`)

| Option | Description | Pros | Cons |
|---|---|---|---|
| **A — Full custom shell** | Quickshell replaces `plasmashell` entirely on KWin. Astra implements panel, dock, launcher, notifications server, tray host, OSDs, quick settings, polkit agent. | Maximum control and differentiation (H3). | Most work. Depends on Quickshell support for KDE-specific Wayland protocols (window list, virtual desktops) that may be restricted by KWin or not yet supported. |
| **B — Customised Plasma** | Keep `plasmashell`; Astra ships a Look-and-Feel package, custom containments, plasmoids, theme and KWin scripts/effects. | Least work; inherits Plasma's mature services. | Hardest to make feel distinct; bound to Plasma's layout and configuration model. |
| **C — Hybrid** | Quickshell for the visible surfaces (panel, dock, launcher, quick settings, notifications UI); Plasma/KDE services kept for the rest (polkit agent, lock screen, KRunner backend, OSDs, KDE Connect, etc.). | Balances distinctiveness and effort. | Two shell systems to integrate; must avoid duplicate tray/notification owners. |

**Decision criteria:** the spike must show, for the chosen option, a working dock with live window list and activation, virtual desktop switching, notifications, system tray, and stable behaviour across a KWin restart — on both architectures.

### 5.4 Compatibility requirements

- Do not modify Fedora's underlying OS beyond what is expressed in the image build (Containerfile). No runtime package layering by Astra.
- Use the Fedora kernel and Fedora-signed boot chain (keeps Secure Boot working).
- Each Astra component is an independently versioned package (RPM built by Astra) included in the image; components remain replaceable.
- Per-user defaults are applied through standard mechanisms (`/etc/skel`, `/usr/share` system defaults, XDG config directories), never by overwriting existing user files without consent.

### 5.5 Architecture neutrality

- All Astra code and packages are built from source for **x86_64 and aarch64** in CI.
- No architecture-specific binaries are committed to the repository.
- Every release image is a multi-architecture manifest.
- A change is not mergeable unless both architecture builds pass.
- Performance targets (§7.1) are validated on x86_64 reference hardware; aarch64 is validated functionally.

---

# 6. Functional Requirements

Priority tags: **[MVP]** Phase 1, **[P2]** Phase 2, **[P3]** Phase 3.

## 6.1 Installation and Distribution [MVP]

**Objective:** let a user move an existing Fedora Kinoite system to Astra safely, and back again.

- [MVP] Publish the Astra image to a public container registry, signed.
- [MVP] Single documented command to switch an existing Kinoite system to Astra.
- [MVP] Pre-switch compatibility check (a small script or documented checklist): Fedora version, architecture, Kinoite variant, free space.
- [MVP] Switching preserves the user's home directory and files.
- [MVP] Switching back to stock Fedora Kinoite is one documented command and leaves user files intact.
- [MVP] Astra per-user defaults apply to new users; existing users get them on first Astra login only with explicit consent ("Apply Astra layout?"), with the previous configuration backed up.
- [MVP] The previous deployment remains selectable in the boot menu after switching.
- [P2] Installable ISO generated from the same image (bootc-image-builder or equivalent).
- [P2] Graphical installer and first-boot account creation.

If a switch fails, the system must still boot the previous deployment.

## 6.2 Desktop Shell [MVP]

**Objective:** a coherent, modern desktop that feels like one designed product (H3).

- [MVP] Panel/taskbar or dock with running and pinned apps.
- [MVP] Application launcher.
- [MVP] System tray (StatusNotifierItem).
- [MVP] Notifications (freedesktop notification server) with a notification center and history.
- [MVP] Quick settings: Wi-Fi, Bluetooth, volume, brightness, power profile, night light, Do Not Disturb.
- [MVP] Workspace (virtual desktop) integration.
- [MVP] Multi-monitor support, including HiDPI and mixed scaling.
- [MVP] Layout presets for H2 (at least "Windows-like" and "macOS-like").
- [MVP] Keyboard navigation of all shell surfaces (accessibility).
- [P2] Desktop widgets.
- [P3] Advanced keyboard-driven workflows; tiling layouts.

The shell must remain responsive under heavy multitasking, and a shell crash must restart automatically without logging the user out.

## 6.3 Application Launcher and Search

- [MVP] Search installed applications.
- [MVP] Recent applications.
- [MVP] Full keyboard navigation; configurable shortcut.
- [MVP] Search system settings by name.
- [P2] Search files and folders.
- [P2] Search applications available to install.
- [P2] Application actions and contextual actions.
- [P2] Extensible search provider/plugin architecture.
- [Future] Semantic and natural-language search; AI-assisted actions.

Search must prioritise speed and relevance.

## 6.4 Dock and Window Management

- [MVP] Display running applications; pin favourites; indicate status (running, attention, progress where available).
- [MVP] Activate, minimise and close windows from the dock.
- [MVP] Configurable placement (bottom / left) via layout presets.
- [MVP] Window snapping (KWin built-in, with Astra defaults).
- [P2] Window previews.
- [P3] Tiling and configurable layouts.

Window management must not interfere with standard application behaviour.

## 6.5 Notifications and Quick Settings [MVP]

- Unified notification center with history and per-app grouping.
- Do Not Disturb.
- Per-application notification preferences [P2].
- Quick settings as listed in §6.2.
- Clear visual distinction between informational notifications and those requiring action.

## 6.6 First-Boot Welcome [MVP] (H2)

**Objective:** make the first 10 minutes feel guided and familiar.

- Welcome on first login (after switch or install).
- "Where are you coming from?" → applies a layout preset (Windows-like, macOS-like, Astra default).
- Light/dark choice and accent colour.
- Confirms Flathub is enabled; offers a short curated list of popular apps to install.
- Short "where things are" tour (skippable).
- Can be re-opened later from the launcher.
- [P2] App-equivalents suggestions ("You used X → try Y").

## 6.7 Updates [MVP] (H1)

**Objective:** updates the user does not have to think about and that cannot leave the system broken.

- [MVP] Automatic background download and staging of image updates; applied on next reboot.
- [MVP] Automatic Flatpak application updates.
- [MVP] Boot health check: if the Astra session fails to start after an update, the system automatically boots the previous deployment and tells the user in plain language.
- [MVP] Notification when an update is staged ("Restart when convenient"); never forced reboots.
- [MVP] Manual rollback available from the boot menu and documented.
- [P2] "What changed" view in plain language.
- [P2] Update history, scheduling and release channels.

The OS and Astra components update together as one image, so incompatible combinations cannot be installed.

## 6.8 Unified Settings [P2]

Categories: appearance, displays, audio, network, Bluetooth, input devices, printers and scanners, power, users, applications, notifications, privacy and security, storage, updates, backup and recovery, accessibility, developer options.

Requirements: consistent navigation, global search, clear descriptions, immediate feedback, safe privileged operations (polkit), validation, restore defaults, contextual help, advanced options without overwhelming ordinary users.

**Approach:** reuse KDE configuration modules (KCMs) where they meet the design system; build Astra pages only where KDE's are inadequate for new users. In the MVP, KDE System Settings is used, themed, and reachable from quick settings.

## 6.9 Software Sources and Application Center

**Principle: any free software available on Linux must be installable on Astra.** The image-based design changes *how*
software is installed, never *whether* it can be. Users should not need to know which mechanism is used; the
Application Center (P2) hides it.

| Kind of software | Route | Updated by | MVP |
|---|---|---|---|
| Desktop apps (browsers, Steam, Lutris, OBS, office, media, …) | **Flatpak from Flathub** (enabled and preferred by default) | Update agent (system Flatpaks) | ✅ |
| Software only packaged as Fedora RPMs (system tools, drivers, CLI tools) | **Layered RPM** (`rpm-ostree install`), survives updates | Update agent (switches to `rpm-ostree upgrade` on layered systems) | ✅ supported, terminal only |
| Developer tools and environments | **Toolbx** containers with full `dnf` | The user (inside the container) | ✅ (Toolbx preinstalled) |
| Common command-line tools many users expect | **Included in the image** (curated set) | With the OS | P2 (curated defaults) |

Requirements:
- [MVP] Flathub enabled system-wide by default and preferred over Fedora's Flatpak collection (stock Kinoite enables
  neither Flathub nor any third-party source).
- [MVP] Layered RPMs never stop updates (update agent fallback).
- [MVP] Discover installs apps from Flathub; it does not manage OS updates (one OS updater, ADR-0010).
- [P2] **Application Center:** one search over Flathub and Fedora packages; picks the route automatically (Flatpak
  first, layered RPM when no Flatpak exists, with a clear note that a restart is needed); shows descriptions,
  screenshots and permissions; manages installed software and updates; curated collections for new users.
- [P2] Curated command-line tool set in the image (e.g. full vim, htop, git).
- [P3] Developer environments managed from Astra's settings (create a toolbox with one click).
- [Future] Gaming: controller device rules and GPU drivers (NVIDIA is outside the MVP, §10).

Architecture note: Steam and Lutris are x86_64-only on Flathub (Valve does not ship Steam for ARM); the aarch64 dev
VM cannot run them.

## 6.10 Backup and Recovery [P2]

- Backup configuration, schedules, external destinations, file restoration, status, warnings about missing backups.
- Clear distinction between OS rollback (deployments) and personal file restoration.

## 6.11 Hardware and Peripheral Management [P2]

- Graphics, displays, audio, Bluetooth, Wi-Fi, printers, scanners, webcams, storage, USB, batteries, docks.
- Device detection and status, driver/firmware information (fwupd), unsupported hardware identification, troubleshooting (H4).

Hardware compatibility must be measured and documented, not assumed.

## 6.12 Developer Experience [P3]

Terminal, Podman, Toolbx, environment management, Git, SSH, remote development, VMs, container UI, developer-focused monitoring. Must not compromise OS stability.

## 6.13 AI Integration [P3, optional]

Optional, local-first, configurable providers, privacy controls, explicit permission for system actions, can be fully disabled. AI must never execute privileged operations without explicit authorisation.

## 6.14 Personalisation

- [MVP] Light/dark, accent colour, wallpaper, layout presets.
- [P2] Fonts, icon themes, panel/dock configuration, animations, shortcut editing.
- [P3] Workflow presets (developer, minimalist, keyboard-driven).

Users must never need to edit configuration files.

---

# 7. Non-Functional Requirements

## 7.1 Performance

Compared with a clean Fedora Kinoite install on the same hardware, Astra must not add unnecessary overhead.

| Metric | Target | Measured on |
|---|---|---|
| Shell ready after login (dependencies available) | < 2 s | x86_64 reference hardware |
| Launcher open → first results | < 150 ms | x86_64 reference |
| Quick settings open | < 200 ms | x86_64 reference |
| Idle CPU of Astra processes (60 s window, desktop idle) | < 1% average | x86_64 reference |
| Astra-added resident memory vs stock Kinoite session | < 150 MB | x86_64 reference |
| Background network activity by Astra components | None except update checks and user-initiated actions | Any |
| Frame pacing | No dropped frames in shell animations at native refresh rate | x86_64 reference |

Virtual machines are used for functional testing only; performance figures from VMs are not release criteria.

## 7.2 Reliability

- A shell crash restarts the shell automatically and never ends the session.
- A failed update never results in an unbootable system (§6.7).
- User data is never modified unexpectedly.
- Switching to and from Astra is repeatable.

## 7.3 Security and Privacy

- No telemetry without explicit opt-in consent. No advertising. No mandatory online account or cloud service.
- Privileged operations use polkit.
- Images are signed; clients verify signatures (sigstore/cosign or equivalent).
- Secure Boot works out of the box (Fedora-signed kernel and shim). Exception, decided 2026-12-18: the separate **Astra NVIDIA** image adds NVIDIA's kernel modules, signed with Astra's module key; NVIDIA users approve that key once at first boot (ADR 0013).
- All network communication by Astra components is documented.
- Sensitive data is not logged.

## 7.4 Accessibility

Keyboard navigation throughout, screen reader compatibility (Orca, AT-SPI), high-contrast theme, font and display scaling, reduced motion, accessible notifications and dialogs, clear focus indicators.

## 7.5 Localisation

- [MVP] All Astra strings are translatable (Qt translation system); English shipped.
- [P2] Additional languages; right-to-left layout support verified.

## 7.6 Maintainability

Modular architecture, independently versioned components, automated testing, documented interfaces, reproducible builds, dependency tracking, backward compatibility policy, clear ownership of integrations.

---

# 8. Visual Identity and User Experience

Astra has its own design language and does not imitate another OS. Layout presets (H2) adapt *arrangement and behaviour*, not visual identity.

Direction: macOS-level visual consistency, Windows-level productivity and discoverability, Linux-level flexibility, a distinct identity.

Design principles: clean interfaces; strong typographic hierarchy; consistent spacing; restrained colour; subtle animation; consistent iconography; clear feedback; excellent light and dark themes; consistent navigation; minimal visual complexity.

A shared design system defines tokens (typography, spacing, colour, radius, elevation, motion), icons, controls, dialogs and interaction patterns. The same tokens must drive the Astra shell (QML), the Qt application style and colour scheme, and GTK/libadwaita theming as far as practical so third-party apps fit in.

The UX and UI Design Specification defines layouts and flows.

---

# 9. Development Model and Environment

## 9.1 Roles

- **Product owner:** the user. Owns priorities, decisions marked "product decision", and acceptance.
- **Implementer:** Claude (AI coding agent), working in this repository. Writes code, build pipelines, tests and documentation; proposes decisions as ADRs for product-owner approval.

Implications: work is broken into small, reviewable increments; every increment has a reproducible verification step the product owner can run; decisions are written down rather than held in conversation.

## 9.2 Development environment

The development host is an Apple Silicon Mac (arm64). The product must not depend on that.

| Purpose | Environment |
|---|---|
| Day-to-day development and interactive testing | **UTM virtual machine, aarch64, Fedora Kinoite/Astra image**, QEMU backend with virtio-gpu (GL acceleration enabled) so a KWin Wayland session runs at native speed. Accessed over SSH from the Mac; the graphical session is viewed in the UTM window. |
| Building images locally | Podman inside the VM (native aarch64 builds). |
| x86_64 builds | CI (x86_64 runners). Locally only if needed, via emulation (slow). |
| x86_64 functional testing | CI boot test of the x86_64 image in a VM; occasional emulated x86_64 UTM VM for manual checks; real x86_64 reference hardware before each release. |
| Repository and CI | Git repository; CI builds both architectures on native runners (e.g. GitHub Actions `ubuntu-24.04` and `ubuntu-24.04-arm`), signs and publishes images. |

Rules:
- Code is written so it builds on any architecture; arch-specific logic is not allowed outside the image build and must be justified in an ADR.
- The VM is disposable: everything needed to recreate it is scripted or documented.
- Nothing in the product depends on UTM, macOS, or virtualisation-specific behaviour.

## 9.3 Development loop

Most work happens live in the development VM, so results are visible immediately. Image builds lock in what works; CI publishes.

1. **Experiment live (most changes).**
   - Shell QML is synced from the Mac to the VM (`rsync` over SSH); Quickshell reloads it on change, with no rebuild or reboot.
   - Configuration and defaults are written directly to `~/.config` or `/etc` in the VM and the affected component restarted.
   - Package and `/usr` experiments use a temporary writable overlay (`bootc usr-overlay`), discarded on reboot.
   - Results are checked in the VM's session (UTM window, plus screenshots taken over SSH).
2. **Lock in (periodically).** Working changes are written into `image/Containerfile` and the files it installs; the image is built in the VM with `podman build` and the VM is switched to the local image to confirm the clean build matches what was tested by hand.
3. **Publish (milestones).** Commits are pushed; CI is started manually to build natively for x86_64 and aarch64, test, sign and publish. During Phase 0 CI runs only on demand.

---

# 10. Compatibility and Supported Platforms

## MVP support

- Fedora Kinoite, current stable release, as the base.
- x86_64 (primary) and aarch64 (secondary, VM-validated).
- Wayland session only.
- KWin compositor.
- GPUs: Intel and AMD (Mesa drivers), virtio-gpu in VMs.

## Explicitly not supported in MVP

- NVIDIA: every image supports NVIDIA cards with the open `nouveau` + NVK drivers. A separate **Astra NVIDIA** image (NVIDIA's open kernel modules + driver libraries, RTX 20 series / Turing and newer) is picked automatically by the installer and switch script when an NVIDIA card is present; the desktop offers to switch if a card is added later. Scheduled after the installable ISO (ADR 0013).
- Hybrid graphics laptops.
- X11 sessions.
- Non-Fedora distributions.

## Future

Additional Fedora Atomic bases, touch devices, NVIDIA, hybrid graphics, ARM laptops with good upstream support.

---

# 11. Success Metrics

| Area | Criterion |
|---|---|
| Install | Switching a clean Kinoite VM to Astra succeeds with one command on both architectures; automated test passes on every release. |
| Uninstall | Switching back to stock Kinoite succeeds and the home directory is byte-identical in tracked test files. |
| Reliability (H1) | An injected broken update automatically rolls back to the previous deployment in an automated test. Zero unbootable systems attributable to Astra. |
| Performance | All §7.1 targets met on reference hardware. |
| No terminal | A first-time user completes the core task set (§12.3) without a terminal. |
| Familiarity (H2) | In informal user tests, at least 4 of 5 Windows or macOS users find the launcher, app installation, Wi-Fi and volume within 30 s each without help. |
| Coherence (H3) | Design review checklist: every MVP surface uses design system tokens; no unthemed default dialog appears during the core task set. |
| Privacy | Network capture of an idle Astra session shows only documented connections. |
| Architecture | Every release builds, boots and passes functional tests on x86_64 and aarch64. |

---

# 12. MVP Definition

The MVP is a complete, recognisable desktop delivered as an image — not a collection of disconnected prototypes.

## 12.1 Required for MVP (in priority order)

1. **Astra image pipeline:** Containerfile on Kinoite, multi-arch CI build, signing, registry publication.
2. **Switch / switch-back** procedure and compatibility check, documented and tested.
3. **Safe updates (H1):** automatic staging, boot health check, automatic rollback, user notification.
4. **Astra shell** (scope per spike decision): panel/dock, launcher, tray, notifications, quick settings, workspaces, multi-monitor.
5. **Visual identity:** design tokens, Plasma/Qt colour scheme and style, GTK theming, icons, cursor, wallpaper, boot splash (Plymouth), login screen theme (Fedora 45 KDE uses Plasma Login Manager, not SDDM).
6. **First-boot welcome (H2)** with layout presets.
7. **Curated defaults:** Flathub enabled and preferred, Discover themed and Flatpak-only, sensible KWin defaults (snapping, animations), default app set. Any free software installable via Flathub, layered RPMs or Toolbx (§6.9).
8. **Documentation:** install, switch back, recovery, known limitations, supported hardware.

## 12.2 Excluded from MVP

Installable ISO and graphical installer (Phase 2), custom settings application, custom application center, custom kernel, custom compositor, custom office suite or browser, cloud account ecosystem, AI functionality, Windows compatibility layer, NVIDIA support, mobile OS.

## 12.3 MVP core task set (used for acceptance)

Without a terminal, a new user can:
1. Connect to Wi-Fi.
2. Change volume and output device.
3. Find and launch an installed application.
4. Install an application (e.g. a web browser alternative, a music player).
5. Change wallpaper and light/dark mode.
6. Connect an external monitor and arrange it.
7. Pair a Bluetooth device.
8. See and dismiss notifications; enable Do Not Disturb.
9. Install pending updates by restarting.
10. Recover from a failed update (automatic) and understand what happened.

---

# 13. Risks and Constraints

## Technical

| Risk | Mitigation |
|---|---|
| **Quickshell on KWin**: KDE-specific Wayland protocols (window management, virtual desktops) may be restricted or unsupported. | Spike first; options B/C as fallbacks; contribute upstream if gaps are small. |
| **KDE/KWin changes** break shell integrations. | Pin to tested versions via the image; CI tests against Fedora's next release before upgrading. |
| **Kinoite aarch64 availability**: base images, ISOs or packages (e.g. Quickshell) may lag on aarch64. | Verify in spike step 0; build missing packages ourselves; aarch64 remains secondary. |
| **Fedora upgrade cadence** (two releases per year). | Rebase the image to each new Fedora release in a beta channel first. |
| **Secure Boot** breaks if custom kernel modules are added. | No custom kernel modules in MVP; document MOK enrolment before any are added. |
| **NVIDIA hardware** is common among switchers. | Out of MVP scope; state clearly; plan a Phase 2 NVIDIA image variant. |
| **VM-based development** hides real-hardware problems (GPU, power, sleep, firmware). | Acquire x86_64 reference hardware before the MVP release; real-hardware test checklist. |
| **Hardware fragmentation.** | Narrow, documented compatibility matrix. |

## Product

| Risk | Mitigation |
|---|---|
| Scope expansion. | MVP ordered list; reuse KDE apps; Phase gating. |
| Insufficient differentiation. | Validate H1–H4 early with prototypes and user tests. |
| Single implementer bandwidth. | Small increments, automation, heavy reuse of upstream components. |
| Existing-user audience mismatch: MVP targets newcomers but initially reaches users who already run Kinoite. | Treat early users as testers; the ISO (Phase 2) is the real newcomer channel. Prioritise the ISO immediately after the MVP. |
| Name conflict (see §14). | Decide on a final name before any public release. |

---

# 14. Decisions and Open Questions

## Resolved

| v0.1 question | Resolution |
|---|---|
| Own RPM repository? | Astra components are built as RPMs in CI and included in the image; a public RPM repository is not required. |
| Signing and distribution? | Signed OCI images in a container registry. |
| How is update compatibility enforced? | OS and Astra ship as one image; combinations are tested together. |
| bootc for the OS image? | Yes, from Phase 1. |
| Other distributions? | Not planned. |
| Primary MVP audience? | New Linux users. |
| Architectures? | x86_64 and aarch64. |
| Who implements? | Claude, with the user as product owner. |

## Open

1. ~~Shell strategy~~ — **decided: C′** (Quickshell UI + KDE data/services), 2026-12-18.
2. ~~Quickshell as framework~~ — **yes**, built and pinned by Astra as its own RPM.
3. **Differentiation:** which of H1–H4 hold up in validation.
4. **Final name and branding.** "Astra Linux" is an existing, established distribution, so the name conflicts. Candidates to check for trademark/domain conflicts before deciding (none checked yet): *Halcyon*, *Kestrel*, *Meridian*, *Solace*, *Lumen*. Keep "Astra" as the internal codename until decided.
5. **Visual identity direction** (UX spec).
6. **Which KDE applications to keep, theme or replace** in the MVP default set.
7. **Container registry and hosting** (e.g. GitHub Container Registry) and the repository's visibility (public/private).
8. **Reference hardware** for x86_64 performance validation.
9. **Licensing** of Astra's own code (e.g. GPL-3.0 or MPL-2.0, given KDE/Qt dependencies).
10. **Cloud synchronisation** (Phase 3+).

---

# 15. Next Steps

## Step 1 — Technical spike (time-boxed)

Goal: answer the open technical questions with working code, on aarch64 in UTM, with x86_64 CI proving neutrality.

| Step | Question | Done when |
|---|---|---|
| 0. Environment | Can we run Fedora Kinoite aarch64 in UTM with accelerated Wayland, accessible over SSH? Are Kinoite base images available as multi-arch OCI images? | VM boots to a Plasma Wayland session; SSH works; VM setup documented as a script or checklist. |
| 1. Image pipeline | Can we build a minimal derived image (one added package, one default changed), switch the VM to it, and roll back? | `bootc switch` to the local image works; rollback works; CI builds the same Containerfile for x86_64 and aarch64. |
| 2. Quickshell on KWin | Can Quickshell provide: a panel via layer-shell, a dock with a live window list and window activation, virtual desktop switching, a notification server, a system tray? | Each capability demonstrated or a specific blocking gap identified (protocol, permission, missing integration). |
| 3. Coexistence | Can a Quickshell shell run with `plasmashell` disabled (option A), or alongside selected Plasma services (option C), without duplicate tray or notification owners? | Working session for at least one of A or C, or a documented reason why neither is viable. |
| 4. Health-check rollback (H1) | Can a broken Astra session trigger an automatic rollback? | Demonstrated in the VM with an intentionally broken image. |

**Output:** a spike report with a recommendation for shell option A, B or C, the list of gaps, and effort estimates. The product owner decides.

## Step 2 — Technical Architecture and Implementation Plan

Based on the spike decision: system architecture, component boundaries, repository structure, ADRs, interfaces (D-Bus, Wayland protocols), packaging and image build, update and release infrastructure, security architecture, testing strategy (including multi-arch CI and VM boot tests), milestones.

## Step 3 onward

UX and UI Design Specification, component specifications (shell, launcher, notifications, quick settings, welcome app, update/health service), and the Quality and Compatibility Plan.

---

# 16. Definition of Product Success

Astra is successful when someone who has never used Linux can use it as their primary desktop without needing to understand or manage the underlying system, and without ever being left with a broken computer.

The experience should be cohesive, reliable, responsive, visually consistent and capable enough for everyday computing.

**Astra is not another Linux distribution with a different theme. It is a better desktop computing experience, built on Linux.**

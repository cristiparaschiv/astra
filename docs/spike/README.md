# Phase 0 technical spike

Plan from PRD §15. Each step records the question, what was done, the result and evidence.

| Step | Question | Status |
|---|---|---|
| 0 | Fedora Kinoite aarch64 in UTM with accelerated Wayland + SSH | In progress — VM checklist in [`00-vm-setup.md`](00-vm-setup.md) |
| 1 | Derived image: build locally + multi-arch CI, switch, roll back | In progress — `image/`, `.github/workflows/build-image.yml` |
| 2 | Quickshell on KWin: panel, dock + window list, virtual desktops, notifications, tray | Not started |
| 3 | Coexistence: Quickshell without `plasmashell` (A) or alongside Plasma services (C) | Not started |
| 4 | Automatic rollback when the session fails to start (H1) | Not started |

## Log

### 2026-12-18 — step 0 facts

- Current Fedora release: **45**.
- `quay.io/fedora-ostree-desktops/kinoite:45` (and `:44`) is a multi-arch image: `linux/amd64`, `linux/arm64`. There is no `:latest` tag, so versions are always pinned.
- An official aarch64 installer exists: `Fedora-Kinoite-Installer-45-1.4.aarch64.iso`
  at `https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Kinoite/aarch64/iso/`.
- Development host: Apple M5 Pro, 64 GB RAM, UTM installed.

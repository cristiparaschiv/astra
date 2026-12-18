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

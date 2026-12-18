# Astra (codename)

A calm, safe and coherent Linux desktop for people coming from Windows and macOS,
built on Fedora Kinoite and delivered as a bootable container image (bootc).

> Status: **Phase 0 — technical spike.** Not ready for use.

- Product requirements: [`PRD.md`](PRD.md)
- Architecture and implementation plan: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)
- Spike plan and log: [`docs/spike/`](docs/spike/) — report: [`docs/spike/REPORT.md`](docs/spike/REPORT.md)
- Install, switch back, recovery: [`docs/install.md`](docs/install.md)
- Network connections and privacy: [`docs/network.md`](docs/network.md)
- Developing Astra (dev loop, tools, lessons): [`docs/development.md`](docs/development.md)

## Try the current image (testers only)

On an existing **Fedora Kinoite 45** system (x86_64 or aarch64):

```sh
sudo bootc switch ghcr.io/cristiparaschiv/astra:latest
systemctl reboot
```

To go back to the system you had before (stock Fedora Kinoite installed from the ISO):

```sh
sudo rpm-ostree rollback     # `bootc rollback` refuses: the ISO install isn't container-image based
systemctl reboot
```

Or switch to the stock Kinoite container image (downloads ~3 GB):

```sh
sudo bootc switch quay.io/fedora-ostree-desktops/kinoite:45
systemctl reboot
```

The previous system also remains selectable in the boot menu (press Esc while booting).

## Building locally

Day-to-day work happens live in the development VM (see PRD §9.3). Build the image to lock in
changes; CI (`build-image.yml`, manual trigger only) is for publishing.

```sh
# Native architecture (arm64 on Apple Silicon), with bootc lint
podman build -f image/Containerfile -t astra:local .

# Other architecture under emulation (lint can't run under emulation)
podman build --platform linux/amd64 --build-arg BOOTC_LINT=0 \
  -f image/Containerfile -t astra:local-amd64 .
```

Run from the repository root (the build context includes `packaging/`). The builder stage compiles Astra's
RPMs (including Quickshell) against the pinned base image. Docker works too where it supports `RUN --mount`.

## Repository layout

| Path | Contents |
|---|---|
| `image/` | Containerfile (base pinned by digest), build script and files baked into the OS image |
| `packaging/` | RPM specs and pinned sources for Astra-built packages (e.g. Quickshell) |
| `.github/workflows/` | CI: multi-arch (x86_64 + aarch64) image build and publish (manual trigger) |
| `docs/` | Specifications, spike reports, archive |

## License

GPL-3.0-or-later. See [`LICENSE`](LICENSE).

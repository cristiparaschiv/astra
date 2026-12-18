# Astra (codename)

A calm, safe and coherent Linux desktop for people coming from Windows and macOS,
built on Fedora Kinoite and delivered as a bootable container image (bootc).

> Status: **Phase 0 — technical spike.** Not ready for use.

- Product requirements: [`PRD.md`](PRD.md)
- Architecture and implementation plan: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)
- Spike plan and log: [`docs/spike/`](docs/spike/) — report: [`docs/spike/REPORT.md`](docs/spike/REPORT.md)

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
docker build -f image/Containerfile -t astra:local image/

# Other architecture under emulation (lint can't run under emulation)
docker build --platform linux/amd64 --build-arg BOOTC_LINT=0 \
  -f image/Containerfile -t astra:local-amd64 image/
```

`podman build` works the same way inside the development VM.

## Repository layout

| Path | Contents |
|---|---|
| `image/` | Containerfile and files baked into the OS image |
| `.github/workflows/` | CI: multi-arch (x86_64 + aarch64) image build and publish (manual trigger) |
| `docs/` | Specifications, spike reports, archive |

## License

GPL-3.0-or-later. See [`LICENSE`](LICENSE).

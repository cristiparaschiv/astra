# ADR-0003: Build Quickshell ourselves, against the image's exact Qt

- **Status:** Accepted (2026-12-18, spike decision 2; implemented in M0)
- **Context:** Astra's shell runs on Quickshell (ADR-0002). Fedora 45 ships an older snapshot (0.2.1); the community
  COPR moved from 0.3.1 to 0.3.2 within one day of the spike. Quickshell links against **Qt private APIs**, which are
  not stable across Qt releases: a build against Qt 6.11 can break on 6.12. Fedora's repositories moved to Qt 6.12.1
  while the VM's base still had 6.11.2, so a package built "against the repos" can mismatch the image.
- **Decision:**
  1. Package Quickshell ourselves (`packaging/quickshell/`) from a pinned upstream release tag, verified by sha256.
  2. Build it in the Containerfile's `builder` stage, `FROM` the **same pinned base** as the final image.
  3. The spec `Requires:` the exact Qt versions (base, declarative, wayland) present at build time.
  4. `packaging/build-rpms.sh` refuses to build if installing build dependencies would change any package already in
     the base; the remedy is bumping the base digest.
  5. Crash handler off (`cpptrace` is not in Fedora 45); crashes go to the journal and systemd-coredump.
- **Consequences:** every image build compiles Quickshell (cached when packaging and base are unchanged). Upgrading
  Quickshell is an explicit change to `packaging/quickshell/`. A Qt update reaches users only through a base bump,
  which rebuilds Quickshell against it. The COPR is no longer used.

## Addendum (2026-12-19): what the guard checks

The builder guard fails only when build dependencies would change **Qt** (`qt6-*`) from the base image. Fedora's
repositories are often a day ahead of the Kinoite image for unrelated packages (first seen: a CUPS update pulled in
through `qt6-qtbase-devel`), which no base bump can fix until Kinoite recomposes; such drift is reported, not fatal.
A real library mismatch would stop Quickshell from starting, which the health check and the CI boot test catch.

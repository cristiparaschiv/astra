# ADR 0013: NVIDIA support through a separate, automatically chosen image

- **Status:** accepted (product owner, 2026-12-18); implementation scheduled after the installable ISO
- **Context:** NVIDIA's driver is a kernel module outside the mainline kernel on every distribution (not a Fedora
  limitation; Arch ships it prebuilt but has no Secure Boot out of the box). With Secure Boot, a module not signed
  by Fedora needs a key the user approves once (MOK). Only distributions with their own Microsoft-signed shim
  (Ubuntu, openSUSE) avoid that step. The open drivers (`nouveau` + NVK) work everywhere with Secure Boot but are
  weaker for gaming and have no CUDA.
- **Decision:**
  - Every Astra image keeps `nouveau` + NVK (works out of the box, including Secure Boot).
  - A separate **Astra NVIDIA** image (`ghcr.io/cristiparaschiv/astra-nvidia`) adds NVIDIA's open kernel modules
    and driver libraries (RPM Fusion), built into the image in CI and signed with Astra's module key; first boot
    on an NVIDIA machine starts the one-time key approval. Supported: RTX 20 series (Turing) and newer.
  - Chosen automatically: the installer and `switch-to-astra.sh` detect an NVIDIA card; the desktop offers to
    switch if a card is added later (one restart).
- **Why not one image for everyone:** ~1 GB more for every user, non-free software on every machine, and above all
  kernel updates (including security fixes) for *all* users would wait whenever NVIDIA's driver lags a new kernel.
  A separate image confines that to NVIDIA users.
- **Consequences:** two images per weekly build; the NVIDIA image's build may fail on a new kernel until NVIDIA
  catches up (users of it keep their current version meanwhile). CI can build and boot-test it but not test the
  GPU: a real NVIDIA machine is needed before calling it supported (same hardware report).
- **Later:** an Astra-owned shim signed through Microsoft would remove the key-approval step.

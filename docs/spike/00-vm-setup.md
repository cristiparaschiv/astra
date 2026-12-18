# Development VM setup (UTM, Apple Silicon)

A disposable aarch64 Fedora Kinoite 45 VM for day-to-day development, reached over SSH.
Nothing in the product may depend on this VM, UTM or macOS.

## 1. Download the installer

```sh
cd ~/Downloads
curl -LO https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Kinoite/aarch64/iso/Fedora-Kinoite-Installer-45-1.4.aarch64.iso
curl -LO https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Kinoite/aarch64/iso/Fedora-Kinoite-45-1.4-aarch64-CHECKSUM
shasum -a 256 -c Fedora-Kinoite-45-1.4-aarch64-CHECKSUM 2>/dev/null | grep iso
```

The last line must print `...iso: OK`.

## 2. Create the VM in UTM

1. **Create a New Virtual Machine → Virtualize → Linux.**
2. Leave **"Use Apple Virtualization" unchecked** (the QEMU backend is needed for GL acceleration).
3. Boot ISO image: the downloaded `.iso`.
4. Hardware: **Memory 16384 MB**, **CPU cores 8**, check **Enable hardware OpenGL acceleration**.
5. Storage: **80 GB**.
6. Shared directory: skip.
7. Name: **`astra-dev`**. Save.
8. Before first boot, open the VM's settings and confirm:
   - **Display → Emulated Display Card:** `virtio-gpu-gl-pci (GPU Supported)`.
   - **Network → Network Mode:** `Shared Network`.

## 3. Install Fedora Kinoite

1. Start the VM and run the installer: language, automatic disk partitioning.
2. Create a user and tick **"Make this user administrator"**.
3. When the installation finishes, shut down, then in UTM clear the CD/DVD drive (so it boots from disk), and start the VM.
4. Log in to the Plasma session and finish the Fedora welcome screens.

## 4. Enable SSH access (in the VM, in Konsole)

```sh
sudo systemctl enable --now sshd
ip -4 -brief addr      # note the 192.168.64.x address
```

**Development VM only:** allow passwordless `sudo` so the implementer can run `bootc`
commands over SSH without an interactive password prompt:

```sh
echo "$USER ALL=(ALL) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/90-astra-dev
sudo chmod 0440 /etc/sudoers.d/90-astra-dev
```

## 5. From the Mac

```sh
ssh-copy-id -i ~/.ssh/id_ed25519.pub <user>@<vm-ip>
ssh <user>@<vm-ip> 'cat /etc/os-release | head -3'
```

Then tell Claude the **username** and **IP address**. Claude adds an `astra-dev` entry to
`~/.ssh/config` and continues from there (verification of Wayland/GL, image switch, rollback).

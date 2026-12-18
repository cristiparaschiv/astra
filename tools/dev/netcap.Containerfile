# tcpdump in a small container, for network captures in the dev VM (docs/network.md):
#   sudo podman build -t astra-netcap -f tools/dev/netcap.Containerfile tools/dev
FROM registry.fedoraproject.org/fedora:45
RUN dnf -y -q --setopt=zchunk=False install tcpdump && dnf clean all

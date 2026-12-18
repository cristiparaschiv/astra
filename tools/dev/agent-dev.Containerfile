# Build environment for astra-update-agent in the dev VM.
FROM registry.fedoraproject.org/fedora:45
RUN dnf -y --setopt=zchunk=False --setopt=install_weak_deps=False install cargo rust gcc && dnf clean all

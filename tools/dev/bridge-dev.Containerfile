# Build environment for Astra.Bridge in the dev VM (small; not the 8 GB OS image).
# Qt must match the OS image's Qt minor version (tools/dev/bridge-build.sh checks this).
FROM registry.fedoraproject.org/fedora:45
RUN dnf -y --setopt=zchunk=False --setopt=install_weak_deps=False install \
        cmake ninja-build gcc-c++ qt6-qtbase-devel qt6-qtdeclarative-devel qt6-linguist && dnf clean all

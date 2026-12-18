# Linters for tools/dev/lint.sh (and CI): ShellCheck, Python for design/generate.py, desktop-file-validate.
FROM registry.fedoraproject.org/fedora:45
RUN dnf -y -q --setopt=zchunk=False install ShellCheck python3 desktop-file-utils diffutils && dnf clean all

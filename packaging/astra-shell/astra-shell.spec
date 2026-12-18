# Astra shell: QML configuration for Quickshell + session integration (ARCHITECTURE §3.2, §3.3).
# Source is the repository's shell/ directory (packaging/build-rpms.sh makes the tarball).
Name:           astra-shell
Version:        0.2.0
Release:        1%{?dist}
Summary:        Astra desktop shell
License:        GPL-3.0-or-later
URL:            https://github.com/cristiparaschiv/astra
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch
BuildRequires:  systemd-rpm-macros

Requires:       quickshell
Requires:       astra-shell-bridge
# startplasma-wayland, kded, KRunner, task manager QML models
Requires:       plasma-workspace
Requires:       kf6-kirigami
Requires:       astra-branding

%description
Astra's desktop shell (panel, dock, launcher, quick settings, notifications,
on-screen displays) and the "Astra" login session, which runs the Plasma
Wayland session with Astra's shell instead of plasmashell.

%prep
%autosetup -n %{name}-%{version}

%install
install -d %{buildroot}%{_datadir}/astra/shell
cp -a shell.qml services style surfaces %{buildroot}%{_datadir}/astra/shell/
install -Dm644 session/astra.desktop %{buildroot}%{_datadir}/wayland-sessions/astra.desktop
%{_datadir}/applications/astra-welcome.desktop
install -Dm644 session/astra-welcome.desktop %{buildroot}%{_datadir}/applications/astra-welcome.desktop
install -Dm644 session/astra-shell.service %{buildroot}%{_userunitdir}/astra-shell.service
install -Dm644 session/plasmashell-astra.conf %{buildroot}%{_userunitdir}/plasma-plasmashell.service.d/50-astra.conf
install -d %{buildroot}%{_userunitdir}/plasma-core.target.wants
ln -s ../astra-shell.service %{buildroot}%{_userunitdir}/plasma-core.target.wants/astra-shell.service

%files
%{_datadir}/astra/shell
%{_datadir}/wayland-sessions/astra.desktop
%{_userunitdir}/astra-shell.service
%{_userunitdir}/plasma-core.target.wants/astra-shell.service
%dir %{_userunitdir}/plasma-plasmashell.service.d
%{_userunitdir}/plasma-plasmashell.service.d/50-astra.conf

%changelog
* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.2.0-1
- Ember theming, layouts (astra/mac/windows), welcome, dock menu, notification history, updates UI

* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.1.0-1
- Panel, dock, launcher, quick settings, notifications, OSD; Astra session

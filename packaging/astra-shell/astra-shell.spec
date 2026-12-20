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
BuildRequires:  qt6-linguist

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

%build
# Translations: shell/translations/astra_<lang>.ts -> .qm (astra.ts is the untranslated template)
for ts in translations/astra_*.ts; do
    [ -e "$ts" ] || continue
    %{_qt6_bindir}/lrelease -silent "$ts" -qm "${ts%.ts}.qm"
done

%install
install -d %{buildroot}%{_datadir}/astra/shell
cp -a shell.qml services style surfaces %{buildroot}%{_datadir}/astra/shell/
install -d %{buildroot}%{_datadir}/astra/shell/translations
cp -a translations/*.qm %{buildroot}%{_datadir}/astra/shell/translations/ 2>/dev/null || :
# Installed as plasma-astra.desktop: Plasma Login Manager lists "plasma*" sessions first, then alphabetically,
# so Astra comes first and is pre-selected for users who haven't logged in yet; each user's last choice
# (e.g. Plasma) is still remembered.
install -Dm644 session/astra.desktop %{buildroot}%{_datadir}/wayland-sessions/plasma-astra.desktop
for f in astra-welcome astra-appearance astra-quicksettings astra-notifications astra-launcher astra-accounts; do
    install -Dm644 session/$f.desktop %{buildroot}%{_datadir}/applications/$f.desktop
done
install -Dm644 session/astra-shell.service %{buildroot}%{_userunitdir}/astra-shell.service
install -Dm644 session/plasmashell-astra.conf %{buildroot}%{_userunitdir}/plasma-plasmashell.service.d/50-astra.conf
install -d %{buildroot}%{_userunitdir}/plasma-core.target.wants
ln -s ../astra-shell.service %{buildroot}%{_userunitdir}/plasma-core.target.wants/astra-shell.service

%files
%{_datadir}/astra/shell
%{_datadir}/wayland-sessions/plasma-astra.desktop
%{_datadir}/applications/astra-welcome.desktop
%{_datadir}/applications/astra-appearance.desktop
%{_datadir}/applications/astra-quicksettings.desktop
%{_datadir}/applications/astra-notifications.desktop
%{_datadir}/applications/astra-launcher.desktop
%{_datadir}/applications/astra-accounts.desktop
%{_userunitdir}/astra-shell.service
%{_userunitdir}/plasma-core.target.wants/astra-shell.service
%dir %{_userunitdir}/plasma-plasmashell.service.d
%{_userunitdir}/plasma-plasmashell.service.d/50-astra.conf

%changelog
* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.2.0-1
- Ember theming, layouts (astra/mac/windows), welcome, dock menu, notification history, updates UI

* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.1.0-1
- Panel, dock, launcher, quick settings, notifications, OSD; Astra session

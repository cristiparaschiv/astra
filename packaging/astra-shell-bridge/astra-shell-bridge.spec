# Astra.Bridge QML module (ARCHITECTURE §3.4). Public Qt APIs only, so it needs at least the
# Qt it was built with (Qt 6 keeps public ABI forward-compatible).
%global qt6_min %(rpm -q --qf '%%{VERSION}' qt6-qtbase-devel 2>/dev/null | cut -d. -f1,2)

Name:           astra-shell-bridge
Version:        0.1.0
Release:        1%{?dist}
Summary:        Astra shell bridge (Plasma shell compatibility, KWin and D-Bus access for QML)
License:        GPL-3.0-or-later
URL:            https://github.com/cristiparaschiv/astra
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  cmake
BuildRequires:  ninja-build
BuildRequires:  gcc-c++
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel
Requires:       qt6-qtbase%{?_isa} >= %{qt6_min}
Requires:       qt6-qtdeclarative%{?_isa} >= %{qt6_min}

%description
QML module Astra.Bridge: provides org.kde.plasmashell compatibility (OSD service,
launcher key, login splash) when Astra's shell replaces plasmashell, KWin control,
and D-Bus calls/properties for the shell.

%prep
%autosetup -n %{name}-%{version}

%build
%cmake -GNinja -DCMAKE_BUILD_TYPE=RelWithDebInfo
%cmake_build

%install
%cmake_install

%check
test -n "%{qt6_min}"

%files
%{_libdir}/qt6/qml/Astra/Bridge

%changelog
* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.1.0-1
- ShellCompat (osdService, PlasmaShell, KSplash), KWin, DBus, DBusProperty

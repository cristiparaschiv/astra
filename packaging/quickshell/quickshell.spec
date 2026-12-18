# Quickshell, built by Astra (ADR-0003).
# Based on Fedora's quickshell.spec and the errornointernet/quickshell COPR spec.
#
# Quickshell uses Qt private APIs, so it must run against exactly the Qt it was built with.
# packaging/build-rpms.sh builds it inside the pinned base image; the Requires below pin the
# Qt versions found at build time.
%global qt6_base_ver        %(rpm -q --qf '%%{VERSION}' qt6-qtbase-devel 2>/dev/null)
%global qt6_declarative_ver %(rpm -q --qf '%%{VERSION}' qt6-qtdeclarative-devel 2>/dev/null)
%global qt6_wayland_ver     %(rpm -q --qf '%%{VERSION}' qt6-qtwayland-devel 2>/dev/null)

Name:               quickshell
Version:            0.3.2
Release:            1.astra%{?dist}
Summary:            Flexible QtQuick based desktop shell toolkit

# Code is LGPL, Hyprland protocols are BSD-3-Clause, wlr protocols are HPND-sell-variant
License:            LGPL-3.0-or-later AND BSD-3-Clause AND HPND-sell-variant
URL:                https://quickshell.org/
Source0:            quickshell-%{version}.tar.gz

BuildRequires:      cmake
BuildRequires:      cmake(Qt6Core)
BuildRequires:      cmake(Qt6CorePrivate)
BuildRequires:      cmake(Qt6Qml)
BuildRequires:      cmake(Qt6QuickPrivate)
BuildRequires:      cmake(Qt6ShaderTools)
BuildRequires:      cmake(Qt6WaylandClient)
BuildRequires:      cmake(VulkanHeaders)
BuildRequires:      desktop-file-utils
BuildRequires:      gcc-c++
BuildRequires:      ninja-build
BuildRequires:      pkgconfig(CLI11)
BuildRequires:      pkgconfig(gbm)
BuildRequires:      pkgconfig(glib-2.0)
BuildRequires:      pkgconfig(jemalloc)
BuildRequires:      pkgconfig(libdrm)
BuildRequires:      pkgconfig(libpipewire-0.3)
BuildRequires:      pkgconfig(pam)
BuildRequires:      pkgconfig(polkit-agent-1)
BuildRequires:      pkgconfig(wayland-client)
BuildRequires:      pkgconfig(wayland-protocols)
BuildRequires:      qt6-qtbase-devel
BuildRequires:      qt6-qtdeclarative-devel
BuildRequires:      qt6-qtwayland-devel
BuildRequires:      spirv-tools

# Private Qt API: same Qt version as at build time.
Requires:           qt6-qtbase%{?_isa} = %{qt6_base_ver}
Requires:           qt6-qtdeclarative%{?_isa} = %{qt6_declarative_ver}
Requires:           qt6-qtwayland%{?_isa} = %{qt6_wayland_ver}
Requires:           qt6-qtsvg%{?_isa}

Provides:           desktop-notification-daemon = %{version}-%{release}
Provides:           PolicyKit-authentication-agent = %{version}-%{release}

%description
Quickshell is a toolkit for building status bars, widgets, lockscreens and
other desktop components using QtQuick. Astra uses it as its desktop shell
runtime.

%prep
%autosetup -n quickshell -p1

%build
# CRASH_HANDLER needs cpptrace, which Fedora 45 does not package; crashes go to
# the journal and systemd-coredump instead.
%cmake  -GNinja \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo \
        -DCMAKE_SKIP_INSTALL_RPATH=ON \
        -DDISTRIBUTOR="Astra" \
        -DINSTALL_QML_PREFIX=%{_lib}/qt6/qml \
        -DCRASH_HANDLER=OFF \
        -DX11=ON
%cmake_build

%install
%cmake_install

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/*.desktop
# Refuse to ship a package whose Qt pin could not be determined.
test -n "%{qt6_base_ver}" -a -n "%{qt6_declarative_ver}" -a -n "%{qt6_wayland_ver}"

%files
%license LICENSE
%license LICENSE-GPL
%doc README.md
%{_bindir}/qs
%{_bindir}/quickshell
%{_datadir}/applications/org.quickshell.desktop
%{_datadir}/icons/hicolor/scalable/apps/org.quickshell.svg
%{_libdir}/qt6/qml/Quickshell

%changelog
* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.3.2-1.astra
- Astra build of upstream v0.3.2; Qt pinned to build-time version; crash handler off

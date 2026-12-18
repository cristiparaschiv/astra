# Astra update agent (ARCHITECTURE §3.5). Crates are fetched from crates.io at build time for now;
# vendoring for offline, reproducible builds is a follow-up.
Name:           astra-update-agent
Version:        0.1.0
Release:        1%{?dist}
Summary:        Astra update agent: stages OS updates and updates apps, never reboots
License:        GPL-3.0-or-later
URL:            https://github.com/cristiparaschiv/astra
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  cargo
BuildRequires:  rust
BuildRequires:  gcc
BuildRequires:  systemd-rpm-macros
Requires:       bootc
Requires:       flatpak
Requires:       greenboot

%description
System service on D-Bus (org.astra.Updates1): periodically downloads and stages OS image
updates with bootc (never reboots), updates Flatpak apps, skips metered connections, and
reports rollbacks so the desktop can explain them.

%prep
%autosetup -n %{name}-%{version}

%build
export CARGO_HOME=%{_builddir}/cargo-home
cargo build --release --locked 2>/dev/null || cargo build --release

%install
install -Dm755 target/release/astra-update-agent %{buildroot}%{_libexecdir}/astra/astra-update-agent
install -Dm644 data/astra-update-agent.service %{buildroot}%{_unitdir}/astra-update-agent.service
install -Dm644 data/org.astra.Updates1.conf %{buildroot}%{_datadir}/dbus-1/system.d/org.astra.Updates1.conf

%files
%{_libexecdir}/astra/astra-update-agent
%{_unitdir}/astra-update-agent.service
%{_datadir}/dbus-1/system.d/org.astra.Updates1.conf

%changelog
* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.1.0-1
- Staged OS updates (bootc), Flatpak updates, metered check, rollback reporting

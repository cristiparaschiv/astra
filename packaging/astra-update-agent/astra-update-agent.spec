# Astra update agent (ARCHITECTURE §3.5). Dependencies are pinned by the committed Cargo.lock
# (--locked); crates are fetched from crates.io at build time (vendoring for offline builds: follow-up).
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
Requires:       rpm-ostree
Requires:       flatpak
Requires:       greenboot
Requires:       polkit

%description
System service on D-Bus (org.astra.Updates1): periodically downloads and stages OS image
updates with bootc (never reboots), updates Flatpak apps, skips metered connections, and
reports rollbacks so the desktop can explain them.

%prep
%autosetup -n %{name}-%{version}

%build
export CARGO_HOME=%{_builddir}/cargo-home
cargo build --release --locked

%install
install -Dm755 target/release/astra-update-agent %{buildroot}%{_libexecdir}/astra/astra-update-agent
install -Dm755 data/astra-not-metered %{buildroot}%{_libexecdir}/astra/astra-not-metered
install -Dm644 data/astra-update-agent.service %{buildroot}%{_unitdir}/astra-update-agent.service
install -Dm644 data/org.astra.Updates1.conf %{buildroot}%{_datadir}/dbus-1/system.d/org.astra.Updates1.conf
install -Dm644 data/org.astra.Updates1.policy %{buildroot}%{_datadir}/polkit-1/actions/org.astra.Updates1.policy
# Per-user Flatpak updates (apps installed with --user), enabled for every user
install -Dm644 data/astra-flatpak-user-update.service %{buildroot}%{_userunitdir}/astra-flatpak-user-update.service
install -Dm644 data/astra-flatpak-user-update.timer %{buildroot}%{_userunitdir}/astra-flatpak-user-update.timer
install -d %{buildroot}%{_userunitdir}/timers.target.wants
ln -s ../astra-flatpak-user-update.timer %{buildroot}%{_userunitdir}/timers.target.wants/astra-flatpak-user-update.timer

%files
%{_libexecdir}/astra/astra-update-agent
%{_libexecdir}/astra/astra-not-metered
%{_unitdir}/astra-update-agent.service
%{_datadir}/dbus-1/system.d/org.astra.Updates1.conf
%{_datadir}/polkit-1/actions/org.astra.Updates1.policy
%{_userunitdir}/astra-flatpak-user-update.service
%{_userunitdir}/astra-flatpak-user-update.timer
%{_userunitdir}/timers.target.wants/astra-flatpak-user-update.timer

%changelog
* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.1.0-1
- Staged OS updates (bootc), Flatpak updates, metered check, rollback reporting

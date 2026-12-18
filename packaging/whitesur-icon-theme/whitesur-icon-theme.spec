# WhiteSur icon theme (red variant), Astra's default app icons (ADR 0012).
# Built with the upstream installer: -t red (red folders/accents), -p (KDE logo instead of Apple's logo,
# which is Apple's trademark). Installs WhiteSur-red, WhiteSur-red-dark and WhiteSur-red-light.
%global upstream_tag 2026-09-10

Name:           whitesur-icon-theme
Version:        %(echo %{upstream_tag} | tr -d -)
Release:        1%{?dist}
Summary:        WhiteSur icon theme, red variant (as used by Astra)
License:        GPL-3.0-only
URL:            https://github.com/vinceliuice/WhiteSur-icon-theme
Source0:        WhiteSur-icon-theme-%{upstream_tag}.tar.gz
BuildArch:      noarch
BuildRequires:  bash
BuildRequires:  gtk-update-icon-cache
Requires:       breeze-icon-theme
Requires:       hicolor-icon-theme

%description
WhiteSur icon theme by Vince Liuice, red colour variant with the KDE Plasma logo, in light, dark and
default flavours.

%prep
%autosetup -n WhiteSur-icon-theme-%{upstream_tag}

%build

%install
install -d %{buildroot}%{_datadir}/icons
bash ./install.sh -d %{buildroot}%{_datadir}/icons -t red -p
# The installer writes no caches; make them here so lookups are fast from the first login.
for t in %{buildroot}%{_datadir}/icons/WhiteSur-red*; do
    gtk-update-icon-cache -q -f "$t" || :
done

%files
%license COPYING
%doc README.md AUTHORS
%{_datadir}/icons/WhiteSur-red
%{_datadir}/icons/WhiteSur-red-dark
%{_datadir}/icons/WhiteSur-red-light

%changelog
* Fri Dec 18 2026 Astra <astra@localhost> - 20260910-1
- Initial package (red variant, KDE logo)

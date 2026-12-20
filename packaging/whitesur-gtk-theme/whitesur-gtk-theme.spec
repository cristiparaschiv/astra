# WhiteSur GTK theme, prebuilt "solid" variants (no window translucency): the source Astra recolours into its
# own GTK themes (AstraEmber, AstraEmberLight; image/build.sh and Appearance, ADR 0012).
%global upstream_tag 2026-09-10

Name:           whitesur-gtk-theme
Version:        %(echo %{upstream_tag} | tr -d -)
Release:        1%{?dist}
Summary:        WhiteSur GTK theme, solid light and dark (as used by Astra)
License:        MIT
URL:            https://github.com/vinceliuice/WhiteSur-gtk-theme
Source0:        WhiteSur-gtk-theme-%{upstream_tag}.tar.gz
BuildArch:      noarch
BuildRequires:  tar
BuildRequires:  xz

%description
WhiteSur GTK 2/3/4 theme by Vince Liuice, the prebuilt solid light and dark variants from its release.

%prep
%autosetup -n WhiteSur-gtk-theme-%{upstream_tag}

%build

%install
install -d %{buildroot}%{_datadir}/themes
for v in WhiteSur-Dark-solid WhiteSur-Light-solid; do
    tar -xJf release/$v.tar.xz -C %{buildroot}%{_datadir}/themes
done
# desktop-shell parts Astra doesn't use
for v in WhiteSur-Dark-solid WhiteSur-Light-solid; do
    rm -rf %{buildroot}%{_datadir}/themes/$v/{gnome-shell,cinnamon,unity,xfwm4,metacity-1,plank}
done

%files
%license COPYING
%doc README.md
%{_datadir}/themes/WhiteSur-Dark-solid
%{_datadir}/themes/WhiteSur-Light-solid

%changelog
* Sun Dec 20 2026 Astra <noreply@astra.invalid> - 20260910-1
- Initial package: prebuilt solid light/dark variants

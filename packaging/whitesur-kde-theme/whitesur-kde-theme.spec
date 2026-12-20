# WhiteSur for KDE: the Kvantum style (shapes) and Aurorae window decorations (title bars) that Astra uses
# with its own colours (ADR 0012). Only these two parts are packaged: the colour schemes, Plasma theme and
# login theme of WhiteSur-kde are not used. Assembled the way WhiteSur's install.sh does it, without running it.
%global upstream_tag 2024-11-18

Name:           whitesur-kde-theme
Version:        %(echo %{upstream_tag} | tr -d -)
Release:        1%{?dist}
Summary:        WhiteSur Kvantum style and window decorations (as used by Astra)
License:        GPL-3.0-only
URL:            https://github.com/vinceliuice/WhiteSur-kde
Source0:        WhiteSur-kde-%{upstream_tag}.tar.gz
BuildArch:      noarch
Requires:       kvantum

%description
The Kvantum theme (light and dark) and Aurorae window decorations (light and dark) of WhiteSur-kde by
Vince Liuice.

%prep
%autosetup -n WhiteSur-kde-%{upstream_tag}

%build

%install
install -d %{buildroot}%{_datadir}/Kvantum/WhiteSur %{buildroot}%{_datadir}/aurorae/themes
install -m644 Kvantum/WhiteSur/WhiteSur.kvconfig Kvantum/WhiteSur/WhiteSur.svg \
              Kvantum/WhiteSur/WhiteSurDark.kvconfig Kvantum/WhiteSur/WhiteSurDark.svg \
              %{buildroot}%{_datadir}/Kvantum/WhiteSur/
for v in WhiteSur WhiteSur-dark; do
    assets=assets; [ "$v" = WhiteSur-dark ] && assets=assets-dark
    d=%{buildroot}%{_datadir}/aurorae/themes/$v
    install -d "$d"
    cp -r aurorae/main/$v/. "$d"/
    install -m644 aurorae/common/$assets/*.svg "$d"/
    install -m644 aurorae/metadata.desktop aurorae/metadata.json "$d"/
    install -m644 aurorae/main/${v}rc "$d"/${v}rc
    sed -i "s/WhiteSur/$v/g" "$d"/metadata.desktop "$d"/metadata.json
done

%files
%license LICENSE
%doc README.md AUTHORS
%{_datadir}/Kvantum/WhiteSur
%{_datadir}/aurorae/themes/WhiteSur
%{_datadir}/aurorae/themes/WhiteSur-dark

%changelog
* Sun Dec 20 2026 Astra <noreply@astra.invalid> - 20241118-1
- Initial package: Kvantum style + Aurorae decorations only

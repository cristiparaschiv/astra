# Astra branding: Ember identity for the whole system (ADR-0012). Source: the repository's branding/.
Name:           astra-branding
Version:        0.1.0
Release:        1%{?dist}
Summary:        Astra visual identity (Ember): themes, fonts, icons, wallpapers, splash, defaults
License:        GPL-3.0-or-later
URL:            https://github.com/cristiparaschiv/astra
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch
BuildRequires:  librsvg2-tools
BuildRequires:  systemd-rpm-macros

Requires:       rsms-inter-fonts
Requires:       jetbrains-mono-fonts
Requires:       whitesur-icon-theme
Requires:       whitesur-kde-theme
Requires:       whitesur-gtk-theme
Requires:       rclone
Requires:       fuse3
Requires:       python3-gobject-base
Requires:       kvantum
Requires:       python3
Requires:       papirus-icon-theme
Requires:       papirus-icon-theme-dark
Requires:       plymouth-plugin-script
Requires:       plasma-workspace

%description
Astra's "Ember" look (black with a crimson accent): KDE colour schemes, Konsole profile,
look-and-feel package with the Astra splash, wallpapers, Plymouth boot splash, font
rendering defaults (Inter, JetBrains Mono) and system-wide KDE defaults.

%prep
%autosetup -n %{name}-%{version}

%build
# Plymouth images
rsvg-convert -w 120 -h 120 plymouth/astra/mark.svg -o plymouth/astra/mark.png
printf '<svg xmlns="http://www.w3.org/2000/svg" width="4" height="4"><rect width="4" height="4" fill="#e2273c"/></svg>' > bar.svg
printf '<svg xmlns="http://www.w3.org/2000/svg" width="4" height="4"><rect width="4" height="4" fill="#1f1f23"/></svg>' > bar-bg.svg
rsvg-convert bar.svg -o plymouth/astra/bar.png
rsvg-convert bar-bg.svg -o plymouth/astra/bar-bg.png

%install
install -d %{buildroot}%{_datadir}/color-schemes %{buildroot}%{_datadir}/konsole \
           %{buildroot}%{_datadir}/astra/wallpapers %{buildroot}%{_datadir}/plasma/look-and-feel \
           %{buildroot}%{_datadir}/plymouth/themes/astra %{buildroot}%{_datadir}/fontconfig/conf.avail \
           %{buildroot}%{_sysconfdir}/fonts/conf.d %{buildroot}%{_sysconfdir}/xdg \
           %{buildroot}%{_sysconfdir}/plasmalogin.conf.d
install -m644 color-schemes/*.colors %{buildroot}%{_datadir}/color-schemes/
install -m644 konsole/* %{buildroot}%{_datadir}/konsole/
install -m644 wallpapers/*.svg %{buildroot}%{_datadir}/astra/wallpapers/
cp -a look-and-feel/org.astra.ember.desktop %{buildroot}%{_datadir}/plasma/look-and-feel/
install -m644 plymouth/astra/astra.plymouth plymouth/astra/astra.script plymouth/astra/*.png %{buildroot}%{_datadir}/plymouth/themes/astra/
install -m644 fontconfig/50-astra-rendering.conf %{buildroot}%{_datadir}/fontconfig/conf.avail/
ln -s ../../..%{_datadir}/fontconfig/conf.avail/50-astra-rendering.conf %{buildroot}%{_sysconfdir}/fonts/conf.d/50-astra-rendering.conf
find xdg -maxdepth 1 -type f -exec install -m644 {} %{buildroot}%{_sysconfdir}/xdg/ \;
for f in astra-kdeconnect astra-user-defaults; do
    install -Dm644 xdg/autostart/$f.desktop %{buildroot}%{_sysconfdir}/xdg/autostart/$f.desktop
done
install -Dm644 kxmlgui/dolphin/dolphinui.rc %{buildroot}%{_datadir}/kxmlgui5/dolphin/dolphinui.rc
# App style: colour maps (from design/generate.py) + the builder; image/build.sh makes the system themes
install -Dm755 libexec/kvantum-theme %{buildroot}%{_libexecdir}/astra/kvantum-theme
install -Dm755 libexec/gtk-theme %{buildroot}%{_libexecdir}/astra/gtk-theme
install -Dm755 libexec/cloud-drive %{buildroot}%{_libexecdir}/astra/cloud-drive
install -Dm644 systemd/astra-cloud@.service %{buildroot}%{_userunitdir}/astra-cloud@.service
install -Dm644 gtk/settings-3.0.ini %{buildroot}%{_sysconfdir}/gtk-3.0/settings.ini
install -Dm644 gtk/settings-4.0.ini %{buildroot}%{_sysconfdir}/gtk-4.0/settings.ini
install -d %{buildroot}%{_datadir}/astra/kvantum
install -m644 kvantum/AstraEmber*.json %{buildroot}%{_datadir}/astra/kvantum/
install -m644 login/50-astra.conf %{buildroot}%{_sysconfdir}/plasmalogin.conf.d/50-astra.conf

%files
%{_datadir}/color-schemes/Astra*.colors
%{_datadir}/konsole/Astra*
%{_datadir}/astra/wallpapers
%{_datadir}/plasma/look-and-feel/org.astra.ember.desktop
%{_datadir}/plymouth/themes/astra
%{_datadir}/fontconfig/conf.avail/50-astra-rendering.conf
%{_datadir}/kxmlgui5/dolphin/dolphinui.rc
%{_libexecdir}/astra/kvantum-theme
%{_libexecdir}/astra/gtk-theme
%{_libexecdir}/astra/cloud-drive
%{_userunitdir}/astra-cloud@.service
%config(noreplace) %{_sysconfdir}/gtk-3.0/settings.ini
%config(noreplace) %{_sysconfdir}/gtk-4.0/settings.ini
%{_datadir}/astra/kvantum
%{_sysconfdir}/fonts/conf.d/50-astra-rendering.conf
%config(noreplace) %{_sysconfdir}/xdg/kdeglobals
%config(noreplace) %{_sysconfdir}/xdg/ksplashrc
%config(noreplace) %{_sysconfdir}/xdg/kscreenlockerrc
%config(noreplace) %{_sysconfdir}/xdg/kwinrc
%config(noreplace) %{_sysconfdir}/xdg/dolphinrc
%{_sysconfdir}/xdg/autostart/astra-kdeconnect.desktop
%{_sysconfdir}/xdg/autostart/astra-user-defaults.desktop
%config(noreplace) %{_sysconfdir}/plasmalogin.conf.d/50-astra.conf

%changelog
* Fri Dec 18 2026 Astra <noreply@astra.invalid> - 0.1.0-1
- Ember identity: schemes, Konsole, look-and-feel + splash, wallpapers, Plymouth, defaults

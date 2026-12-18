# ADR-0012: Visual identity — "Ember" (black + red)

- **Status:** Accepted (2026-12-18, product owner chose Ember from three live variants: Ember, Carbon, Obsidian)
- **Context:** PRD §8 asks for a distinct identity; the product owner wanted black + red and the best-rendering fonts
  and icons. Three complete variants were built live in the dev VM (shell, KDE apps, wallpaper) and compared on the
  real desktop.
- **Decision:**
  - **Theme Ember:** deep black surfaces (#141416 / #0e0e10), crimson accent #e2273c (hover #f53d52), soft corners
    (8/12/20 px), warm low-glow wallpaper. Carbon and Obsidian stay defined in `design/themes.json` but are not offered.
  - **Single source of truth:** `design/themes.json` → `design/generate.py` → shell tokens (`shell/style/Themes.qml`),
    KDE colour schemes (`branding/color-schemes/`), Konsole scheme + profile (`branding/konsole/`).
  - **Typography:** Inter 4.1 (static) for UI, 10 pt (window titles Medium); JetBrains Mono 2.304 for monospace;
    fontconfig: antialias, hintslight, RGB subpixel, lcddefault.
  - **Icons:** Papirus-Dark with red folders; the shell uses symbolic variants where it recolours icons.
- **Packaging (next image build, `astra-branding`):** fonts (`rsms-inter-fonts`, `jetbrains-mono-fonts`),
  `papirus-icon-theme` (+ red folder links set at build time), colour schemes and Konsole files in `/usr/share`,
  fontconfig in `/etc/fonts/conf.d`, defaults in `/etc/xdg/kdeglobals` (fonts, icons, Xft, `ColorScheme=AstraEmber`)
  and `/etc/xdg/konsolerc`, wallpapers in `/usr/share/astra/wallpapers`.
- **Consequences:** a light variant (PRD: "excellent dark and light themes") is still to be designed in the same
  file; non-KDE apps follow via KDE's GTK integration as far as their toolkits allow.

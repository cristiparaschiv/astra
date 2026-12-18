# ADR-0011: Data providers for notifications and quick settings

- **Status:** Accepted (2026-12-18, M2)
- **Context:** ARCHITECTURE §3.3 listed a first choice per domain, to be confirmed by evaluation. Quickshell 0.3.2
  added `Networking` (NetworkManager) and `Bluetooth` (BlueZ) modules with public QML APIs. KDE's plasma-nm and volume
  models are private APIs (`org.kde.plasma.private.*`) that may change between Plasma releases.
- **Decision:** prefer public APIs; all access goes through `shell/services/`:

  | Domain | Provider |
  |---|---|
  | Notifications | Quickshell `NotificationServer` (history = tracked notifications; popups are a view) |
  | Audio | Quickshell `Pipewire` |
  | Network / Wi-Fi | Quickshell `Networking` (**changed** from plasma-nm). Wi-Fi password prompts for saved networks still come from KDE's NM secret agent in kded6; new networks take the password in quick settings (`connectWithPsk`) |
  | Bluetooth | Quickshell `Bluetooth` (**changed** from BluezQt); pairing new devices opens KDE's Bluetooth settings for now |
  | Power profiles, battery | Quickshell `UPower` / `PowerProfiles` (tuned-ppd on Fedora) |
  | Brightness | KDE PowerDevil `org.kde.ScreenBrightness` (D-Bus) |
  | Night light | KWin `org.kde.KWin.NightLight` (state) + `kwinrc [NightColor] Active` (toggle) |
  | Session actions | `loginctl lock-session`; KDE `org.kde.LogoutPrompt` for log out/restart/shut down |

- **Consequences:** fewer private-API dependencies. D-Bus reads (brightness, night light) and KWin calls go through
  `busctl`/`qdbus-qt6` processes until `Astra.Bridge` exists (ARCHITECTURE §3.4). **Not yet verified on hardware:**
  Wi-Fi and Bluetooth (the dev VM has neither); battery display (no battery in the VM). These need the x86_64
  reference hardware.

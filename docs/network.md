# Network connections made by Astra

PRD §7.3: *"All network communication by Astra components is documented"* and *"No telemetry without explicit
opt-in consent."* Success criterion: *"Network capture of an idle Astra session shows only documented
connections."* This page lists every connection, measured or known, with what it sends and how to turn it off.

## Measured: idle session (2026-12-18)

20 minutes, logged in to the Astra session, nothing open, after the first update check had already run.
Captured with `tcpdump` on the VM's network interface (SSH excluded) and summarised with
`tools/dev/netcap-report.sh`.

| Destination | What | How often | What it sends | Turn off |
|---|---|---|---|---|
| `fedoraproject.org` (HTTP, port 80) — `/static/hotspot.txt` | **Connectivity check** by NetworkManager (Fedora default): detects "connected but no internet" and Wi-Fi login pages (hotels, trains), so the desktop can say so | Every 5 min, and on network changes | A plain HTTP request; Fedora's servers see your IP address and that a Fedora-based system is online. No identifiers. | `/etc/NetworkManager/conf.d/99-no-connectivity.conf` with `[connectivity]` `enabled=false`, then `systemctl restart NetworkManager` |
| `2.fedora.pool.ntp.org` (UDP 123) | **Time sync** (chrony) — correct time is needed for HTTPS, updates and signatures | A few packets every few minutes | Standard NTP requests | Not recommended. `/etc/chrony.conf` can point to another server. |
| Local network only: mDNS (UDP 5353), DHCP, ARP / IPv6 neighbour discovery, a reverse lookup of the computer's own address at the local router | Finding printers and other devices; getting an address | Continuous, small | Hostname and offered services to the local network | `systemctl disable --now avahi-daemon.socket avahi-daemon.service` (printer discovery stops) |

Nothing else left the computer: no Astra, KDE or Flathub connections while idle.

The capture also shows many repeated IPv6 attempts to the connectivity check. That's the test network
(IPv6 is advertised but has no route to the internet), not Astra: each check tries every IPv6 address before
using IPv4.

## Known, not idle: scheduled or on demand

| Component | Destination | When | What it sends | Turn off |
|---|---|---|---|---|
| **Astra update agent** (`astra-update-agent.service`) | The Astra image registry (`ghcr.io/cristiparaschiv/astra`); plus Fedora's mirrors **only** if you added packages with `rpm-ostree install` | 10 min after start, then every 6 h, or "Check now". **Skipped on metered connections.** Download only if an update exists. | Standard registry/mirror requests (IP address, `User-Agent` of the tools) | `systemctl disable --now astra-update-agent` — you then update manually with `sudo bootc upgrade` |
| **Flathub** | `dl.flathub.org`, `flathub.org` | When you open Discover, install or update an app; automatic app updates run with the update agent (apps for all users) and every 6 h per user (`astra-flatpak-user-update.timer`, only if you have apps installed just for yourself). **Skipped on metered connections.** Discover's own update notifier is off in Astra. | App catalogue and app downloads | Don't use Flathub apps, or remove the remote: `flatpak remote-delete flathub`; `systemctl --user disable astra-flatpak-user-update.timer` |
| **DNSSEC root key** (`unbound-anchor.timer`, Fedora default) | `data.iana.org` | Daily, only when the root key needs refreshing | A request for the root key file | `systemctl disable unbound-anchor.timer` |
| **KDE Connect** (`kdeconnectd`) | Local network only, UDP/TCP 1716 | **Off until you use it:** starts when you open KDE Connect, and at login only once a device is paired (Astra change, 2026-12-18) | Announces the device name and type to the local network so phones can pair | Unpair all devices (it then stops starting at login) |
| **Location** (geoclue) | A Wi-Fi/IP location service | **Only when an app asks** (e.g. Night Light in "automatic location" mode — off by default) | Nearby Wi-Fi network identifiers / IP address | Don't enable automatic location; System Settings › Privacy |
| **Crash reports** (DrKonqi) | KDE's crash-report server | **Only if you choose to send** a report after a crash | The crash report you see before sending | Nothing to turn off |
| **Fedora "countme"** | Fedora mirrors | **Off in Astra** (weekly anonymous "this system exists" ping in Fedora) | — | Already off: masked in the image |

## Not yet covered (to do)

- Capture from **boot to the welcome screen** (first boot: update check, Flathub setup) — the idle capture
  above starts after login.
- **Firefox** makes its own connections (updates of safe-browsing lists, its own settings); to be measured and
  documented separately.
- Repeat on the **installed image** (not the VM with the development shell) before each release, with
  `tools/dev/netcap-report.sh`.

## How to repeat the measurement

```bash
# in the VM: capture 20 minutes (SSH excluded), then summarise
sudo podman run --rm --net=host --cap-add NET_RAW,NET_ADMIN -v /var/tmp/netcap:/out:z astra-netcap \
    timeout 1200 tcpdump -i enp0s1 -nn -s 256 -w /out/idle.pcap "not (tcp port 22)"
sudo tools/dev/netcap-report.sh /var/tmp/netcap/idle.pcap
```

(`astra-netcap`: `sudo podman build -t astra-netcap -f tools/dev/netcap.Containerfile tools/dev`.)

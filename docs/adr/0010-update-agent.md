# ADR-0010: Update agent stages updates only; the user restarts

- **Status:** Accepted (2026-12-18, M4)
- **Context:** PRD H1 ("unbreakable") and §6.7: updates must not surprise or break the user. Fedora's
  `bootc-fetch-apply-updates.timer` applies *and reboots*; Discover's rpm-ostree plugin also starts OS updates on its own
  (observed on the first login in the dev VM). Two updaters race; neither explains rollbacks.
- **Decision:**
  1. `astra-update-agent` (Rust, system service, D-Bus `org.astra.Updates1`) is the **only** OS updater. It runs
     `bootc upgrade --check`, then `bootc upgrade` (download + stage); it **never reboots**. First check 10 min after
     boot, then every 6 h; automatic checks skip metered connections; `CheckNow` forces one.
  2. It also updates system Flatpak apps.
  3. The image removes `plasma-discover-rpm-ostree`; Discover keeps managing apps.
  4. Rollback reporting: greenboot `red.d/50-astra-update-failed.sh` writes `/var/lib/astra/update-failed.json`
     (digest + version of the failing image) and shows a calm Plymouth message (best effort). When the system runs a
     different image, the agent reports `RolledBack` until `AcknowledgeRollback`.
  5. The shell announces "An update is ready — restart when it suits you" and explains rollbacks in plain language;
     "Restart now" opens KDE's restart confirmation. Announcements are remembered so they aren't repeated per login.
  6. Authorization: root owns the name; anyone may read properties. `CheckNow` (which can override the metered
     check) and `AcknowledgeRollback` (which deletes root-owned state) are authorized by **polkit** per call: only the
     active local session (`allow_active=yes`, no prompt). Metered detection fails closed. (Changed after automated
     security review, 2026-12-18; previously any local user could call them.)
  8. Dependencies: `Cargo.lock` committed; builds use `--locked`. Vendoring for offline builds is a follow-up.
  7. The image sets `org.opencontainers.image.version` to Astra's version so bootc/agent show it.
- **Consequences:** one place decides when updates happen. Crates are fetched at build time (vendoring is a
  follow-up). User-installed (per-user) Flatpaks are not yet updated by the agent.

## Addendum (2026-12-18): apps installed per user

The agent is a system service and updates system-wide Flatpaks only. Apps installed with `--user` (in
`~/.local/share/flatpak`) are updated by `astra-flatpak-user-update.timer`, a user timer enabled for every user
(15 min after login, then every 6 h, randomised by 20 min). It runs only if the user has Flatpaks of their own
(otherwise `flatpak update` would still download the ~45 MB catalogue) and not on metered connections
(`/usr/libexec/astra/astra-not-metered`, fail-closed like the agent). Discover's update notifier is hidden from
autostart: its notices would duplicate Astra's automatic updates.


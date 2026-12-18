# Developing Astra

Work happens **live in the dev VM** (see `docs/spike/00-vm-setup.md`); the OS image is built once at the end of a
batch of work (PRD §9.3). From the Mac:

| Task | Command | Notes |
|---|---|---|
| Shell (QML): sync + hot reload | `tools/dev/shell-sync.sh` | Quickshell reloads in ~1 s; a broken edit keeps the last good config |
| Shell: restart (replaces the packaged shell until logout) | `tools/dev/shell-sync.sh --start` | Needed after changing an `IpcHandler` function (they don't hot-reload) |
| Shell: logs / screenshot | `tools/dev/shell-sync.sh --logs` / `--shot FILE` | |
| Bridge (C++ QML plugin) | `tools/dev/bridge-build.sh` | Builds in a small Fedora container in the VM; then `--start` |
| Update agent (Rust) | `tools/dev/agent-build.sh` | Binary in `~/astra/build/agent/release/` |
| Translatable strings → template | `tools/dev/i18n-extract.sh` | Writes `shell/translations/astra.ts` |
| What a screen reader sees | `python3 ~/astra/tools/dev/a11y-dump.py` (in the VM) | Needs `org.a11y.Status IsEnabled=true` |
| **Tests: shell smoke test** | `tools/test/shell-smoke.sh` | Starts the shell, checks for QML errors, opens every surface and layout (~30 s) |
| **Tests: update agent** | `tools/dev/agent-build.sh --test` | Unit tests of the agent's decisions (status parsing, rollback, layered, metered) |
| **Lint** | `tools/dev/lint.sh` | ShellCheck on all scripts, generated theme files in sync, desktop entries |
| Move to the newest Fedora base | `tools/bump-base.sh` (`--check` only reports) | Rewrites the pinned digests; then pre-check, build, boot, commit |
| Network capture → report | see `docs/network.md` | Re-run before releases |
| Pre-check all Astra packages | `tools/dev/check-packages.sh` (in the VM) | ~1.5 min; **run before every image build** |
| Image build (end of a batch) | `tools/dev/build-image.sh` (in the VM) | Content-hash cache: Quickshell only rebuilds when its packaging changes |
| Theme outputs from tokens | `python3 design/generate.py` | `design/themes.json` is the single source of truth |

CI (`.github/workflows/checks.yml`) runs lint, agent tests and the package builds on every push and pull
request; image builds stay manual (`build-image.yml`). The shell smoke test needs a running session, so it
runs in the dev VM (and later in the VM boot test).

Shell IPC test hooks: `qs -p ~/astra/shell/shell.qml ipc call astra <function>` (see `shell/shell.qml`).

## Lessons (from real mistakes)

- **RPM specs:** don't edit `%install`/`%files` with find-and-replace — the same path appears in both sections and
  lines end up in the wrong one (happened three times). Rewrite the sections whole, then run `check-packages.sh`.
- **Files owned by base packages** (e.g. `/etc/xdg/konsolerc` by `konsole-part`) can't be shipped by an Astra RPM;
  merge settings into them in `image/build.sh` instead. Only an install into the real base catches this.
- **Boot path:** run health checks and boot scripts on the live system before they go into an image that can
  reboot automatically; know the escape (Esc at boot → previous entry).
- **Logic must not compare displayed (translated) text** — compare enums/keys (`Power.customProfile`, not
  `profileName !== "Balanced"`).
- **KDE CLI tools** (`plasma-apply-colorscheme`, `kscreen-doctor`) need the session's `WAYLAND_DISPLAY`; without it
  they abort and KDE's crash reporter shows "Service Crash" notifications.
- **`pgrep -f` / `pkill -f`** over SSH match the SSH command line itself; use PIDs or `[x]` patterns.

## Releases

1. **Build** (`build-image.yml`): weekly on Mondays, or by hand. Builds x86_64 and aarch64, **boot-tests the
   x86_64 image in a VM** (`tools/test/boot-test.sh`: disk image → QEMU/KVM → health checks pass and the login
   manager starts; the console log is kept as an artifact), then publishes `:<version>` and `:testing`, signed.
   Nothing is published if the boot test fails.
2. **Try it**: `sudo bootc switch --enforce-container-sigpolicy ghcr.io/cristiparaschiv/astra:testing` in the
   dev VM (or `bootc upgrade` if already on testing), reboot, look around.
3. **Promote** (`promote.yml`, by hand): moves that build to `:latest` (what users receive) and `:45`.

Signing key: created once with `tools/setup-signing.sh` (private key in `~/.astra-signing` and GitHub secrets;
public key in `image/system_files/etc/pki/containers/astra.pub`). New Fedora base: `tools/bump-base.sh`.


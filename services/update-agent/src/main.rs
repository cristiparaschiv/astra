//! Astra update agent (ARCHITECTURE §3.5, PRD §6.7).
//!
//! - Periodically checks for a new OS image (`bootc upgrade --check`), downloads and stages it
//!   (`bootc upgrade`). Never reboots: the shell asks the user to "restart when convenient".
//! - Updates Flatpak apps (system installation).
//! - Systems with layered RPMs (`rpm-ostree install`) are upgraded with rpm-ostree instead of
//!   bootc, which keeps the layered packages.
//! - Skips automatic checks on metered connections.
//! - Reports a rollback: greenboot's red.d script leaves a marker when an update fails its boot
//!   checks; once the system runs a different (working) image, `RolledBack` is true until the
//!   user acknowledges it.
//!
//! D-Bus (system bus): org.astra.Updates1 at /org/astra/Updates1.

use std::sync::Arc;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use tokio::process::Command;
use tokio::sync::{mpsc, Mutex};
use std::collections::HashMap;

use zbus::message::Header;
use zbus::object_server::SignalEmitter;
use zbus::zvariant::Value;
use zbus::{connection, fdo, interface, Connection};

const BUS_NAME: &str = "org.astra.Updates1";
const PATH: &str = "/org/astra/Updates1";
const FAILED_MARKER: &str = "/var/lib/astra/update-failed.json";
const ACTION_CHECK: &str = "org.astra.Updates1.check";
const ACTION_ACK: &str = "org.astra.Updates1.acknowledge-rollback";

/// Ask polkit whether the D-Bus caller may perform `action` (no interactive prompt).
/// Policy (org.astra.Updates1.policy): only the active local session is allowed.
async fn authorized(conn: &Connection, header: &Header<'_>, action: &str) -> fdo::Result<()> {
    let sender = header.sender().ok_or_else(|| fdo::Error::AccessDenied("no sender".into()))?.to_string();
    let mut subject_details: HashMap<&str, Value> = HashMap::new();
    subject_details.insert("name", Value::from(sender.as_str()));
    let details: HashMap<&str, &str> = HashMap::new();
    let reply = conn
        .call_method(
            Some("org.freedesktop.PolicyKit1"),
            "/org/freedesktop/PolicyKit1/Authority",
            Some("org.freedesktop.PolicyKit1.Authority"),
            "CheckAuthorization",
            &(("system-bus-name", subject_details), action, details, 0u32, ""),
        )
        .await
        .map_err(|e| fdo::Error::AccessDenied(format!("polkit: {e}")))?;
    let (is_authorized, _challenge, _details): (bool, bool, HashMap<String, String>) =
        reply.body().deserialize().map_err(|e| fdo::Error::AccessDenied(format!("polkit: {e}")))?;
    if is_authorized { Ok(()) } else { Err(fdo::Error::AccessDenied(format!("not authorized: {action}"))) }
}

#[derive(Default, Clone)]
struct State {
    state: String, // idle | checking | downloading | staged | error
    booted_version: String,
    booted_digest: String,
    staged_version: String,
    last_check: i64,
    last_error: String,
    rolled_back: bool,
    failed_version: String,
}

struct Updates {
    shared: Arc<Mutex<State>>,
    trigger: mpsc::Sender<bool>, // true = forced (ignore metered)
}

#[interface(name = "org.astra.Updates1")]
impl Updates {
    #[zbus(property)]
    async fn state(&self) -> String { self.shared.lock().await.state.clone() }
    #[zbus(property)]
    async fn booted_version(&self) -> String { self.shared.lock().await.booted_version.clone() }
    #[zbus(property)]
    async fn staged_version(&self) -> String { self.shared.lock().await.staged_version.clone() }
    #[zbus(property)]
    async fn last_check(&self) -> i64 { self.shared.lock().await.last_check }
    #[zbus(property)]
    async fn last_error(&self) -> String { self.shared.lock().await.last_error.clone() }
    #[zbus(property)]
    async fn rolled_back(&self) -> bool { self.shared.lock().await.rolled_back }
    #[zbus(property)]
    async fn failed_version(&self) -> String { self.shared.lock().await.failed_version.clone() }

    /// Check (and stage) now, even on a metered connection. Active local session only (polkit).
    async fn check_now(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &Connection,
    ) -> fdo::Result<()> {
        authorized(conn, &header, ACTION_CHECK).await?;
        let _ = self.trigger.try_send(true);
        Ok(())
    }

    /// The user has seen the rollback explanation. Active local session only (polkit).
    async fn acknowledge_rollback(
        &self,
        #[zbus(header)] header: Header<'_>,
        #[zbus(connection)] conn: &Connection,
        #[zbus(signal_emitter)] emitter: SignalEmitter<'_>,
    ) -> fdo::Result<()> {
        authorized(conn, &header, ACTION_ACK).await?;
        {
            let mut s = self.shared.lock().await;
            s.rolled_back = false;
            s.failed_version.clear();
        }
        let _ = std::fs::remove_file(FAILED_MARKER);
        self.rolled_back_changed(&emitter).await?;
        self.failed_version_changed(&emitter).await?;
        Ok(())
    }
}

fn now() -> i64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

async fn run(cmd: &str, args: &[&str]) -> Result<String, String> {
    let out = Command::new(cmd).args(args).output().await.map_err(|e| format!("{cmd}: {e}"))?;
    let text = String::from_utf8_lossy(&out.stdout).to_string() + &String::from_utf8_lossy(&out.stderr);
    if out.status.success() { Ok(text) } else { Err(format!("{cmd} {}: {}", args.join(" "), text.trim())) }
}

/// (version, image digest, ostree checksum) of the deployment flagged `which` ("booted" or "staged")
/// in `rpm-ostree status --json`. Unlike `bootc status`, this also reports systems with layered
/// packages.
fn deployment(status: &serde_json::Value, which: &str) -> Option<(String, String, String)> {
    let d = status
        .get("deployments")?
        .as_array()?
        .iter()
        .find(|d| d.get(which).and_then(|v| v.as_bool()).unwrap_or(false))?;
    let s = |k: &str| d.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    Some((s("version"), s("container-image-reference-digest"), s("checksum")))
}

async fn rpmostree_status() -> Result<serde_json::Value, String> {
    let text = run("rpm-ostree", &["status", "--json"]).await?;
    serde_json::from_str(&text).map_err(|e| format!("rpm-ostree status: {e}"))
}

async fn bootc_status() -> Result<serde_json::Value, String> {
    let text = run("bootc", &["status", "--json"]).await?;
    serde_json::from_str(&text).map_err(|e| format!("bootc status: {e}"))
}

/// NetworkManager Metered: 1 = yes, 3 = guess yes. Fails closed: if it can't be determined,
/// treat the connection as metered (automatic checks wait; CheckNow still works).
async fn metered(system: &Connection) -> bool {
    let reply = system
        .call_method(
            Some("org.freedesktop.NetworkManager"),
            "/org/freedesktop/NetworkManager",
            Some("org.freedesktop.DBus.Properties"),
            "Get",
            &("org.freedesktop.NetworkManager", "Metered"),
        )
        .await;
    let Ok(reply) = reply else { return true };
    let Ok(value) = reply.body().deserialize::<zbus::zvariant::OwnedValue>() else { return true };
    match u32::try_from(value) {
        Ok(m) => matches!(m, 1 | 3),
        Err(_) => true,
    }
}

/// Refresh booted/staged versions and rollback state from bootc + the failure marker.
async fn refresh(shared: &Arc<Mutex<State>>) {
    let Ok(status) = rpmostree_status().await else { return };
    let mut s = shared.lock().await;
    if let Some((v, d, _)) = deployment(&status, "booted") {
        s.booted_version = v;
        s.booted_digest = d;
    }
    s.staged_version = deployment(&status, "staged").map(|(v, _, _)| v).unwrap_or_default();
    if let Ok(text) = std::fs::read_to_string(FAILED_MARKER) {
        if let Ok(marker) = serde_json::from_str::<serde_json::Value>(&text) {
            let failed_digest = marker.get("digest").and_then(|v| v.as_str()).unwrap_or("");
            // Rolled back = we are running something other than the image that failed.
            if !failed_digest.is_empty() && failed_digest != s.booted_digest {
                s.rolled_back = true;
                s.failed_version = marker.get("version").and_then(|v| v.as_str()).unwrap_or("").to_string();
            }
        }
    }
    if s.state.is_empty() || s.state == "idle" {
        s.state = if s.staged_version.is_empty() { "idle".into() } else { "staged".into() };
    }
}

async fn set_state(shared: &Arc<Mutex<State>>, conn: &Connection, state: &str, error: Option<String>) {
    {
        let mut s = shared.lock().await;
        s.state = state.to_string();
        if let Some(e) = error {
            s.last_error = e;
        }
    }
    emit_all(conn).await;
}

async fn emit_all(conn: &Connection) {
    let Ok(iface_ref) = conn.object_server().interface::<_, Updates>(PATH).await else { return };
    let iface = iface_ref.get().await;
    let e = iface_ref.signal_emitter();
    let _ = iface.state_changed(e).await;
    let _ = iface.booted_version_changed(e).await;
    let _ = iface.staged_version_changed(e).await;
    let _ = iface.last_check_changed(e).await;
    let _ = iface.last_error_changed(e).await;
    let _ = iface.rolled_back_changed(e).await;
    let _ = iface.failed_version_changed(e).await;
}

/// One update cycle.
async fn cycle(shared: &Arc<Mutex<State>>, conn: &Connection, forced: bool) {
    if !forced && metered(conn).await {
        eprintln!("metered connection: skipping automatic update check");
        return;
    }
    set_state(shared, conn, "checking", Some(String::new())).await;

    // OS image: check, then download + stage. Neither path reboots.
    // If the user layered extra RPMs (`rpm-ostree install`), bootc marks the deployment
    // "incompatible" and refuses to upgrade; rpm-ostree upgrades the image *and* re-applies
    // the layered packages, so use it then (layered packages are a supported way to install
    // software that isn't on Flathub — PRD §6.9).
    let layered = bootc_status()
        .await
        .ok()
        .and_then(|s| s.pointer("/status/booted/incompatible").and_then(|v| v.as_bool()))
        .unwrap_or(false);
    let mut error = None;
    if layered {
        // `rpm-ostree upgrade --check` only looks at RPM repos and is unreliable for container
        // images (rpm-ostree#1579). Run the upgrade itself: it pulls a newer image if there is
        // one, re-applies layered packages (and updates them), and stages a deployment only if
        // something changed. Compare the staged checksum before/after.
        let staged_before = rpmostree_status().await.ok().and_then(|st| deployment(&st, "staged")).map(|d| d.2);
        set_state(shared, conn, "downloading", None).await;
        match run("rpm-ostree", &["upgrade"]).await {
            Ok(_) => {
                let staged_after = rpmostree_status().await.ok().and_then(|st| deployment(&st, "staged")).map(|d| d.2);
                if staged_after.is_some() && staged_after != staged_before {
                    eprintln!("OS image (with layered packages): update staged for next boot");
                } else {
                    eprintln!("OS image (with layered packages): up to date");
                }
            }
            Err(e) => error = Some(e),
        }
    } else {
        match run("bootc", &["upgrade", "--check"]).await {
            Ok(out) if out.contains("No changes") => eprintln!("OS image: up to date"),
            Ok(_) => {
                set_state(shared, conn, "downloading", None).await;
                match run("bootc", &["upgrade", "--quiet"]).await {
                    Ok(_) => eprintln!("OS image: update staged for next boot"),
                    Err(e) => error = Some(e),
                }
            }
            Err(e) => error = Some(e),
        }
    }

    // Apps: Flatpak (system). Failures are logged, not fatal for the OS update.
    match run("flatpak", &["update", "--system", "--noninteractive", "-y"]).await {
        Ok(_) => eprintln!("Flatpak: updated"),
        Err(e) => eprintln!("Flatpak: {e}"),
    }

    {
        let mut s = shared.lock().await;
        s.last_check = now();
        s.state = "idle".into(); // refresh() decides idle/staged
    }
    refresh(shared).await;
    let state = if error.is_some() { "error" } else { "" };
    if !state.is_empty() {
        eprintln!("update check failed: {}", error.clone().unwrap_or_default());
        set_state(shared, conn, state, error).await;
    } else {
        emit_all(conn).await;
    }
}

fn env_secs(name: &str, default: u64) -> Duration {
    Duration::from_secs(std::env::var(name).ok().and_then(|v| v.parse().ok()).unwrap_or(default))
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let once = std::env::args().any(|a| a == "--once");
    let shared = Arc::new(Mutex::new(State { state: "idle".into(), ..Default::default() }));
    let (tx, mut rx) = mpsc::channel::<bool>(4);

    let conn = connection::Builder::system()?
        .name(BUS_NAME)?
        .serve_at(PATH, Updates { shared: shared.clone(), trigger: tx.clone() })?
        .build()
        .await?;
    refresh(&shared).await;
    emit_all(&conn).await;
    {
        let s = shared.lock().await;
        eprintln!("astra-update-agent: booted {} staged '{}' rolled_back {}", s.booted_version, s.staged_version, s.rolled_back);
    }

    if once {
        cycle(&shared, &conn, true).await;
        let s = shared.lock().await;
        println!("state={} booted={} staged={} error={}", s.state, s.booted_version, s.staged_version, s.last_error);
        return Ok(());
    }

    // Schedule: first check after ASTRA_UPDATE_FIRST_DELAY (default 10 min), then every
    // ASTRA_UPDATE_INTERVAL (default 6 h). CheckNow triggers an immediate forced cycle.
    let first = env_secs("ASTRA_UPDATE_FIRST_DELAY", 600);
    let interval = env_secs("ASTRA_UPDATE_INTERVAL", 6 * 3600);
    let mut next = tokio::time::Instant::now() + first;
    loop {
        tokio::select! {
            _ = tokio::time::sleep_until(next) => {
                cycle(&shared, &conn, false).await;
                next = tokio::time::Instant::now() + interval;
            }
            Some(forced) = rx.recv() => {
                cycle(&shared, &conn, forced).await;
            }
        }
    }
}

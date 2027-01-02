//! The .NET sidecar host (ADR-014): the only code that starts a process for `DotNet` calls.
//! Core crates see the `DotNetHost` trait; this implements it for front ends that may touch the
//! OS. One sidecar process per VM session, started at the first call that reaches it.
//!
//! Protocol (internal to this file and `tools/dotnet-sidecar`): one request, one reply, in order,
//! over stdin and stdout. A message is a 4-byte little-endian length and that many bytes of UTF-8
//! JSON. Values are tagged objects (`{"t":"s","v":"text"}`), see `tools/dotnet-sidecar/Marshal.cs`.
//!
//! The .NET sidecar host (ADR-014): one process per session, standby processes started at run start
//! (`prewarm`) or beside the first process a session needs (`prewarm_on_first_use`, `al-runner` with
//! the compile cache), start-up stats. Entry points: `SidecarConfig`, `SidecarStats`, `SidecarHost`,
//! `prewarm`, `encode`, `decode`.

use al_host::dotnet::{
    Accessor, DotNetArg, DotNetFailure, DotNetHandle, DotNetHost, DotNetReply, DotNetSession, DotNetSessionConfig,
    DotNetTarget, DotNetType, DotNetUnavailable, DotNetValue, RegionUse, StreamEffects,
};
use serde_json::{Value, json};
use std::io::{BufRead, BufReader, Read, Write};
use std::path::{Path, PathBuf};
use std::process::{Child, ChildStdin, Command, Stdio};
use std::sync::mpsc::{Receiver, RecvTimeoutError, channel};
use std::sync::{Arc, Mutex, OnceLock};
use std::time::Duration;

/// The protocol version the sidecar must speak.
pub const PROTOCOL: u64 = 8;

/// Where the sidecar and .NET are found and how a call is bounded.
#[derive(Debug, Clone)]
pub struct SidecarConfig {
    /// The `dotnet` executable; default: `DOTNET_ROOT`, `PATH`, the usual install folders.
    pub dotnet: Option<PathBuf>,
    /// `--dotnet-sidecar PATH` / `ALRT_DOTNET_SIDECAR`: the built `AlDotNetSidecar.dll`.
    pub sidecar: Option<PathBuf>,
    /// The repository root, for `tools/dotnet-sidecar` (the source the cache is built from).
    pub source_root: Option<PathBuf>,
    /// Where a built sidecar is cached; default [`sidecar_cache_dir_from_env`] with no `--cache-dir`.
    pub cache_dir: Option<PathBuf>,
    /// `--dotnet-assembly-dir DIR` (repeatable): searched for assemblies the runtime does not
    /// ship, after the platform package folders (ADR-014 section 3, step 3).
    pub assembly_dirs: Vec<PathBuf>,
    /// `--dotnet-allow-roll-forward`: when the .NET major the BC version needs is not installed, run on the lowest
    /// newer one, with a warning (`crate::dotnet_runtime`).
    pub allow_roll_forward: bool,
    /// The BC major in use: without `service_runtime` it picks the .NET major the sidecar runs on
    /// (`dotnet_runtime::runtime_major_for_bc`; al-runner issues 6924 and 5590). `None`: .NET 8.
    pub bc_major: Option<u32>,
    /// The service tier the DotNet types load from, which names the .NET major the sidecar runs on
    /// (`dotnet_runtime::ServiceRuntime`). `None`: the run has none, and `bc_major` decides.
    pub service_runtime: Option<crate::dotnet_runtime::ServiceRuntime>,
    /// The extracted service folder of another build of the BC major, probed after `assembly_dirs` when the run's
    /// service tier runs on the .NET major its runtime configuration names (`dotnet_runtime::probe_folders`).
    pub other_build_dir: Option<PathBuf>,
    /// Where each process gets its working folders; default: `run/` under the helper's cache ([`work_root`]).
    pub work_root: Option<PathBuf>,
    /// Deadline of one call; on expiry the process is killed (ADR-014 section 10).
    pub timeout: Duration,
    /// Reuse of a clean process by the next session (ADR-014 amendment 2026-11-02); `None`: `ALRUNNER_DOTNET_REUSE`
    /// and `ALRUNNER_DOTNET_FRESH` decide, and without them it is on.
    pub reuse: Option<Reuse>,
    /// Called with the simple name of each assembly a type names, before the sidecar first resolves it: fetches it
    /// into a probe folder when it is missing (al-runner issue 6924, `al_deps::service_tier`). `None`: nothing is fetched.
    pub fetch_assembly: Option<AssemblyFetch>,
}

/// See [`SidecarConfig::fetch_assembly`]. An error is reported once per name and the sidecar then says the assembly
/// is missing, as it would without the fetch.
#[derive(Clone)]
pub struct AssemblyFetch(pub Arc<FetchFn>);

/// The function of an [`AssemblyFetch`]: the simple name of an assembly in, why it could not be fetched out.
pub type FetchFn = dyn Fn(&str) -> Result<(), String> + Send + Sync;

impl std::fmt::Debug for AssemblyFetch {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("AssemblyFetch")
    }
}

impl Default for SidecarConfig {
    fn default() -> Self {
        SidecarConfig {
            dotnet: None,
            sidecar: None,
            source_root: None,
            cache_dir: None,
            assembly_dirs: Vec::new(),
            allow_roll_forward: false,
            bc_major: None,
            service_runtime: None,
            other_build_dir: None,
            work_root: None,
            timeout: Duration::from_secs(60),
            reuse: None,
            fetch_assembly: None,
        }
    }
}

/// What `availability` found out, once.
#[derive(Debug, Clone)]
pub(crate) struct Resolved {
    dotnet: PathBuf,
    sidecar: PathBuf,
    /// The `Microsoft.NETCore.App` versions `dotnet` reported.
    versions: Vec<String>,
    /// The one of them the sidecar runs on (`--fx-version`).
    pub(crate) runtime: crate::dotnet_runtime::RuntimeChoice,
    /// The folders the sidecar probes (`dotnet_runtime::probe_folders`).
    pub(crate) assembly_dirs: Vec<PathBuf>,
    /// What the runtime was chosen for, for its flag at each call (`dotnet_runtime::Need::mark`).
    need: crate::dotnet_runtime::Need,
}

/// What the sidecars of one host cost, so start-up is reported apart from the calls
/// (`--timings`, the perf budget). `start_*` is the time from spawning the process to its
/// answer to `hello` (and the assembly probe), measured per process.
#[derive(Debug, Clone, Copy, Default)]
pub struct SidecarStats {
    /// Processes that started and answered `hello`: one per session that made a call, and the
    /// standbys (see [`SidecarHost::prewarm`]).
    pub started: usize,
    pub start_total: Duration,
    pub start_max: Duration,
    /// Finding `dotnet` and the sidecar, once per host (it runs `dotnet --list-runtimes`, and
    /// builds the sidecar the first time).
    pub find_total: Duration,
    /// Sessions that were given a standby process instead of starting their own.
    pub from_standby: usize,
    /// How long sessions waited for their process: the start-up share of their wall time. A
    /// standby that was ready makes it zero, however long the start took.
    pub waited_total: Duration,
    /// Requests after the start, and their total time.
    pub calls: usize,
    pub call_total: Duration,
    /// ADR-014 amendment 2026-11-02, with reuse on or counting: sessions that ended with a process that was still
    /// equal to a fresh one (`reset` found nothing dirty), ...
    pub reset_clean: usize,
    /// ... sessions that ended with a process that was not (it is killed), ...
    pub reset_dirty: usize,
    /// ... and sessions that were given such a clean process instead of a new one (reuse on).
    pub reused: usize,
}

/// What `ALRUNNER_DOTNET_REUSE` asks for (ADR-014 amendment 2026-11-02). On unless set otherwise (owner, 2026-11-02);
/// `ALRUNNER_DOTNET_FRESH=1` turns it off whatever else is set.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Reuse {
    /// Today: one process per session, killed at its end.
    Off,
    /// Ask each process to `reset` at the end of its session and count the answers, but kill it as in `Off`.
    Count,
    /// Hand a process that is still clean to the next session.
    On,
}

impl Reuse {
    fn name(self) -> &'static str {
        match self {
            Reuse::Off => "Off",
            Reuse::Count => "Count",
            Reuse::On => "On",
        }
    }
}

impl Reuse {
    pub fn from_env(env: &dyn Fn(&str) -> Option<String>) -> Reuse {
        if env("ALRUNNER_DOTNET_FRESH").is_some_and(|v| v == "1") {
            return Reuse::Off;
        }
        match env("ALRUNNER_DOTNET_REUSE").as_deref() {
            Some("0") => Reuse::Off,
            Some("count") => Reuse::Count,
            _ => Reuse::On,
        }
    }
}

/// How many standby sidecars a run that has the Microsoft apps keeps ready (`prewarm`). The
/// corpus has two test codeunits that call .NET; two is enough for the sessions that start
/// together, and a taken one is replaced while the next codeunit runs.
pub const STANDBY_SIDECARS: usize = 2;

/// The `DotNet` set-up for a run whose sidecar starts on this machine. The OS decides here, where the sidecar is
/// started, not in the core (ADR-006). On Windows .NET has GDI+, so every System.Drawing type and member goes to
/// .NET (ADR-027 row 14, amended by the owner 2026-10-29): the policy lifts its `deny-type-off-windows` rules and the
/// registry claims no System.Drawing type. Elsewhere the ADR-044 registry serves its members and the policy refuses
/// the rest with the reason in `policy.txt`. The same flag lifts the `members-off-windows` rules, and with them the
/// checks of `al-vm` `dotnet/zone_rules.rs`: on Windows .NET reads the Windows time zone data BC reads (issue 8012).
pub fn sidecar_config(host: std::sync::Arc<dyn DotNetHost>) -> al_vm::dotnet::DotNetConfig {
    let windows = cfg!(windows);
    al_vm::dotnet::DotNetConfig {
        host,
        registry: std::sync::Arc::new(al_vm::dotnet::registry::Registry::builtin_for(windows)),
        policy: std::sync::Arc::new(al_vm::dotnet::policy::Policy::builtin_for(windows)),
        renderer: std::sync::Arc::new(al_host::render::NoRenderer),
        require_renderer: false,
    }
}

thread_local! {
    /// Start-up time of the sidecars that threads started on this thread since the last
    /// [`take_start_time`]: the test runner reads it after each test codeunit.
    static START_ON_THIS_THREAD: std::cell::Cell<Duration> = const { std::cell::Cell::new(Duration::ZERO) };
}

/// The time sidecar processes started on this thread took since the last call, and resets it.
/// A test codeunit runs on one thread, so this is the start-up share of its wall time.
pub fn take_start_time() -> Duration {
    START_ON_THIS_THREAD.with(|c| c.replace(Duration::ZERO))
}

/// Adds `d` to the start-up time of this thread's codeunit ([`take_start_time`]): the time it waited for a .NET helper
/// process to start (a session sidecar, or the report render process, `report_render`).
pub(crate) fn charge_start(d: Duration) {
    START_ON_THIS_THREAD.with(|c| c.set(c.get() + d));
}

/// What the host, its sessions and its background starts share.
struct Shared {
    cfg: SidecarConfig,
    resolved: OnceLock<Result<Resolved, String>>,
    stats: Mutex<SidecarStats>,
    pool: Pool,
    reuse: Reuse,
    /// Why `reset` found a process dirty, with how often (reported by `shutdown` unless reuse is off).
    dirty_reasons: Mutex<std::collections::BTreeMap<String, usize>>,
    /// The assembly names handed to `cfg.fetch_assembly` so far (lower case).
    fetched: Mutex<std::collections::HashSet<String>>,
}

impl Shared {
    /// Hands the assembly of `ty` to `cfg.fetch_assembly`, once per name. A closed generic's inner assemblies are not
    /// followed: the fetch follows an assembly's own references.
    fn fetch_for(&self, ty: &DotNetType) {
        let Some(fetch) = &self.cfg.fetch_assembly else { return };
        let simple = ty.assembly.split(',').next().unwrap_or("").trim();
        if simple.is_empty() || !lock(&self.fetched).insert(simple.to_ascii_lowercase()) {
            return;
        }
        if let Some(warning) = fetch_one(&*fetch.0, simple, self.resolve().as_ref().ok(), &self.cfg.assembly_dirs) {
            eprintln!("{warning}");
        }
    }

    fn fetch_for_target(&self, target: &DotNetTarget) {
        if let DotNetTarget::Static(ty) = target {
            self.fetch_for(ty);
        }
    }

    fn resolve(&self) -> &Result<Resolved, String> {
        self.resolved.get_or_init(|| {
            let began = std::time::Instant::now();
            let r = resolve(&self.cfg);
            lock(&self.stats).find_total = began.elapsed();
            r
        })
    }

    /// `resolve`, charging the time the caller waited (it may be waiting for another thread's
    /// `dotnet --list-runtimes`) to its codeunit as sidecar start-up.
    fn resolve_waiting(&self) -> &Result<Resolved, String> {
        let began = std::time::Instant::now();
        let r = self.resolve();
        self.waited(began.elapsed());
        r
    }

    fn waited(&self, w: Duration) {
        lock(&self.stats).waited_total += w;
        charge_start(w);
    }
}

/// The default probe folder (ADR-014 section 3, step 2): the service-tier folder of the platform
/// artifact in `sandbox` (`~/.bcartifacts.cache/sandbox`) for the BC `major` in use.
/// A named `build` (the chosen build) takes only its own folder: when it is not extracted, `None`, and the run fetches
/// that build's own assemblies (alrunner-cli `service_tier`), whose runtime configuration names the .NET major the sidecar
/// runs on. Builds of one BC major can name different .NET majors (`al_version::MEASURED_SERVICE_RUNTIMES`), so another
/// build's folder is not the named build's default: the sidecar probes it last, only on the same .NET major
/// (`dotnet_runtime::probe_folders`), and the report renderer never ([`renderer_probe_dirs`]). Without a build, the newest
/// build of that major.
/// The folder is `<build>/platform/ServiceTier/PFiles64/Microsoft Dynamics NAV/<NNN>/Service`,
/// where `<NNN>` is derived from what is on disk (270, 280, 290), never fixed. `None` when the
/// artifact is not extracted locally. Only the top level is searched, as BC does.
pub fn default_probe_dir(sandbox: &Path, build: Option<&str>, major: u32) -> Option<PathBuf> {
    if let Some(b) = build {
        return own_build_probe_dir(sandbox, b);
    }
    let mut builds: Vec<(Vec<u64>, PathBuf)> = std::fs::read_dir(sandbox)
        .ok()?
        .filter_map(|e| e.ok())
        .filter_map(|e| {
            let name = e.file_name().to_string_lossy().into_owned();
            let parts: Vec<u64> = name.split('.').map(|p| p.parse().ok()).collect::<Option<_>>()?;
            (parts.first().copied() == Some(u64::from(major))).then_some((parts, e.path()))
        })
        .collect();
    builds.sort();
    builds.iter().rev().find_map(|(_, p)| service_folder(p))
}

/// The service-tier folder of build `build` itself in `sandbox`, when that build is extracted there ([`default_probe_dir`]
/// for a named build).
pub fn own_build_probe_dir(sandbox: &Path, build: &str) -> Option<PathBuf> {
    if build.contains(['/', '\\']) {
        return None;
    }
    service_folder(&sandbox.join(build))
}

/// The service folder of the extracted build in `build_dir`, `<NNN>` taken from what is on disk.
fn service_folder(build_dir: &Path) -> Option<PathBuf> {
    let nav = build_dir.join("platform/ServiceTier/PFiles64/Microsoft Dynamics NAV");
    let mut found: Vec<(u32, PathBuf)> = std::fs::read_dir(nav)
        .ok()?
        .filter_map(|e| e.ok())
        .filter_map(|e| {
            let n: u32 = e.file_name().to_string_lossy().parse().ok()?;
            let svc = e.path().join("Service");
            svc.is_dir().then_some((n, svc))
        })
        .collect();
    found.sort();
    found.pop().map(|(_, p)| p)
}

/// The folders the report renderer loads BC's merger and converter from (ADR-040 amendment 2026-11-15): the user's
/// folders, then the extracted folder of the chosen `build` itself, never another build of the major (the rule of
/// [`default_probe_dir`] for a named build). The flag says whether
/// the renderer must fetch the sets of `build` (no extracted folder of it).
pub fn renderer_probe_dirs(user: &[PathBuf], sandbox: Option<&Path>, build: Option<&str>) -> (Vec<PathBuf>, bool) {
    let own = sandbox.zip(build).and_then(|(s, b)| own_build_probe_dir(s, b));
    let fetch = own.is_none();
    let mut dirs = user.to_vec();
    if let Some(d) = own
        && !dirs.contains(&d)
    {
        dirs.push(d);
    }
    (dirs, fetch)
}

/// The probe folders as the sidecar takes them. A service-tier folder is followed by its `Add-ins` folder, searched
/// recursively, when there is one (ADR-014 section 3, step 1): BC's own add-ins, such as the QR code provider in
/// `Add-ins/ElectronicInvoice`, load from there. The top level comes first, so it wins for a name in both.
pub(crate) fn wire_probe_dirs(dirs: &[PathBuf]) -> Vec<Value> {
    let mut out = Vec::new();
    for d in dirs {
        let abs = |p: &Path| {
            std::path::absolute(p)
                .unwrap_or_else(|_| p.to_path_buf())
                .to_string_lossy()
                .into_owned()
        };
        out.push(json!({"path": abs(d), "recursive": false}));
        for name in ["Add-ins", "Add-Ins"] {
            let add_ins = d.join(name);
            if add_ins.is_dir() {
                out.push(json!({"path": abs(&add_ins), "recursive": true}));
                break;
            }
        }
    }
    out
}

/// The probe folders of a run: the user's `--dotnet-assembly-dir` folders first, then the default
/// service-tier folder (see [`default_probe_dir`]), then `fetched`, the folder al-runner fetches service-tier
/// assemblies into from the platform artifact (`al_deps::service_tier`, al-runner issue 6924), each unless it is
/// already listed. `fetched` is listed even before it exists: the fetch fills it during the run.
pub fn probe_dirs(
    user: &[PathBuf],
    sandbox: Option<&Path>,
    build: Option<&str>,
    major: u32,
    fetched: Option<&Path>,
) -> Vec<PathBuf> {
    let mut dirs = user.to_vec();
    let default = sandbox.and_then(|s| default_probe_dir(s, build, major));
    for d in default.into_iter().chain(fetched.map(Path::to_path_buf)) {
        if !dirs.contains(&d) {
            dirs.push(d);
        }
    }
    dirs
}

/// Hands `simple` to `fetch` and returns the warning for a failed fetch (`resolved`: the sidecar's runtime and probe
/// folders, when found; else `cfg_dirs`). The fetch is made even when the runtime ships an assembly of that name: the
/// runtime's copy can be older than BC's (BC 28.1 on .NET 8 ships `System.Text.Json` 10.0.0.0, the runtime 8.0.0.0).
/// A failed fetch of such a name is no warning.
fn fetch_one(fetch: &FetchFn, simple: &str, resolved: Option<&Resolved>, cfg_dirs: &[PathBuf]) -> Option<String> {
    let why = fetch(simple).err()?;
    if resolved.is_some_and(|r| runtime_ships(&r.dotnet, &r.runtime.version, simple)) {
        return None;
    }
    fetch_warning(simple, &why, resolved.map_or(cfg_dirs, |r| &r.assembly_dirs))
}

/// The warning for an assembly `simple` the fetch could not bring (`why`), when no probe folder of `dirs` holds it
/// either (the sidecar will then say it is missing).
pub(crate) fn fetch_warning(simple: &str, why: &str, dirs: &[PathBuf]) -> Option<String> {
    (!dirs.iter().any(|d| holds_assembly(d, simple)))
        .then(|| format!("warning: DotNet assembly {simple} was not fetched from the BC artifacts: {why}"))
}

/// Whether the `Microsoft.NETCore.App` `version` next to `dotnet` (`shared/Microsoft.NETCore.App/<version>`) ships the
/// assembly `simple` (such as `netstandard`): a failed fetch of it is then no warning, as the sidecar has the runtime's
/// copy. That copy can be older than the one BC ships, so it never stands in for the fetch ([`fetch_one`]).
pub(crate) fn runtime_ships(dotnet: &Path, version: &str, simple: &str) -> bool {
    let real = std::fs::canonicalize(dotnet).unwrap_or_else(|_| dotnet.to_path_buf());
    real.parent()
        .is_some_and(|root| holds_assembly(&root.join("shared").join("Microsoft.NETCore.App").join(version), simple))
}

/// Whether `dir`'s top level has `<assembly>.dll` or `.exe`, as the sidecar would find it.
pub fn holds_assembly(dir: &Path, assembly: &str) -> bool {
    ["dll", "exe"]
        .iter()
        .any(|ext| dir.join(format!("{assembly}.{ext}")).is_file())
}

fn lock<T>(m: &Mutex<T>) -> std::sync::MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// A started process nobody has used. One session takes it whole, so static .NET state never
/// leaks between sessions (ADR-014 section 6).
struct Standby {
    proc: Proc,
    next_id: u64,
    /// Left clean by an earlier session (`give_back`), not started for the pool.
    reused: bool,
}

#[derive(Default)]
struct PoolState {
    ready: Vec<Standby>,
    /// Standbys being started in the background.
    starting: usize,
    /// How many to keep ready or starting. A taken one is replaced.
    target: usize,
    /// The target the first session that starts a process of its own sets (`prewarm_on_first_use`).
    on_first_use: usize,
    /// Sessions waiting in [`Pool::take`] for a standby that is starting.
    waiting: usize,
    closed: bool,
}

#[derive(Default)]
struct Pool {
    state: Mutex<PoolState>,
    changed: std::sync::Condvar,
}

impl Pool {
    /// Counts the standbys the caller must start now to reach the target.
    fn reserve(&self) -> usize {
        let mut st = lock(&self.state);
        if st.closed {
            return 0;
        }
        let need = st.target.saturating_sub(st.ready.len() + st.starting);
        st.starting += need;
        need
    }

    /// A process a finished session left clean (`reset`): the next session that needs one takes it. At most a few are
    /// kept; a process beyond that is dropped (killed).
    fn give_back(&self, s: Standby) {
        let mut st = lock(&self.state);
        if !st.closed && st.ready.len() < 8 {
            st.ready.push(s);
            self.changed.notify_all();
        }
    }

    /// A background start ended. A failed one stops the pool: the session that needs a process
    /// starts its own and reports the real reason.
    fn deposit(&self, started: Result<Standby, String>) {
        let mut st = lock(&self.state);
        st.starting -= 1;
        match started {
            Ok(s) if !st.closed => st.ready.push(s),
            Ok(_) => {}
            Err(_) => st.target = 0,
        }
        self.changed.notify_all();
    }

    /// A ready standby, or one that is starting (waited for at most `within`), or `None`.
    /// A session waits only for a start no other session already waits for: with more sessions than starts in flight,
    /// the others start their own process at once. Waiting in line made the starts run as many at a time as the
    /// pool's target (two), and each codeunit then waited for the starts of the codeunits before it (al-runner issue
    /// 5912: about 0.6 s per codeunit on 32 threads, 0.03 s on one).
    fn take(&self, within: Duration) -> Option<Standby> {
        let until = std::time::Instant::now() + within;
        let mut st = lock(&self.state);
        loop {
            if let Some(s) = st.ready.pop() {
                return Some(s);
            }
            let left = until.checked_duration_since(std::time::Instant::now())?;
            if st.starting <= st.waiting {
                return None;
            }
            st.waiting += 1;
            st = self.changed.wait_timeout(st, left).unwrap_or_else(|e| e.into_inner()).0;
            st.waiting -= 1;
        }
    }

    fn close(&self) {
        let ready = {
            let mut st = lock(&self.state);
            st.closed = true;
            st.target = 0;
            std::mem::take(&mut st.ready)
        };
        self.changed.notify_all();
        drop(ready); // kills the processes and removes their folders
    }
}

/// Starts `n` (already reserved) standby processes, each on its own thread.
fn start_standbys(shared: &Arc<Shared>, n: usize) {
    for _ in 0..n {
        let shared = shared.clone();
        let spawned = std::thread::Builder::new().name("dotnet-standby".into()).spawn({
            let shared = shared.clone();
            move || {
                let started = (|| {
                    shared.resolve().clone()?;
                    let mut s = SidecarSession::new(shared.clone(), shared.resolve().clone());
                    s.start_process()?;
                    let proc = s.proc.take().ok_or("the process is gone")?;
                    Ok(Standby {
                        proc,
                        next_id: s.next_id,
                        reused: false,
                    })
                })();
                shared.pool.deposit(started);
            }
        });
        if spawned.is_err() {
            shared.pool.deposit(Err("no room for another thread".into()));
        }
    }
}

pub struct SidecarHost {
    shared: Arc<Shared>,
}

impl SidecarHost {
    pub fn new(cfg: SidecarConfig) -> SidecarHost {
        let cfg_reuse = cfg.reuse;
        SidecarHost {
            shared: Arc::new(Shared {
                cfg,
                resolved: OnceLock::new(),
                stats: Mutex::new(SidecarStats::default()),
                pool: Pool::default(),
                reuse: cfg_reuse.unwrap_or_else(|| Reuse::from_env(&|k| std::env::var(k).ok())),
                dirty_reasons: Mutex::new(Default::default()),
                fetched: Mutex::new(Default::default()),
            }),
        }
    }

    /// Start-up and call time of every sidecar this host has run so far.
    pub fn stats(&self) -> SidecarStats {
        *lock(&self.shared.stats)
    }

    /// The sidecar this host runs, once it has been found (or built).
    pub fn sidecar_path(&self) -> Option<PathBuf> {
        self.shared.resolve().as_ref().ok().map(|r| r.sidecar.clone())
    }

    /// Starts up to `n` sidecar processes in the background and keeps them waiting, so the first
    /// sessions that make a `DotNet` call find one running instead of paying for the start
    /// (ADR-014 section 6, "warm standby"). Call it at the beginning of a run that is likely to
    /// reach `DotNet`, so the starts overlap the compile. A session takes a standby whole and
    /// alone; the host starts a replacement. Nothing is loaded into a standby, so it cannot be
    /// told from a fresh process. [`SidecarHost::shutdown`] ends the unused ones.
    pub fn prewarm(&self, n: usize) {
        lock(&self.shared.pool.state).target = n;
        let need = self.shared.pool.reserve();
        start_standbys(&self.shared, need);
    }

    /// Like [`prewarm`](Self::prewarm), but nothing starts until a session needs a process: that
    /// session starts its own, and `n` standbys start beside it for the sessions that follow. A run
    /// that never reaches `DotNet` starts no process at all. For a run whose compile is short
    /// (a compile cache hit), where a start ahead has little to overlap.
    pub fn prewarm_on_first_use(&self, n: usize) {
        lock(&self.shared.pool.state).on_first_use = n;
    }

    /// Ends the standby processes nobody used and stops starting new ones. Sessions that call
    /// later start their own process.
    pub fn shutdown(&self) {
        self.shared.pool.close();
        if self.shared.reuse != Reuse::Off {
            let st = self.stats();
            let reasons = lock(&self.shared.dirty_reasons);
            if st.reset_clean + st.reset_dirty > 0 {
                eprintln!(
                    "dotnet sidecar reuse ({}): {} sessions ended clean, {} dirty, {} served by a reused process",
                    self.shared.reuse.name(),
                    st.reset_clean,
                    st.reset_dirty,
                    st.reused
                );
                for (why, n) in reasons.iter() {
                    eprintln!("  dirty: {why} x{n}");
                }
            }
        }
    }
}

impl Drop for SidecarHost {
    fn drop(&mut self) {
        self.shutdown();
    }
}

impl DotNetHost for SidecarHost {
    fn availability(&self) -> Result<(), DotNetUnavailable> {
        match self.shared.resolve_waiting() {
            Ok(_) => Ok(()),
            Err(why) => Err(DotNetUnavailable(why.clone())),
        }
    }

    fn identity(&self) -> Option<String> {
        let r = self.shared.resolve_waiting().as_ref().ok()?;
        let cfg = &self.shared.cfg;
        // The helper's file names its build (the cache folder is keyed by its source); its modification time covers a
        // helper given with `--dotnet-sidecar`.
        let modified = std::fs::metadata(&r.sidecar).and_then(|m| m.modified()).ok()?;
        Some(format!(
            "dotnet {} runtimes {} on {} sidecar {} {:?} roll-forward {} assembly dirs {:?}",
            r.dotnet.display(),
            r.versions.join(","),
            r.runtime.version,
            r.sidecar.display(),
            modified,
            cfg.allow_roll_forward,
            r.assembly_dirs,
        ))
    }

    fn open_session(&self, _cfg: &DotNetSessionConfig) -> Box<dyn DotNetSession> {
        Box::new(SidecarSession::new(
            self.shared.clone(),
            self.shared.resolve_waiting().clone(),
        ))
    }
}

// ---- finding dotnet and the sidecar -------------------------------------------------------

fn usual_dotnet_dirs() -> Vec<PathBuf> {
    let mut v = vec![
        PathBuf::from("/usr/share/dotnet"),
        PathBuf::from("/usr/lib/dotnet"),
        PathBuf::from("/usr/local/share/dotnet"),
        PathBuf::from("/usr/local/lib/dotnet"),
        PathBuf::from("/opt/dotnet"),
    ];
    if let Ok(home) = std::env::var("HOME") {
        v.push(Path::new(&home).join(".dotnet"));
    }
    v
}

fn locate_dotnet() -> Option<PathBuf> {
    let exe = if cfg!(windows) { "dotnet.exe" } else { "dotnet" };
    if let Ok(root) = std::env::var("DOTNET_ROOT") {
        let p = Path::new(&root).join(exe);
        if p.is_file() {
            return Some(p);
        }
    }
    if let Ok(path) = std::env::var("PATH") {
        for d in std::env::split_paths(&path) {
            let p = d.join(exe);
            if p.is_file() {
                return Some(p);
            }
        }
    }
    usual_dotnet_dirs()
        .into_iter()
        .map(|d| d.join(exe))
        .find(|p| p.is_file())
}

/// `Microsoft.NETCore.App` versions `dotnet --list-runtimes` reports.
fn runtimes(dotnet: &Path) -> Vec<String> {
    let Ok(out) = Command::new(dotnet).arg("--list-runtimes").output() else {
        return Vec::new();
    };
    String::from_utf8_lossy(&out.stdout)
        .lines()
        .filter_map(|l| {
            let mut it = l.split_whitespace();
            (it.next() == Some("Microsoft.NETCore.App")).then(|| it.next().map(str::to_string))?
        })
        .collect()
}

pub(crate) fn major(v: &str) -> Option<u32> {
    v.split('.').next()?.parse().ok()
}

pub(crate) fn resolve(cfg: &SidecarConfig) -> Result<Resolved, String> {
    let mut need = crate::dotnet_runtime::need(cfg.service_runtime.as_ref(), cfg.bc_major)?;
    let needed = need.major;
    if let Some(p) = &cfg.dotnet {
        if !p.is_file() {
            return Err(format!(
                "needs the .NET {needed} runtime; 'dotnet' not found ({} does not exist)",
                p.display()
            ));
        }
    }
    // A file read against the runner's folder, as the sidecar's path is (`find_sidecar`): the helper's program and its
    // `DOTNET_ROOT` must not be relative, whether the path was given or found through `DOTNET_ROOT` or `PATH`.
    let found = cfg.dotnet.clone().or_else(locate_dotnet);
    let Some(dotnet) = found.map(al_deps::cache::from_start_dir) else {
        return Err(format!(
            "needs the .NET {needed} runtime; 'dotnet' not found (looked in DOTNET_ROOT, PATH, /usr/share/dotnet, /usr/lib/dotnet, ~/.dotnet)"
        ));
    };
    let versions = runtimes(&dotnet);
    let runtime = crate::dotnet_runtime::pick_runtime(&versions, &need, cfg.allow_roll_forward)?;
    if runtime.rolled_forward {
        eprintln!(
            "warning: running the .NET sidecar on {} instead of {needed}.x (--dotnet-allow-roll-forward); BCL behaviour can differ",
            runtime.version
        );
    }
    let sidecar = find_sidecar(cfg, &dotnet)?;
    Ok(Resolved {
        dotnet,
        sidecar,
        versions,
        runtime,
        assembly_dirs: crate::dotnet_runtime::probe_folders(
            &cfg.assembly_dirs,
            cfg.other_build_dir.as_deref(),
            &mut need,
        ),
        need,
    })
}

/// The sidecar's source files, built into this binary, so a copied or installed `al-runner` can
/// find or build its helper without the repository (the cache is keyed by the same hash as the
/// repository's own build). A test keeps the list equal to the folder.
const EMBEDDED: &[(&str, &str)] = &[
    (
        "AlDotNetSidecar.csproj",
        include_str!("../../../tools/dotnet-sidecar/AlDotNetSidecar.csproj"),
    ),
    ("Dispatch.cs", include_str!("../../../tools/dotnet-sidecar/Dispatch.cs")),
    ("Marshal.cs", include_str!("../../../tools/dotnet-sidecar/Marshal.cs")),
    ("Program.cs", include_str!("../../../tools/dotnet-sidecar/Program.cs")),
    (
        "RegionCulture.cs",
        include_str!("../../../tools/dotnet-sidecar/RegionCulture.cs"),
    ),
    ("Render.cs", include_str!("../../../tools/dotnet-sidecar/Render.cs")),
    ("Resolver.cs", include_str!("../../../tools/dotnet-sidecar/Resolver.cs")),
    ("Reuse.cs", include_str!("../../../tools/dotnet-sidecar/Reuse.cs")),
    ("global.json", include_str!("../../../tools/dotnet-sidecar/global.json")),
];

/// FNV-1a over file names and contents, in the order given: a stable cache key.
fn hash_files<'a>(files: impl IntoIterator<Item = (&'a str, &'a [u8])>) -> u64 {
    let mut h: u64 = 0xcbf2_9ce4_8422_2325;
    for (name, bytes) in files {
        for b in name.bytes().chain(bytes.iter().copied()) {
            h ^= u64::from(b);
            h = h.wrapping_mul(0x0100_0000_01b3);
        }
    }
    h
}

/// FNV-1a over the sidecar's source files in `dir`: a stable cache key.
fn source_hash(dir: &Path) -> Option<u64> {
    let mut files: Vec<PathBuf> = std::fs::read_dir(dir)
        .ok()?
        .filter_map(|e| e.ok().map(|e| e.path()))
        .filter(|p| {
            p.extension().is_some_and(|x| x == "cs" || x == "csproj")
                || p.file_name().is_some_and(|n| n == "global.json")
        })
        .collect();
    files.sort();
    let mut read = Vec::new();
    for f in files {
        read.push((f.file_name()?.to_string_lossy().into_owned(), std::fs::read(&f).ok()?));
    }
    Some(hash_files(read.iter().map(|(n, b)| (n.as_str(), b.as_slice()))))
}

/// The hash of the sources built into this binary.
fn embedded_hash() -> u64 {
    hash_files(EMBEDDED.iter().map(|(n, c)| (*n, c.as_bytes())))
}

/// Where a built sidecar is cached, first match wins (issue 5747):
/// 1. the cache root the user chose for the apps (`--cache-dir`, `ALRUNNER_CACHE`, ...,
///    [`al_deps::cache::chosen_cache_root`]), plus `dotnet-sidecar`;
/// 2. `$XDG_CACHE_HOME/al-runtime-rs/dotnet-sidecar`, else `~/.cache/al-runtime-rs/dotnet-sidecar` (the folder
///    Linux and macOS have always used, kept so a helper built there is reused);
/// 3. the default app cache root plus `dotnet-sidecar` ([`al_deps::cache::default_cache_root`]): on Windows, which sets
///    neither variable, `%USERPROFILE%\.cache\al-runtime\dotnet-sidecar`.
///
/// `None` when no folder can be found: the caller says which variable to set ([`no_cache_message`]).
pub fn sidecar_cache_dir(flag: Option<&Path>, env: &dyn Fn(&str) -> Option<String>) -> Option<PathBuf> {
    const SUB: &str = "dotnet-sidecar";
    if let Some(root) = al_deps::cache::chosen_cache_root(flag, env) {
        return Some(root.join(SUB));
    }
    let var = |k: &str| env(k).filter(|v| !v.trim().is_empty());
    let xdg = var("XDG_CACHE_HOME").map(PathBuf::from);
    xdg.or_else(|| var("HOME").map(|h| Path::new(&h).join(".cache")))
        .map(|base| al_deps::cache::from_start_dir(base.join("al-runtime-rs").join(SUB)))
        .or_else(|| al_deps::cache::default_cache_root(env).map(|r| r.join(SUB)))
}

/// The error when [`sidecar_cache_dir`] finds no folder to build the helper in.
fn no_cache_message() -> String {
    format!(
        "{NOT_BUILT} (no cache folder to build it in: none of HOME, XDG_CACHE_HOME or USERPROFILE is set; \
         set ALRUNNER_CACHE or pass --cache-dir)"
    )
}

/// Where each process gets its working folders (`cwd`, `home`, `tmp`; removed with the process): `work_root` when
/// set, else `run/` under the helper's cache (`cache_dir`, else `env_cache`, the cache the environment names), else
/// the system temporary folder. Issue 6954: the process's temporary folder belongs to the run, not to the machine.
fn work_root(cfg: &SidecarConfig, env_cache: Option<PathBuf>) -> PathBuf {
    if let Some(w) = &cfg.work_root {
        return w.clone();
    }
    cfg.cache_dir
        .clone()
        .or(env_cache)
        .map(|c| c.join("run"))
        .unwrap_or_else(std::env::temp_dir)
}

/// [`sidecar_cache_dir`] over the process environment.
pub fn sidecar_cache_dir_from_env(flag: Option<&Path>) -> Option<PathBuf> {
    sidecar_cache_dir(flag, &|k| std::env::var(k).ok())
}

const NOT_BUILT: &str = "sidecar not built; run 'dotnet publish tools/dotnet-sidecar -c Release -o <dir> --disable-build-servers' and pass --dotnet-sidecar <dir>/AlDotNetSidecar.dll";

/// ADR-014 section 10, lookup order: the flag or `ALRT_DOTNET_SIDECAR`; `dotnet-sidecar/` next to
/// this binary; a cache keyed by the source hash, built there once when the .NET SDK is present.
fn find_sidecar(cfg: &SidecarConfig, dotnet: &Path) -> Result<PathBuf, String> {
    let from_env = std::env::var("ALRT_DOTNET_SIDECAR").ok().map(PathBuf::from);
    if let Some(p) = cfg.sidecar.clone().or(from_env) {
        // The process starts in a working folder of its own (`current_dir` below): a relative path is read against the
        // folder the runner was started in.
        let p = al_deps::cache::from_start_dir(p);
        return if p.is_file() {
            Ok(p)
        } else {
            Err(format!("sidecar not built; {} does not exist", p.display()))
        };
    }
    if let Some(p) = std::env::current_exe()
        .ok()
        .and_then(|e| e.parent().map(|d| d.join("dotnet-sidecar/AlDotNetSidecar.dll")))
        .filter(|p| p.is_file())
    {
        return Ok(p);
    }
    // The repository's sources when this binary was built inside one (they may be newer than the
    // binary while developing); otherwise the copy built into the binary.
    let src = cfg
        .source_root
        .as_ref()
        .map(|r| r.join("tools/dotnet-sidecar"))
        .filter(|s| s.join("AlDotNetSidecar.csproj").is_file());
    let hash = match &src {
        Some(dir) => source_hash(dir),
        None => Some(embedded_hash()),
    };
    let Some(hash) = hash else {
        return Err(NOT_BUILT.into());
    };
    let Some(cache) = cfg.cache_dir.clone().or_else(|| sidecar_cache_dir_from_env(None)) else {
        return Err(no_cache_message());
    };
    let dir = cache.join(format!("{hash:016x}"));
    let dll = dir.join("AlDotNetSidecar.dll");
    if dll.is_file() {
        return Ok(dll);
    }
    // One build at a time in this process; another process may build too, see the rename below.
    static BUILD: Mutex<()> = Mutex::new(());
    let _building = BUILD.lock().unwrap_or_else(|e| e.into_inner());
    if dll.is_file() {
        return Ok(dll);
    }
    let sdks = Command::new(dotnet)
        .arg("--list-sdks")
        .output()
        .map(|o| String::from_utf8_lossy(&o.stdout).into_owned())
        .unwrap_or_default();
    if !can_build_sidecar(&sdks) {
        return Err(format!("{NOT_BUILT} (no .NET SDK 8 or newer found to build it)"));
    }
    eprintln!("building the .NET sidecar into {} (once)", dir.display());
    let tmp = cache.join(format!(".build-{hash:016x}-{}", std::process::id()));
    let src = match src {
        Some(dir) => dir,
        None => {
            // Write the built-in sources next to the build, then build from them.
            let dir = cache.join(format!(".src-{hash:016x}-{}", std::process::id()));
            std::fs::create_dir_all(&dir).map_err(|e| format!("{NOT_BUILT} (cannot write {}: {e})", dir.display()))?;
            for (name, content) in EMBEDDED {
                std::fs::write(dir.join(name), content)
                    .map_err(|e| format!("{NOT_BUILT} (cannot write {}: {e})", dir.join(name).display()))?;
            }
            dir
        }
    };
    let built_from_embedded = src
        .file_name()
        .is_some_and(|n| n.to_string_lossy().starts_with(".src-"));
    // ReadyToRun first (the csproj's `AlReadyToRun`): its packs come from NuGet, so where they cannot be had (offline)
    // the plain publish builds the same helper, only JIT-compiled.
    let out = publish(dotnet, &src, &tmp, true)
        .and_then(|o| {
            if o.status.success() && tmp.join("AlDotNetSidecar.dll").is_file() {
                return Ok(o);
            }
            let _ = std::fs::remove_dir_all(&tmp);
            publish(dotnet, &src, &tmp, false)
        })
        .map_err(|e| format!("{NOT_BUILT} (dotnet publish failed to start: {e})"));
    if built_from_embedded {
        let _ = std::fs::remove_dir_all(&src);
    }
    let out = out?;
    if !out.status.success() || !tmp.join("AlDotNetSidecar.dll").is_file() {
        let _ = std::fs::remove_dir_all(&tmp);
        let tail: String = String::from_utf8_lossy(&out.stdout)
            .lines()
            .rev()
            .take(3)
            .collect::<Vec<_>>()
            .join(" | ");
        return Err(format!("{NOT_BUILT} (dotnet publish failed: {tail})"));
    }
    // Another process may have finished first; its copy is as good.
    if std::fs::rename(&tmp, &dir).is_err() {
        let _ = std::fs::remove_dir_all(&tmp);
    }
    if dll.is_file() {
        Ok(dll)
    } else {
        Err(format!("{NOT_BUILT} (could not move the build into {})", dir.display()))
    }
}

/// Whether `dotnet --list-sdks` lists an SDK that builds the sidecar: it targets net8.0, which SDK 8 and every newer major
/// builds (`global.json` takes SDK 8 when it is installed and rolls forward to a newer major when not; al-runner issue 8081).
fn can_build_sidecar(list_sdks: &str) -> bool {
    /// The oldest .NET SDK that builds the net8.0 target.
    const OLDEST_SDK: u32 = 8;
    list_sdks.lines().any(|l| {
        l.trim_start()
            .split('.')
            .next()
            .and_then(|first| first.parse::<u32>().ok())
            .is_some_and(|sdk| sdk >= OLDEST_SDK)
    })
}

/// `dotnet publish` of the sidecar's sources `src` into `out`, ReadyToRun when `ready_to_run`.
fn publish(dotnet: &Path, src: &Path, out: &Path, ready_to_run: bool) -> std::io::Result<std::process::Output> {
    Command::new(dotnet)
        .arg("publish")
        .arg(src)
        .args(["-c", "Release", "-o"])
        .arg(out)
        // No build servers: a VBCSCompiler left running for minutes inherits our open file
        // descriptors (pipes, locks) and keeps whoever waits on them waiting.
        .args(["--disable-build-servers", "-p:UseSharedCompilation=false"])
        .arg(format!("-p:AlReadyToRun={ready_to_run}"))
        .env("DOTNET_NOLOGO", "1")
        .env("DOTNET_CLI_TELEMETRY_OPTOUT", "1")
        .output()
}

/// Starts the helper in `r` with `args`, in a cleared environment and a working folder `folder` of its own under the
/// work root (ADR-014 section 9). Used by the session sidecar and by the render process (`crate::report_render`).
pub(crate) fn spawn_helper(cfg: &SidecarConfig, r: &Resolved, folder: &str, args: &[&str]) -> Result<Proc, String> {
    let env_cache = (cfg.work_root.is_none() && cfg.cache_dir.is_none()).then(|| sidecar_cache_dir_from_env(None));
    let workdir = work_root(cfg, env_cache.flatten()).join(folder);
    let (cwd, home, tmp) = (workdir.join("cwd"), workdir.join("home"), workdir.join("tmp"));
    for d in [&cwd, &home, &tmp] {
        std::fs::create_dir_all(d).map_err(|e| format!("cannot create {}: {e}", d.display()))?;
    }
    // A cleared environment, UTC, an empty working directory (ADR-014 section 9).
    let mut cmd = Command::new(&r.dotnet);
    // The runtime the BC version needs (crate::dotnet_runtime): the sidecar is built for net8.0, and its
    // runtimeconfig alone would keep it on .NET 8 whenever .NET 8 is installed.
    cmd.arg("exec")
        .arg("--fx-version")
        .arg(&r.runtime.version)
        .arg(&r.sidecar)
        .args(args)
        .env_clear();
    for (k, v) in crate::dotnet_env::fixed(&home, &tmp) {
        cmd.env(k, v);
    }
    cmd.current_dir(&cwd)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped());
    // Windows only: the OS variables the .NET runtime needs (crate::dotnet_env).
    for (k, v) in crate::dotnet_env::host_passthrough() {
        cmd.env(k, v);
    }
    if let Some(root) = r.dotnet.parent() {
        cmd.env("DOTNET_ROOT", root);
    }
    let mut child = cmd
        .spawn()
        .map_err(|e| format!("cannot start {}: {e}", r.dotnet.display()))?;
    let stdin = child.stdin.take().expect("piped");
    let mut stdout = child.stdout.take().expect("piped");
    let stderr = child.stderr.take().expect("piped");
    let last_stderr = Arc::new(Mutex::new(String::new()));
    let sink = last_stderr.clone();
    let stderr_thread = std::thread::spawn(move || {
        for line in BufReader::new(stderr).lines().map_while(Result::ok) {
            if !line.trim().is_empty() {
                *sink.lock().unwrap() = line;
            }
        }
    });
    let (tx, rx) = channel();
    std::thread::spawn(move || {
        while let Some(frame) = read_frame(&mut stdout) {
            if tx.send(Some(frame)).is_err() {
                return;
            }
        }
        let _ = tx.send(None);
    });
    Ok(Proc {
        child,
        stdin,
        replies: rx,
        last_stderr,
        stderr_thread: Some(stderr_thread),
        workdir,
    })
}

// ---- one sidecar process per VM session ---------------------------------------------------

impl Drop for Proc {
    fn drop(&mut self) {
        let _ = self.child.kill();
        let _ = self.child.wait();
        let _ = std::fs::remove_dir_all(&self.workdir);
    }
}

pub(crate) struct Proc {
    pub(crate) child: Child,
    pub(crate) stdin: ChildStdin,
    pub(crate) replies: Receiver<Option<Vec<u8>>>,
    pub(crate) last_stderr: Arc<Mutex<String>>,
    /// Drains stderr into `last_stderr`; ends when the process does.
    pub(crate) stderr_thread: Option<std::thread::JoinHandle<()>>,
    /// Holds `cwd` (the working directory, empty), `home` and `tmp`; removed with the session.
    pub(crate) workdir: PathBuf,
}

struct SidecarSession {
    shared: Arc<Shared>,
    resolved: Result<Resolved, String>,
    /// Unique in the process, whichever host starts the process: its working folder is named by it.
    number: u64,
    proc: Option<Proc>,
    /// Why every further call is refused: the process died, timed out or never started.
    dead: Option<String>,
    next_id: u64,
    /// Ids of `release` requests sent without waiting. The sidecar answers in order, so their replies come first and are
    /// dropped by the next request that waits for its own.
    unacked: std::collections::VecDeque<u64>,
    /// The accessor the next request may walk (`DotNetSession::permit_walk`), sent as "walk" and cleared by that request.
    walk: Option<Accessor>,
    /// The region of `DotNetSession::set_region_culture`, and the one the process was told. The next request sends a new one
    /// first, so that no process starts for the culture alone.
    region: Option<String>,
    region_sent: Option<String>,
    /// What the replies said .NET read of a region's formats (`regionUse`), until `take_region_use`.
    region_use: RegionUse,
}

impl Proc {
    /// Writes one request frame (length, then the JSON body).
    pub(crate) fn send(&mut self, req: &Value) -> std::io::Result<()> {
        let body = req.to_string().into_bytes();
        let mut frame = (body.len() as u32).to_le_bytes().to_vec();
        frame.extend_from_slice(&body);
        self.stdin.write_all(&frame)?;
        self.stdin.flush()
    }

    /// How a process that is gone ended: ` (<exit status>; last stderr: <line>)`. Waits for it.
    pub(crate) fn exit_detail(&mut self) -> String {
        let status = self.child.wait().ok().map(|s| s.to_string()).unwrap_or_default();
        // The process is gone, so its stderr is at its end: let the reader take the last line.
        if let Some(t) = self.stderr_thread.take() {
            let _ = t.join();
        }
        let last = lock(&self.last_stderr).clone();
        format!(" ({status}; last stderr: {last})")
    }
}

/// Checks the `hello` answer of a helper started from `r`: the protocol version, and the runtime major it was started on.
/// `mode` is the helper's mode when it was started with one (`render`).
pub(crate) fn check_hello(v: &Value, r: &Resolved, what: &str, mode: Option<&str>) -> Result<(), String> {
    let mode_ok = mode.is_none_or(|m| v["mode"] == m);
    if v["protocol"].as_u64() != Some(PROTOCOL) || v["compatible"] != json!(true) || !mode_ok {
        return Err(match mode {
            Some(m) => format!(
                "protocol mismatch: the {what} speaks version {} in mode {}, the host version {PROTOCOL} in mode {m}",
                v["protocol"], v["mode"]
            ),
            None => format!(
                "protocol mismatch: the {what} speaks version {}, the host version {PROTOCOL}",
                v["protocol"]
            ),
        });
    }
    let chosen = u64::from(major(&r.runtime.version).unwrap_or(r.runtime.needed));
    if v["major"].as_u64() != Some(chosen) {
        return Err(format!(
            "the {what} runs on {}; it was started on Microsoft.NETCore.App {}",
            v["runtime"].as_str().unwrap_or("an unknown runtime"),
            r.runtime.version
        ));
    }
    Ok(())
}

fn read_frame(r: &mut impl Read) -> Option<Vec<u8>> {
    let mut head = [0u8; 4];
    r.read_exact(&mut head).ok()?;
    let mut body = vec![0u8; u32::from_le_bytes(head) as usize];
    r.read_exact(&mut body).ok()?;
    Some(body)
}

impl SidecarSession {
    fn new(shared: Arc<Shared>, resolved: Result<Resolved, String>) -> SidecarSession {
        static PROCESSES: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
        SidecarSession {
            shared,
            resolved,
            number: PROCESSES.fetch_add(1, std::sync::atomic::Ordering::SeqCst) + 1,
            proc: None,
            dead: None,
            next_id: 1,
            unacked: std::collections::VecDeque::new(),
            walk: None,
            region: None,
            region_sent: None,
            region_use: RegionUse::default(),
        }
    }

    /// Gets this session its process: a standby when one is ready or starting, else a new one.
    /// The time this takes is what the session's codeunit waits for (`take_start_time`).
    fn start(&mut self) -> Result<(), String> {
        let began = std::time::Instant::now();
        // A standby that is starting has a head start on a process begun now; wait for it, but
        // not past the deadline a start of our own would get.
        let standby = self
            .shared
            .pool
            .take(self.shared.cfg.timeout.max(Duration::from_secs(30)));
        let result = match standby {
            Some(sb) => {
                self.proc = Some(sb.proc);
                self.next_id = sb.next_id;
                {
                    let mut st = lock(&self.shared.stats);
                    if sb.reused {
                        st.reused += 1;
                    } else {
                        st.from_standby += 1;
                    }
                }
                // Keep the pool at its target for the sessions that follow.
                let need = self.shared.pool.reserve();
                start_standbys(&self.shared, need);
                Ok(())
            }
            None => {
                // The first process of a run kept for first use: the standbys start now, beside it.
                let first = {
                    let mut st = lock(&self.shared.pool.state);
                    let n = std::mem::take(&mut st.on_first_use);
                    if n > 0 && st.target == 0 && !st.closed {
                        st.target = n;
                    }
                    n > 0
                };
                if first {
                    let need = self.shared.pool.reserve();
                    start_standbys(&self.shared, need);
                }
                self.start_process()
            }
        };
        self.shared.waited(began.elapsed());
        result
    }

    /// Spawns the process and checks its `hello`.
    fn start_process(&mut self) -> Result<(), String> {
        let began = std::time::Instant::now();
        let r = self.resolved.clone()?;
        let folder = format!("al-runtime-dotnet-{}-{}", std::process::id(), self.number);
        self.proc = Some(spawn_helper(&self.shared.cfg, &r, &folder, &[])?);
        // The first message checks the protocol version and the runtime.
        // Starting a process is not a call: it gets at least 30 s however short the call deadline.
        let start_deadline = self.shared.cfg.timeout.max(Duration::from_secs(30));
        let hello = self
            .raw_request_within(json!({"op":"hello","protocol":PROTOCOL}), start_deadline)
            .map_err(|f| match f {
                DotNetFailure::Refused(s) => s,
                DotNetFailure::Exception(e) => e.to_string(),
            })?;
        check_hello(&hello["value"], &r, "sidecar", None)?;
        // Where assemblies other than the standard library come from (ADR-014 section 3).
        if !r.assembly_dirs.is_empty() {
            let dirs = wire_probe_dirs(&r.assembly_dirs);
            self.raw_request(json!({"op":"probe","dirs":dirs}))
                .map_err(|f| f.to_string())?;
        }
        let took = began.elapsed();
        let mut st = lock(&self.shared.stats);
        st.started += 1;
        st.start_total += took;
        st.start_max = st.start_max.max(took);
        Ok(())
    }

    /// Sends one request and returns the whole reply object, or the refusal or exception.
    fn raw_request(&mut self, req: Value) -> Result<Value, DotNetFailure> {
        let timeout = self.shared.cfg.timeout;
        self.raw_request_within(req, timeout)
    }

    fn raw_request_within(&mut self, mut req: Value, timeout: Duration) -> Result<Value, DotNetFailure> {
        let id = self.next_id;
        self.next_id += 1;
        req["id"] = json!(id);
        let p = self.proc.as_mut().expect("started");
        if p.send(&req).is_err() {
            return Err(self.died("the pipe to the sidecar is closed"));
        }
        let p = self.proc.as_mut().expect("started");
        let mut answer = p.replies.recv_timeout(timeout);
        // The replies to releases sent without waiting come first, in order: drop them.
        while let Ok(Some(bytes)) = &answer {
            let Some(front) = self.unacked.front().copied() else {
                break;
            };
            let is_front = serde_json::from_slice::<Value>(bytes).is_ok_and(|v| v["id"] == json!(front));
            if !is_front {
                break;
            }
            self.unacked.pop_front();
            let p = self.proc.as_mut().expect("started");
            answer = p.replies.recv_timeout(timeout);
        }
        match answer {
            Ok(Some(bytes)) => {
                let v: Value = serde_json::from_slice(&bytes)
                    .map_err(|e| DotNetFailure::Refused(format!("the sidecar wrote invalid JSON: {e}")))?;
                if v["id"] != json!(id) {
                    return Err(DotNetFailure::Refused(format!(
                        "the sidecar answered out of order (expected {id}, got {})",
                        v["id"]
                    )));
                }
                if let Some(read) = v["regionUse"].as_str() {
                    self.region_use.dates |= read.contains('d');
                    self.region_use.numbers |= read.contains('n');
                }
                if v["ok"] == json!(true) {
                    return Ok(v);
                }
                if v["kind"] == "exception" {
                    return Err(DotNetFailure::Exception(al_host::dotnet::DotNetException {
                        clr_type: v["type"].as_str().unwrap_or("").to_string(),
                        message: v["message"].as_str().unwrap_or("").to_string(),
                        inner: v["inner"]
                            .as_array()
                            .map(|a| {
                                a.iter()
                                    .map(|e| {
                                        (
                                            e[0].as_str().unwrap_or("").to_string(),
                                            e[1].as_str().unwrap_or("").to_string(),
                                        )
                                    })
                                    .collect()
                            })
                            .unwrap_or_default(),
                        bound: v["bound"].as_str().unwrap_or("").to_string(),
                        folded: v["folded"].as_bool().unwrap_or(false),
                        walked: v["walked"].as_str().and_then(Accessor::from_tag),
                    }));
                }
                Err(DotNetFailure::Refused(
                    v["reason"].as_str().unwrap_or("refused by the sidecar").to_string(),
                ))
            }
            Ok(None) | Err(RecvTimeoutError::Disconnected) => Err(self.died("the sidecar process ended")),
            Err(RecvTimeoutError::Timeout) => {
                let why = format!(
                    "the call timed out after {} s; the sidecar was killed",
                    timeout.as_secs()
                );
                self.kill();
                self.dead = Some(why.clone());
                Err(DotNetFailure::Refused(why))
            }
        }
    }

    /// Asks the process to `reset` and counts the answer. True when it is still equal to a fresh one. Any failure of the
    /// request counts as dirty (the process is not reused).
    fn reset_is_clean(&mut self) -> bool {
        let answer = self.raw_request(json!({"op":"reset"}));
        let mut st = lock(&self.shared.stats);
        match answer {
            Ok(v) if v["value"]["reusable"] == json!(true) => {
                st.reset_clean += 1;
                true
            }
            Ok(v) => {
                st.reset_dirty += 1;
                let mut reasons = lock(&self.shared.dirty_reasons);
                for r in v["value"]["dirty"].as_array().into_iter().flatten() {
                    // The type or assembly name after the colon is kept: the report says what to allow-list.
                    *reasons.entry(r.as_str().unwrap_or("?").to_string()).or_default() += 1;
                }
                false
            }
            Err(_) => {
                st.reset_dirty += 1;
                *lock(&self.shared.dirty_reasons)
                    .entry("reset failed".into())
                    .or_default() += 1;
                false
            }
        }
    }

    fn kill(&mut self) {
        if let Some(mut p) = self.proc.take() {
            let _ = p.child.kill();
            let _ = p.child.wait();
            let _ = std::fs::remove_dir_all(&p.workdir);
        }
    }

    /// The process is gone: say how, once, and refuse everything after.
    fn died(&mut self, what: &str) -> DotNetFailure {
        let mut detail = String::new();
        if let Some(mut p) = self.proc.take() {
            detail = p.exit_detail();
            let _ = std::fs::remove_dir_all(&p.workdir);
        }
        let why = format!("{what}{detail}");
        self.dead = Some(why.clone());
        DotNetFailure::Refused(why)
    }

    fn request(&mut self, mut req: Value) -> Result<Value, DotNetFailure> {
        if let Some(a) = self.walk.take() {
            req["walk"] = a.tag().into();
        }
        if let Some(why) = &self.dead {
            return Err(DotNetFailure::Refused(why.clone()));
        }
        if self.proc.is_none() {
            if let Err(why) = self.start() {
                self.kill();
                self.dead = Some(why.clone());
                return Err(DotNetFailure::Refused(why));
            }
        }
        if let Ok(r) = &self.resolved {
            r.need.mark();
        }
        if self.region != self.region_sent {
            self.raw_request(json!({"op":"culture","name":self.region}))?;
            self.region_sent = self.region.clone();
        }
        let began = std::time::Instant::now();
        let reply = self.raw_request(req);
        let mut st = lock(&self.shared.stats);
        st.calls += 1;
        st.call_total += began.elapsed();
        reply
    }
}

impl Drop for SidecarSession {
    fn drop(&mut self) {
        self.kill();
    }
}

fn type_json(t: &DotNetType) -> Value {
    json!({"assembly": t.assembly, "version": t.version, "culture": t.culture, "token": t.public_key_token, "name": t.name})
}

fn target_json(t: &DotNetTarget) -> Value {
    match t {
        DotNetTarget::Static(ty) => json!({"static": type_json(ty)}),
        DotNetTarget::Instance(h) => json!({"handle": h}),
        DotNetTarget::Value(v) => json!({"value": encode(v)}),
    }
}

fn args_json(args: &[DotNetArg]) -> Value {
    Value::Array(
        args.iter()
            .map(|a| json!({"v": encode(&a.value), "ref": a.by_ref}))
            .collect(),
    )
}

fn reply_of(v: Value) -> Result<DotNetReply, DotNetFailure> {
    let bad = |e: String| DotNetFailure::Refused(format!("unreadable reply from the sidecar: {e}"));
    let value = decode(&v["value"]).map_err(bad)?;
    // `folded`: the sidecar bound a member written in another letter case than its .NET name, as BC does for a method,
    // a property get and set and a static member (corpus:"LT R6897 DotNet Member Case", corpus pin 833a01ce). Nothing to mark.
    let mut by_ref = Vec::new();
    if let Some(a) = v["byref"].as_array() {
        for e in a {
            by_ref.push((e[0].as_u64().unwrap_or(0) as usize, decode(&e[1]).map_err(bad)?));
        }
    }
    let s = &v["streams"];
    let mut fx = StreamEffects {
        text_converted_to_guid: v["textAsGuid"].as_bool().unwrap_or(false),
        walked: v["walked"].as_str().and_then(Accessor::from_tag),
        ..Default::default()
    };
    for e in s["consumed"].as_array().into_iter().flatten() {
        fx.consumed
            .push((e[0].as_u64().unwrap_or(0) as usize, e[1].as_u64().unwrap_or(0) as usize));
    }
    for e in s["bridges"].as_array().into_iter().flatten() {
        fx.bridges
            .push((e[0].as_u64().unwrap_or(0) as usize, e[1].as_u64().unwrap_or(0)));
    }
    for e in s["written"].as_array().into_iter().flatten() {
        fx.written
            .push((e[0].as_u64().unwrap_or(0), unbase64(e[1].as_str().unwrap_or(""))));
    }
    for e in s["replaced"].as_array().into_iter().flatten() {
        fx.replaced.push((
            e[0].as_u64().unwrap_or(0),
            e[1].as_u64().unwrap_or(0) as usize,
            unbase64(e[2].as_str().unwrap_or("")),
            al_host::dotnet::Rewrite::from_tag(e[3].as_str().unwrap_or("")),
        ));
    }
    fx.overwritten = s["overwritten"]
        .as_array()
        .into_iter()
        .flatten()
        .filter_map(|e| e.as_u64())
        .collect();
    Ok(DotNetReply {
        value,
        by_ref,
        streams: fx,
    })
}

impl DotNetSession for SidecarSession {
    fn construct(&mut self, ty: &DotNetType, args: Vec<DotNetArg>) -> Result<DotNetReply, DotNetFailure> {
        self.shared.fetch_for(ty);
        self.request(json!({"op":"construct","type":type_json(ty),"args":args_json(&args)}))
            .and_then(reply_of)
    }
    fn invoke(
        &mut self,
        target: DotNetTarget,
        member: &str,
        args: Vec<DotNetArg>,
    ) -> Result<DotNetReply, DotNetFailure> {
        self.shared.fetch_for_target(&target);
        self.request(json!({"op":"invoke","target":target_json(&target),"member":member,"args":args_json(&args)}))
            .and_then(reply_of)
    }
    fn invoke_generic(
        &mut self,
        target: DotNetTarget,
        member: &str,
        type_arg: &DotNetType,
        args: Vec<DotNetArg>,
    ) -> Result<DotNetReply, DotNetFailure> {
        self.shared.fetch_for_target(&target);
        self.shared.fetch_for(type_arg);
        self.request(json!({"op":"invoke","target":target_json(&target),"member":member,"generic":type_json(type_arg),"args":args_json(&args)}))
            .and_then(reply_of)
    }
    fn permit_walk(&mut self, accessor: Option<Accessor>) {
        self.walk = accessor;
    }
    fn get_property(&mut self, target: DotNetTarget, name: &str) -> Result<DotNetReply, DotNetFailure> {
        self.shared.fetch_for_target(&target);
        self.request(json!({"op":"get","target":target_json(&target),"member":name}))
            .and_then(reply_of)
    }
    fn set_property(
        &mut self,
        target: DotNetTarget,
        name: &str,
        value: DotNetValue,
    ) -> Result<DotNetReply, DotNetFailure> {
        self.shared.fetch_for_target(&target);
        self.request(json!({"op":"set","target":target_json(&target),"member":name,"value":encode(&value)}))
            .and_then(reply_of)
    }
    fn stream_write(&mut self, handle: DotNetHandle, bytes: &[u8]) -> Result<(), DotNetFailure> {
        self.request(json!({"op":"stream_write","handle":handle,"data":base64(bytes)}))
            .map(|_| ())
    }
    fn stream_read(&mut self, handle: DotNetHandle, max: Option<usize>) -> Result<Vec<u8>, DotNetFailure> {
        let mut req = json!({"op":"stream_read","handle":handle});
        if let Some(n) = max {
            req["count"] = json!(n);
        }
        let v = self.request(req)?;
        let bad = |e: String| DotNetFailure::Refused(format!("unreadable reply from the sidecar: {e}"));
        match decode(&v["value"]).map_err(bad)? {
            DotNetValue::InStream(b) => Ok(b),
            _ => Err(bad("expected bytes for stream_read".into())),
        }
    }
    /// The sidecar's `formatting` answer (`SessionGuard.FormattingAtStart`, Reuse.cs); a failed request: no.
    fn formatting_at_start(&mut self) -> bool {
        self.request(json!({"op":"formatting"}))
            .is_ok_and(|v| v["value"] == json!(true))
    }
    fn set_region_culture(&mut self, region: Option<&str>) -> Result<(), DotNetFailure> {
        self.region = region.map(str::to_string);
        Ok(())
    }
    fn take_region_use(&mut self) -> RegionUse {
        std::mem::take(&mut self.region_use)
    }
    fn release(&mut self, handles: &[DotNetHandle]) {
        if self.dead.is_some() {
            return;
        }
        let Some(p) = self.proc.as_mut() else { return };
        // Nothing waits for a release: send it and let the next request that waits drop its reply.
        let mut req = json!({"op":"release","handles":handles});
        let id = self.next_id;
        self.next_id += 1;
        req["id"] = json!(id);
        if p.send(&req).is_ok() {
            self.unacked.push_back(id);
            lock(&self.shared.stats).calls += 1;
        }
    }
    fn close(mut self: Box<Self>) {
        let clean =
            self.proc.is_some() && self.dead.is_none() && self.shared.reuse != Reuse::Off && self.reset_is_clean();
        if clean && self.shared.reuse == Reuse::On {
            if let Some(proc) = self.proc.take() {
                // A line the last session wrote to stderr must not show in the death message of the next one.
                proc.last_stderr.lock().unwrap().clear();
                self.shared.pool.give_back(Standby {
                    proc,
                    next_id: self.next_id,
                    reused: true,
                });
                return;
            }
        }
        if self.proc.is_some() && self.dead.is_none() {
            let _ = self.raw_request(json!({"op":"bye"}));
        }
        self.kill();
    }
}

// ---- tagged values ------------------------------------------------------------------------

fn guid_text(g: &[u8; 16]) -> String {
    let h: String = g.iter().map(|b| format!("{b:02x}")).collect();
    format!(
        "{}-{}-{}-{}-{}",
        &h[0..8],
        &h[8..12],
        &h[12..16],
        &h[16..20],
        &h[20..32]
    )
}

fn parse_guid(s: &str) -> Option<[u8; 16]> {
    let h: String = s.chars().filter(|c| *c != '-').collect();
    if h.len() != 32 {
        return None;
    }
    let mut g = [0u8; 16];
    for (i, b) in g.iter_mut().enumerate() {
        *b = u8::from_str_radix(&h[i * 2..i * 2 + 2], 16).ok()?;
    }
    Some(g)
}

pub fn encode(v: &DotNetValue) -> Value {
    match v {
        DotNetValue::Null => json!({"t":"n"}),
        DotNetValue::NullString => json!({"t":"ns"}),
        DotNetValue::Bool(b) => json!({"t":"b","v":b}),
        DotNetValue::Byte(b) => json!({"t":"u8","v":b}),
        DotNetValue::Char(c) => json!({"t":"c","v":c}),
        DotNetValue::Int32(i) => json!({"t":"i4","v":i}),
        DotNetValue::Int64(i) => json!({"t":"i8","v":i}),
        DotNetValue::Decimal(s) => json!({"t":"d","v":s}),
        DotNetValue::Str(s) => json!({"t":"s","v":s}),
        DotNetValue::DateTime(t) => json!({"t":"dt","v":t.to_string()}),
        DotNetValue::DateTimeUtc(t) => json!({"t":"dtu","v":t.to_string()}),
        DotNetValue::TimeSpan(t) => json!({"t":"ts","v":t.to_string()}),
        DotNetValue::Guid(g) => json!({"t":"g","v":guid_text(g)}),
        DotNetValue::Enum { ty, name, ordinal } => json!({"t":"e","type":ty,"v":name,"o":ordinal}),
        DotNetValue::Handle { handle, ty } => json!({"t":"h","v":handle,"type":ty}),
        DotNetValue::InStream(b) => json!({"t":"ins","v":base64(b)}),
        DotNetValue::InStreamAt { bytes, at } => json!({"t":"ins","v":base64(bytes),"p":at}),
        DotNetValue::OutStream => json!({"t":"outs"}),
        DotNetValue::OutStreamWith(b) => json!({"t":"outs","v":base64(b)}),
        DotNetValue::OutStreamFresh(b) => json!({"t":"outs","v":base64(b),"fresh":true}),
    }
}

pub fn decode(v: &Value) -> Result<DotNetValue, String> {
    let tag = v["t"].as_str().ok_or("a value without a tag")?;
    let int = |k: &str| v[k].as_i64().ok_or(format!("tag {tag} without an integer {k}"));
    let text = || v["v"].as_str().ok_or(format!("tag {tag} without a text value"));
    let ticks = || text()?.parse::<i64>().map_err(|e| e.to_string());
    Ok(match tag {
        "n" => DotNetValue::Null,
        "ns" => DotNetValue::NullString,
        "b" => DotNetValue::Bool(v["v"].as_bool().ok_or("bool without a value")?),
        "u8" => DotNetValue::Byte(int("v")? as u8),
        "c" => DotNetValue::Char(int("v")? as u16),
        "i4" => DotNetValue::Int32(int("v")? as i32),
        "i8" => DotNetValue::Int64(int("v")?),
        "d" => DotNetValue::Decimal(text()?.to_string()),
        "s" => DotNetValue::Str(text()?.to_string()),
        "dt" => DotNetValue::DateTime(ticks()?),
        "ts" => DotNetValue::TimeSpan(ticks()?),
        "g" => DotNetValue::Guid(parse_guid(text()?).ok_or("a malformed Guid")?),
        "e" => DotNetValue::Enum {
            ty: v["type"].as_str().unwrap_or("").to_string(),
            name: text()?.to_string(),
            ordinal: int("o")?,
        },
        "h" => DotNetValue::Handle {
            handle: v["v"].as_u64().ok_or("handle without a number")?,
            ty: v["type"].as_str().unwrap_or("").to_string(),
        },
        "ins" => DotNetValue::InStream(unbase64(text()?)),
        other => return Err(format!("unknown value tag {other}")),
    })
}

const B64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

pub fn base64(data: &[u8]) -> String {
    let mut out = String::with_capacity(data.len().div_ceil(3) * 4);
    for chunk in data.chunks(3) {
        let n =
            (chunk[0] as u32) << 16 | (*chunk.get(1).unwrap_or(&0) as u32) << 8 | *chunk.get(2).unwrap_or(&0) as u32;
        for i in 0..4 {
            if i <= chunk.len() {
                out.push(B64[(n >> (18 - 6 * i) & 63) as usize] as char);
            } else {
                out.push('=');
            }
        }
    }
    out
}

pub fn unbase64(text: &str) -> Vec<u8> {
    let mut out = Vec::with_capacity(text.len() / 4 * 3);
    let (mut acc, mut bits) = (0u32, 0);
    for c in text.bytes().filter(|c| *c != b'=') {
        let Some(p) = B64.iter().position(|b| *b == c) else {
            continue;
        };
        acc = acc << 6 | p as u32;
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push((acc >> bits & 0xff) as u8);
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fake_artifact(root: &Path, build: &str, nav: &str) -> PathBuf {
        let svc = root
            .join(build)
            .join("platform/ServiceTier/PFiles64/Microsoft Dynamics NAV")
            .join(nav)
            .join("Service");
        std::fs::create_dir_all(&svc).unwrap();
        svc
    }

    /// The rules a run on this machine gets (ADR-027 row 14): on Windows every System.Drawing type goes to .NET; elsewhere
    /// the ADR-044 registry serves its members and the policy refuses the rest.
    #[test]
    fn sidecar_config_routes_system_drawing_by_os() {
        let cfg = sidecar_config(std::sync::Arc::new(al_host::dotnet::NoDotNet));
        let refused = cfg
            .policy
            .check(
                None,
                "System.Drawing.Image",
                al_vm::dotnet::policy::Access::Member("Width"),
            )
            .is_err();
        let registered = cfg.registry.get("System.Drawing.Graphics").is_some();
        if cfg!(windows) {
            assert!(!refused && !registered);
        } else {
            assert!(refused && registered);
        }
    }

    /// NP Retail's QR code report needs Microsoft.Dynamics.Nav.MX, which sits in Service/Add-ins/ElectronicInvoice.
    #[test]
    fn a_service_folder_is_followed_by_its_add_ins_folder_searched_recursively() {
        let t = tempfile::tempdir().unwrap();
        let svc = t.path().join("Service");
        std::fs::create_dir_all(svc.join("Add-ins/ElectronicInvoice")).unwrap();
        let plain = t.path().join("Plain");
        std::fs::create_dir_all(&plain).unwrap();
        let wire = wire_probe_dirs(&[svc.clone(), plain.clone()]);
        let rec: Vec<(String, bool)> = wire
            .iter()
            .map(|d| {
                (
                    d["path"].as_str().unwrap().to_string(),
                    d["recursive"].as_bool().unwrap(),
                )
            })
            .collect();
        assert_eq!(
            rec,
            vec![
                (svc.to_string_lossy().into_owned(), false),
                (svc.join("Add-ins").to_string_lossy().into_owned(), true),
                (plain.to_string_lossy().into_owned(), false),
            ]
        );
    }

    #[test]
    fn probe_dirs_put_the_default_after_the_users_folders() {
        let t = tempfile::tempdir().unwrap();
        let svc = fake_artifact(t.path(), "27.5.1.1", "270");
        let mine = PathBuf::from("/my/dlls");
        assert_eq!(
            probe_dirs(std::slice::from_ref(&mine), Some(t.path()), Some("27.5.1.1"), 27, None),
            vec![mine.clone(), svc.clone()]
        );
        assert_eq!(
            probe_dirs(std::slice::from_ref(&svc), Some(t.path()), None, 27, None),
            vec![svc]
        );
        assert_eq!(
            probe_dirs(std::slice::from_ref(&mine), None, None, 27, None),
            vec![mine]
        );
    }

    /// Review round 3 of PR 10195: BC 28.1 (on .NET 8) ships `System.Diagnostics.DiagnosticSource` 10.0.0.0 in its
    /// service folder, the .NET 8 runtime ships 8.0.0.0. A runtime copy of the same name can be older than BC's, so the
    /// fetch is still made, as on main; only its warning is left out (the runtime has a copy of that name).
    #[test]
    fn an_assembly_the_runtime_ships_is_still_fetched_without_a_warning() {
        let t = tempfile::tempdir().unwrap();
        let root = t.path().join("dotnet-root");
        let fx = root.join("shared/Microsoft.NETCore.App/8.0.32");
        std::fs::create_dir_all(&fx).unwrap();
        std::fs::write(fx.join("System.Diagnostics.DiagnosticSource.dll"), b"").unwrap();
        std::fs::write(root.join("dotnet"), b"").unwrap();
        let resolved = Resolved {
            need: crate::dotnet_runtime::need(None, Some(28)).unwrap(),
            dotnet: root.join("dotnet"),
            sidecar: PathBuf::new(),
            versions: vec!["8.0.32".into()],
            runtime: crate::dotnet_runtime::RuntimeChoice {
                version: "8.0.32".into(),
                needed: 8,
                rolled_forward: false,
            },
            assembly_dirs: vec![t.path().join("fetched")],
        };
        let asked = Arc::new(Mutex::new(Vec::new()));
        let log = Arc::clone(&asked);
        let fetch = move |name: &str| -> Result<(), String> {
            lock(&log).push(name.to_string());
            Err("offline".into())
        };
        assert_eq!(
            fetch_one(&fetch, "System.Diagnostics.DiagnosticSource", Some(&resolved), &[]),
            None
        );
        let warning = fetch_one(&fetch, "Microsoft.Dynamics.Nav.OpenXml", Some(&resolved), &[]).unwrap();
        assert!(
            warning.contains("Microsoft.Dynamics.Nav.OpenXml was not fetched"),
            "{warning}"
        );
        assert_eq!(
            *lock(&asked),
            ["System.Diagnostics.DiagnosticSource", "Microsoft.Dynamics.Nav.OpenXml"]
        );
    }

    /// Review round 2 of PR 10195: the edge gate's offline bucket runs warned "DotNet assembly netstandard was not
    /// fetched"; the runtime the sidecar runs on ships `netstandard`, so its failed fetch is no warning.
    #[test]
    fn runtime_ships_finds_the_runtime_folder_of_the_dotnet_host() {
        let t = tempfile::tempdir().unwrap();
        let real = t.path().join("dotnet-root");
        let fx = real.join("shared/Microsoft.NETCore.App/10.0.13");
        std::fs::create_dir_all(&fx).unwrap();
        std::fs::write(fx.join("netstandard.dll"), b"").unwrap();
        std::fs::write(real.join("dotnet"), b"").unwrap();
        assert!(runtime_ships(&real.join("dotnet"), "10.0.13", "netstandard"));
        assert!(!runtime_ships(
            &real.join("dotnet"),
            "10.0.13",
            "Microsoft.Dynamics.Nav.OpenXml"
        ));
        assert!(!runtime_ships(&real.join("dotnet"), "8.0.32", "netstandard"));
        // `/usr/bin/dotnet` is a link to the install folder's `dotnet`.
        #[cfg(unix)]
        {
            let bin = t.path().join("bin");
            std::fs::create_dir_all(&bin).unwrap();
            std::os::unix::fs::symlink(real.join("dotnet"), bin.join("dotnet")).unwrap();
            assert!(runtime_ships(&bin.join("dotnet"), "10.0.13", "netstandard"));
        }
    }

    /// al-runner issue 6924: the folder al-runner fetches service-tier assemblies into comes last, after the user's
    /// folders and an extracted BcContainerHelper artifact, and is listed before it exists (the fetch fills it during
    /// the run; the sidecar looks at a folder again on each miss).
    #[test]
    fn probe_dirs_search_the_fetched_service_folder_last() {
        let t = tempfile::tempdir().unwrap();
        let svc = fake_artifact(t.path(), "27.5.1.1", "270");
        let mine = PathBuf::from("/my/dlls");
        let fetched = t.path().join("cache/artifacts/27.5.1.1/service");
        assert_eq!(
            probe_dirs(
                std::slice::from_ref(&mine),
                Some(t.path()),
                Some("27.5.1.1"),
                27,
                Some(&fetched)
            ),
            vec![mine.clone(), svc, fetched.clone()]
        );
        assert_eq!(
            probe_dirs(std::slice::from_ref(&mine), None, None, 27, Some(&fetched)),
            vec![mine.clone(), fetched.clone()]
        );
        assert_eq!(
            probe_dirs(std::slice::from_ref(&fetched), None, None, 27, Some(&fetched)),
            vec![fetched]
        );
    }

    /// M5 of the review of draft PR 8140: the renderer never loads the merger and converter of another build of the major.
    #[test]
    fn the_renderer_takes_only_the_chosen_builds_own_extracted_folder() {
        let t = tempfile::tempdir().unwrap();
        let other = fake_artifact(t.path(), "27.5.1.1", "270");
        let mine = PathBuf::from("/my/dlls");
        // The sidecar's folder follows the same rule (review round 1 of PR 10195).
        assert_eq!(default_probe_dir(t.path(), Some("27.5.2.2"), 27), None);
        assert_eq!(default_probe_dir(t.path(), None, 27), Some(other));
        assert_eq!(
            renderer_probe_dirs(std::slice::from_ref(&mine), Some(t.path()), Some("27.5.2.2")),
            (vec![mine.clone()], true)
        );
        let own = fake_artifact(t.path(), "27.5.2.2", "270");
        assert_eq!(
            renderer_probe_dirs(std::slice::from_ref(&mine), Some(t.path()), Some("27.5.2.2")),
            (vec![mine.clone(), own], false)
        );
        assert_eq!(renderer_probe_dirs(&[], Some(t.path()), None), (vec![], true));
    }

    #[test]
    fn default_probe_dir_derives_the_service_folder_from_the_major() {
        let t = tempfile::tempdir().unwrap();
        let s27 = fake_artifact(t.path(), "27.5.46862.48827", "270");
        let s28 = fake_artifact(t.path(), "28.1.49838.50621", "280");
        let _old = fake_artifact(t.path(), "28.0.1.1", "280");
        assert_eq!(default_probe_dir(t.path(), None, 27), Some(s27.clone()));
        // The newest build of the major wins when no build is named.
        assert_eq!(default_probe_dir(t.path(), None, 28), Some(s28));
        // A named build wins over the newest one.
        let old = t
            .path()
            .join("28.0.1.1/platform/ServiceTier/PFiles64/Microsoft Dynamics NAV/280/Service");
        assert_eq!(default_probe_dir(t.path(), Some("28.0.1.1"), 28), Some(old));
        assert_eq!(default_probe_dir(t.path(), None, 29), None);
        assert_eq!(default_probe_dir(&t.path().join("none"), None, 27), None);
        // A named build that is not extracted takes no other build's folder: the run fetches its own assemblies, which
        // name its own .NET major (a partner suite's run of 28.4, on .NET 10, with only 28.1, on .NET 8, extracted).
        assert_eq!(default_probe_dir(t.path(), Some("28.4.54974.58353"), 28), None);
        assert_eq!(default_probe_dir(t.path(), Some("../x"), 27), None);
    }

    fn sidecar_dir() -> PathBuf {
        Path::new(env!("CARGO_MANIFEST_DIR")).join("../../tools/dotnet-sidecar")
    }

    #[test]
    fn the_built_in_sidecar_sources_are_the_folders_sources() {
        let mut on_disk: Vec<String> = std::fs::read_dir(sidecar_dir())
            .unwrap()
            .filter_map(|e| e.ok())
            .map(|e| e.file_name().to_string_lossy().into_owned())
            .filter(|n| n.ends_with(".cs") || n.ends_with(".csproj") || n == "global.json")
            .collect();
        on_disk.sort();
        let embedded: Vec<&str> = EMBEDDED.iter().map(|(n, _)| *n).collect();
        assert_eq!(on_disk, embedded, "add the new file to EMBEDDED");
        assert_eq!(
            source_hash(&sidecar_dir()),
            Some(embedded_hash()),
            "the binary's copy hashes like the folder, so one cache entry serves both"
        );
    }

    fn env<'a>(pairs: &'a [(&'a str, &'a str)]) -> impl Fn(&str) -> Option<String> + 'a {
        move |k| pairs.iter().find(|(n, _)| *n == k).map(|(_, v)| v.to_string())
    }

    #[test]
    fn process_folders_live_under_the_runner_cache() {
        // Issue 6954: the process's temporary folder is a folder of its own under the runner's cache, not a folder of
        // the system temporary folder; a chosen `work_root` wins.
        let cfg = |cache: Option<&str>, work: Option<&str>| SidecarConfig {
            cache_dir: cache.map(PathBuf::from),
            work_root: work.map(PathBuf::from),
            ..Default::default()
        };
        assert_eq!(
            work_root(&cfg(Some("/c/dotnet-sidecar"), None), None),
            PathBuf::from("/c/dotnet-sidecar/run")
        );
        assert_eq!(
            work_root(&cfg(Some("/c/dotnet-sidecar"), Some("/w")), None),
            PathBuf::from("/w")
        );
        assert_eq!(
            work_root(&cfg(None, None), Some(PathBuf::from("/e/dotnet-sidecar"))),
            PathBuf::from("/e/dotnet-sidecar/run")
        );
        assert_eq!(work_root(&cfg(None, None), None), std::env::temp_dir());
    }

    #[test]
    fn the_helper_cache_follows_the_cache_root_the_user_chose() {
        // Issue 5747: `--cache-dir` and `ALRUNNER_CACHE` set the helper's cache too, under the same root as the apps.
        let e = env(&[("ALRUNNER_CACHE", "/a"), ("XDG_CACHE_HOME", "/x"), ("HOME", "/h")]);
        assert_eq!(
            sidecar_cache_dir(Some(Path::new("/flag")), &e),
            Some(PathBuf::from("/flag/dotnet-sidecar"))
        );
        assert_eq!(sidecar_cache_dir(None, &e), Some(PathBuf::from("/a/dotnet-sidecar")));
        let e = env(&[("AL_RUNNER_CACHE_ROOT", "/c"), ("HOME", "/h")]);
        assert_eq!(sidecar_cache_dir(None, &e), Some(PathBuf::from("/c/v3/dotnet-sidecar")));
    }

    #[test]
    fn without_a_chosen_root_linux_and_macos_keep_the_helper_folder_they_had() {
        let e = env(&[("XDG_CACHE_HOME", "/x"), ("HOME", "/h")]);
        assert_eq!(
            sidecar_cache_dir(None, &e),
            Some(PathBuf::from("/x/al-runtime-rs/dotnet-sidecar"))
        );
        let e = env(&[("HOME", "/h"), ("USERPROFILE", "/u")]);
        assert_eq!(
            sidecar_cache_dir(None, &e),
            Some(PathBuf::from("/h/.cache/al-runtime-rs/dotnet-sidecar"))
        );
        // An empty variable is unset.
        let e = env(&[("XDG_CACHE_HOME", " "), ("HOME", "/h")]);
        assert_eq!(
            sidecar_cache_dir(None, &e),
            Some(PathBuf::from("/h/.cache/al-runtime-rs/dotnet-sidecar"))
        );
    }

    #[test]
    fn a_relative_helper_cache_is_read_against_the_start_folder() {
        // Issue 10190: the helper starts in a working folder of its own, so its path and folders must not be relative.
        let here = std::env::current_dir().unwrap();
        for var in ["ALRUNNER_CACHE", "XDG_CACHE_HOME", "HOME", "USERPROFILE"] {
            let pairs = [(var, "rel")];
            let dir = sidecar_cache_dir(None, &env(&pairs)).unwrap();
            assert!(dir.starts_with(here.join("rel")), "{var}: {}", dir.display());
        }
    }

    #[test]
    fn on_windows_without_home_the_helper_goes_under_the_app_cache_root() {
        // Issue 5747: Windows sets neither HOME nor XDG_CACHE_HOME; the app cache then uses USERPROFILE.
        let e = env(&[
            ("USERPROFILE", r"C:\Users\me"),
            ("LOCALAPPDATA", r"C:\Users\me\AppData\Local"),
        ]);
        assert_eq!(
            sidecar_cache_dir(None, &e),
            Some(al_deps::cache::from_start_dir(
                // Absolute on Windows; here the drive letter is a relative folder name.
                PathBuf::from(r"C:\Users\me")
                    .join(".cache")
                    .join("al-runtime")
                    .join("dotnet-sidecar")
            ))
        );
        assert_eq!(
            sidecar_cache_dir(None, &e).map(|d| d.parent().map(Path::to_path_buf)),
            Some(Some(al_deps::cache::cache_root(None, &e)))
        );
    }

    #[test]
    fn with_no_cache_folder_the_message_says_which_variable_to_set() {
        let e = env(&[]);
        assert_eq!(sidecar_cache_dir(None, &e), None);
        let m = no_cache_message();
        assert!(m.starts_with("sidecar not built"), "{m}");
        assert!(m.contains("ALRUNNER_CACHE") && m.contains("--cache-dir"), "{m}");
    }

    #[test]
    fn a_binary_outside_the_repository_finds_the_helper_in_the_cache_by_its_built_in_hash() {
        let cache = tempfile::tempdir().unwrap();
        let dir = cache.path().join(format!("{:016x}", embedded_hash()));
        std::fs::create_dir_all(&dir).unwrap();
        std::fs::write(dir.join("AlDotNetSidecar.dll"), b"x").unwrap();
        let cfg = SidecarConfig {
            source_root: None,
            cache_dir: Some(cache.path().to_path_buf()),
            ..Default::default()
        };
        // Without the repository and without a built sidecar next to the test binary.
        if std::env::var_os("ALRT_DOTNET_SIDECAR").is_none() {
            assert_eq!(
                find_sidecar(&cfg, Path::new("/nonexistent/dotnet")).unwrap(),
                dir.join("AlDotNetSidecar.dll")
            );
        }
    }

    #[test]
    fn tagged_values_round_trip() {
        for v in [
            DotNetValue::Null,
            DotNetValue::Bool(true),
            DotNetValue::Byte(200),
            DotNetValue::Char(65),
            DotNetValue::Int32(-7),
            DotNetValue::Int64(5_000_000_000),
            DotNetValue::Decimal("1.50".into()),
            DotNetValue::Str("héllo".into()),
            DotNetValue::DateTime(638_396_640_000_000_000),
            DotNetValue::TimeSpan(15_000_000),
            DotNetValue::Guid([0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF, 1, 2, 3, 4, 5, 6, 7, 8]),
            DotNetValue::Enum {
                ty: "System.X".into(),
                name: "A".into(),
                ordinal: 3,
            },
            DotNetValue::Handle {
                handle: 12,
                ty: "System.IO.MemoryStream".into(),
            },
        ] {
            assert_eq!(decode(&encode(&v)), Ok(v.clone()), "{v:?}");
        }
        assert_eq!(encode(&DotNetValue::OutStream)["t"], "outs");
        let seeded = encode(&DotNetValue::OutStreamWith(b"abc".to_vec()));
        assert_eq!(
            (seeded["t"].as_str(), seeded["v"].as_str()),
            (Some("outs"), Some("YWJj"))
        );
        assert_eq!(encode(&DotNetValue::InStream(b"abc".to_vec()))["v"], "YWJj");
        let at = encode(&DotNetValue::InStreamAt {
            bytes: b"abc".to_vec(),
            at: 2,
        });
        assert_eq!(
            (at["t"].as_str(), at["v"].as_str(), at["p"].as_u64()),
            (Some("ins"), Some("YWJj"), Some(2))
        );
    }

    #[test]
    fn base64_round_trips_every_length() {
        for n in 0..20u8 {
            let data: Vec<u8> = (0..n).collect();
            assert_eq!(unbase64(&base64(&data)), data);
        }
    }

    #[test]
    fn guids_are_written_in_textual_order() {
        let g = parse_guid("01234567-89ab-cdef-0123-456789abcdef").unwrap();
        assert_eq!(g[0], 0x01);
        assert_eq!(guid_text(&g), "01234567-89ab-cdef-0123-456789abcdef");
    }

    #[test]
    fn runtime_majors_are_read_from_version_text() {
        assert_eq!(major("8.0.30"), Some(8));
        assert_eq!(major("10.0.11"), Some(10));
        assert_eq!(major("x"), None);
    }
}

#[cfg(test)]
mod relative_paths {
    use super::*;

    /// The sidecar process starts in a working folder of its own, so a relative `--dotnet-sidecar` path is made absolute
    /// against the folder the runner was started in (al-runner issue 5709).
    #[test]
    fn a_relative_sidecar_path_is_made_absolute() {
        let cfg = SidecarConfig {
            sidecar: Some(PathBuf::from("Cargo.toml")),
            ..Default::default()
        };
        let p = find_sidecar(&cfg, Path::new("dotnet")).expect("the file exists");
        assert!(p.is_absolute(), "{}", p.display());
        assert_eq!(p, std::env::current_dir().unwrap().join("Cargo.toml"));
    }
}

#[cfg(test)]
mod pool {
    use super::*;

    /// al-runner issue 5912: with more sessions than standbys starting, a session that finds every start in flight
    /// already waited for by another session starts its own process at once. It used to wait in line, so the starts
    /// ran two at a time and each codeunit reported up to a second of waiting that one thread never sees.
    #[test]
    fn a_session_does_not_wait_for_a_standby_another_session_already_waits_for() {
        let pool = std::sync::Arc::new(Pool::default());
        lock(&pool.state).target = 1;
        assert_eq!(pool.reserve(), 1, "one standby is starting");
        // The first session waits for the standby that is starting.
        let first = {
            let pool = pool.clone();
            std::thread::spawn(move || pool.take(Duration::from_secs(12)).is_some())
        };
        let until = std::time::Instant::now() + Duration::from_secs(10);
        while lock(&pool.state).waiting != 1 {
            assert!(std::time::Instant::now() < until, "the first session never waited");
            std::thread::sleep(Duration::from_millis(1));
        }
        // A second session must not wait for the same one.
        let began = std::time::Instant::now();
        assert!(pool.take(Duration::from_secs(2)).is_none());
        assert!(
            began.elapsed() < Duration::from_millis(500),
            "the second session waited {:?}",
            began.elapsed()
        );
        // The start fails: the first session stops waiting and starts its own.
        pool.deposit(Err("test".into()));
        assert!(!first.join().unwrap(), "nothing was deposited");
    }
}

#[cfg(test)]
mod sdk {
    use super::*;

    /// al-runner issue 8081: the sidecar targets net8.0, which the .NET 8 SDK and every newer one build (the reporter built
    /// it with SDK 10.0.202); an older SDK or none cannot.
    #[test]
    fn an_sdk_of_major_8_or_newer_builds_the_sidecar() {
        assert!(can_build_sidecar("8.0.132 [/usr/share/dotnet/sdk]\n"));
        assert!(can_build_sidecar("10.0.202 [C:\\Program Files\\dotnet\\sdk]\n"));
        assert!(can_build_sidecar("6.0.400 [/sdk]\n9.0.313 [/sdk]\n"));
        assert!(!can_build_sidecar("6.0.400 [/sdk]\n7.0.100 [/sdk]\n"));
        assert!(!can_build_sidecar(""));
    }
}

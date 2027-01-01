//! The report render process (ADR-040 amendment 2026-11-13b): the .NET helper started with `--render`, one per run,
//! shared by every session, calls one at a time. It implements al-host's [`ReportRenderer`] for front ends.
//!
//! The process is started on the first call that needs it, never at run start. Its pieces (probe folders, the Linux
//! drawing pair and Skia native) are made present by the run's [`PrepareFn`] then; the first `render_probe` answer is
//! kept for the run. A process that dies is started again for the next call: [`MAX_STARTS`] starts a run (2 restarts).
//!
//! Its start-up is charged to the codeunit that waited for it, as a session sidecar's is (`dotnet::charge_start`): the
//! start, the first call of each operation in a process (the .NET helper loads and compiles BC's merger or converter then:
//! about 0.3 s for the first merge and 1.7 s for the first Html conversion, against 3 to 40 ms for the calls after it),
//! and a wait of another thread for the lock, up to the end of the last of those that ended during it (the wait for the
//! warm calls of other threads after that end is not start-up). A first call that fails or times out is not charged, and a
//! first call that succeeds is charged at most [`FIRST_CALL_CHARGE_CAP`].
//!
//! Requests and replies use the frames of the session sidecar (`crate::dotnet`); bytes travel as Base64.
//!
//! The report render process (ADR-040 amendment 2026-11-13b): the helper started with `--render`, one
//! per run, calls one at a time, started on first need, `MAX_STARTS` starts a run (3 starts, 2
//! restarts after a crash), then every need is unavailable; `render_probe` kept per run; the frames
//! and the hello check are `dotnet.rs`'s (`Proc::send`, `check_hello`). Entry points: `RenderHost`,
//! `RenderPieces`, `PrepareFn`.

use crate::dotnet::{
    PROTOCOL, Proc, SidecarConfig, base64, check_hello, resolve, spawn_helper, unbase64, wire_probe_dirs,
};
use al_deps::render_set::{RenderSet, set_files};
use al_host::render::{RenderFailure, RenderNeed, RenderUnavailable, ReportRenderer, WordMerge};
use serde_json::{Value, json};
use std::collections::HashMap;
use std::path::PathBuf;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::mpsc::RecvTimeoutError;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

/// How often a run starts the render process at most (the first start and the restarts after a crash).
pub const MAX_STARTS: usize = 3;

/// The most a successful first call of an operation is charged as start-up. Why a cap: the first call's time is the .NET
/// helper loading and compiling BC's merger or converter (measured 1.7 s for the first Html conversion, 0.3 s for the first
/// merge), but it also holds that call's own render work, which the perf budget must see; a call far beyond the measured
/// start-up is not start-up. A failed or timed-out first call is not charged at all.
pub const FIRST_CALL_CHARGE_CAP: Duration = Duration::from_secs(2);

/// What the render process needs on disk, made present by the run on first use.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct RenderPieces {
    /// Folders the BC assemblies are found in (the service folder of ADR-014 section 3; its `Add-ins` is searched too).
    pub dirs: Vec<PathBuf>,
    /// Linux: `System.Drawing.Common.dll` and `Microsoft.Win32.SystemEvents.dll` 6.0.0.
    pub drawing: Vec<PathBuf>,
    /// Linux: the `libSkiaSharp.so` of the build's SkiaSharp version.
    pub skia: Option<PathBuf>,
    /// What could not be fetched, one line each (reported once on stderr; the probe then names the missing piece).
    pub notes: Vec<String>,
    /// A fetch failed while downloading was on (a feed or network error, not a fact of the build): the cache then lacks
    /// a piece a later fetch can still get. `--fetch-render-pieces` fails on it, so CI does not save that cache entry.
    pub fetch_failed: bool,
}

/// Fetches or finds the pieces; called once, on the first call that needs the process.
pub type PrepareFn = dyn Fn() -> RenderPieces + Send + Sync;

/// Why a request gave no value.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) enum CallError {
    /// The process answered with a refusal or BC's exception.
    Failed(RenderFailure),
    /// The process is gone (it ended, or gave no answer in time and was stopped); the text says which.
    Gone(String),
}

/// One request, one reply (internal; a fake in the tests).
pub(crate) trait Transport: Send {
    /// The reply's `value`, or why there is none.
    fn request(&mut self, req: Value) -> Result<Value, CallError>;
}

/// The `render_probe` answer per need.
pub type ProbeAnswer = HashMap<RenderNeed, Result<(), RenderUnavailable>>;

type StartFn = dyn Fn() -> Result<Box<dyn Transport>, String> + Send + Sync;

struct State {
    proc: Option<Box<dyn Transport>>,
    starts: usize,
    pieces: Option<RenderPieces>,
    /// The first `render_probe` answer per need, or why no process could answer it.
    probe: Option<Result<ProbeAnswer, String>>,
    /// The converter's assembly version read from the pieces ([`ReportRenderer::converter_version`]), once read.
    converter: Option<Option<[u16; 4]>>,
    /// The operations the running process answered once (their first call is start-up, see the module text).
    warm_ops: Vec<String>,
}

/// The render host of a run.
pub struct RenderHost {
    /// The service tier of the helper's configuration, asked at each call for its flag.
    runtime: Option<crate::dotnet_runtime::ServiceRuntime>,
    start: Box<StartFn>,
    prepare: Box<PrepareFn>,
    state: Mutex<State>,
    /// How many start-ups (a start, a first call of an operation) ended: a thread that sees it change while it waited for
    /// the lock waited for one.
    startups: AtomicU64,
    /// When the last start-up ended, in nanoseconds after `epoch`.
    last_end_ns: AtomicU64,
    epoch: Instant,
    /// The most a successful first call is charged ([`FIRST_CALL_CHARGE_CAP`]; a field for the tests).
    first_call_cap: Duration,
    /// How many [`RenderHost::lock`] calls read `startups`: a test waits on it to know a thread queued for the lock.
    #[cfg(test)]
    queued: std::sync::atomic::AtomicUsize,
}

impl RenderHost {
    /// A host that starts the helper of `cfg` (its .NET, helper path, BC major and call deadline) with `--render`.
    pub fn new(cfg: SidecarConfig, prepare: Box<PrepareFn>) -> RenderHost {
        let runtime = cfg.service_runtime.clone();
        let cfg = Arc::new(cfg);
        let start = move || -> Result<Box<dyn Transport>, String> { Ok(Box::new(ProcTransport::start(&cfg)?)) };
        RenderHost {
            runtime,
            ..RenderHost::with_transport(Box::new(start), prepare)
        }
    }

    pub(crate) fn with_transport(start: Box<StartFn>, prepare: Box<PrepareFn>) -> RenderHost {
        RenderHost {
            runtime: None,
            start,
            prepare,
            state: Mutex::new(State {
                proc: None,
                starts: 0,
                pieces: None,
                probe: None,
                converter: None,
                warm_ops: Vec::new(),
            }),
            startups: AtomicU64::new(0),
            last_end_ns: AtomicU64::new(0),
            epoch: Instant::now(),
            first_call_cap: FIRST_CALL_CHARGE_CAP,
            #[cfg(test)]
            queued: std::sync::atomic::AtomicUsize::new(0),
        }
    }

    /// The state; the wait is charged as start-up when a start-up ended during it.
    fn lock(&self) -> std::sync::MutexGuard<'_, State> {
        let (seen, began) = (self.startups.load(Ordering::SeqCst), Instant::now());
        #[cfg(test)]
        self.queued.fetch_add(1, Ordering::SeqCst);
        let g = self.state.lock().unwrap_or_else(|e| e.into_inner());
        if self.startups.load(Ordering::SeqCst) != seen {
            // Only up to the end of the start-up: what the thread waited after it is other threads' warm calls.
            let end = self.epoch + Duration::from_nanos(self.last_end_ns.load(Ordering::SeqCst));
            crate::dotnet::charge_start(end.min(Instant::now()).saturating_duration_since(began));
        }
        g
    }

    /// Charges `charge` of a start-up that ends now to this thread, records the end and counts it for the threads waiting for the lock.
    fn started_up(&self, charge: Duration) {
        crate::dotnet::charge_start(charge);
        let end = u64::try_from(self.epoch.elapsed().as_nanos()).unwrap_or(u64::MAX);
        self.last_end_ns.store(end, Ordering::SeqCst);
        self.startups.fetch_add(1, Ordering::SeqCst);
    }

    /// A running, configured process; starts one (and sends it the pieces) when none runs.
    fn running<'a>(&self, st: &'a mut State) -> Result<&'a mut Box<dyn Transport>, String> {
        if st.proc.is_none() {
            if let Some(why) = st.used_up() {
                return Err(why);
            }
            st.starts += 1;
            st.warm_ops.clear();
            let began = Instant::now();
            let started = self.start_and_probe(st);
            self.started_up(began.elapsed());
            st.proc = Some(started?);
        }
        Ok(st.proc.as_mut().expect("just set"))
    }

    /// A new process, asked the `render_probe` (its first answer is kept for the run).
    fn start_and_probe(&self, st: &mut State) -> Result<Box<dyn Transport>, String> {
        let mut t = (self.start)()?;
        let pieces = self.pieces(st);
        let answer = t.request(probe_request(pieces)).map_err(|f| match f {
            CallError::Failed(f) => f.to_string(),
            CallError::Gone(why) => format!("{why} (render_probe)"),
        })?;
        if st.probe.is_none() {
            st.probe = Some(parse_probe(&answer));
        }
        Ok(t)
    }

    /// The pieces of the run, made present on the first ask.
    fn pieces<'a>(&self, st: &'a mut State) -> &'a RenderPieces {
        st.pieces.get_or_insert_with(|| {
            let p = (self.prepare)();
            for n in &p.notes {
                eprintln!("warning: report rendering: {n}");
            }
            p
        })
    }

    /// The `render_probe` answer of this run, per need: what is available and the first missing piece of the rest.
    pub fn probe(&self) -> Result<ProbeAnswer, String> {
        let mut st = self.lock();
        if st.probe.is_none()
            && let Err(why) = self.running(&mut st)
        {
            st.probe = Some(Err(why));
        }
        st.probe.clone().expect("set above")
    }

    /// The first of `needs` this run's `render_probe` answered unavailable, as [`ReportRenderer::availability`] names it;
    /// `None` while no call asked the probe. It starts no process.
    pub fn probed(&self, needs: &[RenderNeed]) -> Option<Result<(), RenderUnavailable>> {
        let st = self.lock();
        if let Some(why) = st.used_up() {
            return Some(Err(process_unavailable(why)));
        }
        let answer = st.probe.as_ref()?;
        Some(needs.iter().try_for_each(|n| need_in(answer, *n)))
    }

    fn call(&self, need: RenderNeed, req: Value) -> Result<Vec<u8>, RenderFailure> {
        self.availability(need)
            .map_err(|u| RenderFailure::Refused(u.to_string()))?;
        let mut st = self.lock();
        self.running(&mut st).map_err(RenderFailure::Refused)?;
        // The render process runs on the .NET version the service tier names: a borrowed one flags this test.
        if let Some(Ok(n)) = self.runtime.as_ref().map(|s| (s.0)()) {
            n.mark();
        }
        let op = req["op"].as_str().unwrap_or_default().to_string();
        let first = !st.warm_ops.contains(&op);
        let t = st.proc.as_mut().expect("started above");
        let began = Instant::now();
        let reply = t.request(req);
        if first && reply.is_ok() {
            self.started_up(began.elapsed().min(self.first_call_cap));
            st.warm_ops.push(op);
        }
        match reply {
            Ok(v) => match v["bytes"].as_str() {
                Some(b) if !b.is_empty() => Ok(unbase64(b)),
                _ => Err(RenderFailure::Refused("the render process answered no bytes".into())),
            },
            Err(CallError::Failed(f)) => Err(f),
            Err(CallError::Gone(why)) => {
                st.proc = None;
                Err(RenderFailure::Refused(why))
            }
        }
    }
}

impl State {
    /// Why no process may be started any more: the run used its [`MAX_STARTS`] starts and none runs.
    fn used_up(&self) -> Option<String> {
        (self.proc.is_none() && self.starts >= MAX_STARTS).then(|| format!("started {MAX_STARTS} times in this run"))
    }
}

/// The converter's assembly file in a service folder.
const CONVERTER: &str = "Aspose.Words.dll";

/// The name a refusal about the process itself uses as the missing piece.
const THE_PROCESS: &str = "the render process";

fn probe_request(p: &RenderPieces) -> Value {
    let path = |b: &PathBuf| {
        std::path::absolute(b)
            .unwrap_or_else(|_| b.clone())
            .to_string_lossy()
            .into_owned()
    };
    // Every file of each set, by name: the helper answers the first one it cannot find as the missing piece.
    let sets: serde_json::Map<String, Value> = [RenderSet::Merge, RenderSet::Convert]
        .into_iter()
        .map(|s| (s.name().to_string(), json!(set_files(s, cfg!(windows)))))
        .collect();
    json!({
        "op": "render_probe",
        "dirs": wire_probe_dirs(&p.dirs),
        "sets": sets,
        "drawing": p.drawing.iter().map(path).collect::<Vec<_>>(),
        "skia": p.skia.as_ref().map(path),
    })
}

fn parse_probe(v: &Value) -> Result<ProbeAnswer, String> {
    let mut out = HashMap::new();
    for need in RenderNeed::ALL {
        let e = &v[need.wire()];
        let r = match e["ok"].as_bool() {
            Some(true) => Ok(()),
            Some(false) => Err(RenderUnavailable {
                piece: e["piece"].as_str().unwrap_or("an unnamed piece").to_string(),
                detail: e["detail"].as_str().unwrap_or("").to_string(),
            }),
            None => {
                return Err(format!(
                    "the render process answered no '{}' in render_probe",
                    need.wire()
                ));
            }
        };
        out.insert(need, r);
    }
    Ok(out)
}

/// The process itself as the missing piece, with why.
fn process_unavailable(why: String) -> RenderUnavailable {
    RenderUnavailable {
        piece: THE_PROCESS.into(),
        detail: why,
    }
}

/// `need` in the run's probe answer, or why no process could answer it.
fn need_in(answer: &Result<ProbeAnswer, String>, need: RenderNeed) -> Result<(), RenderUnavailable> {
    match answer {
        Ok(m) => m.get(&need).cloned().unwrap_or_else(|| {
            Err(RenderUnavailable {
                piece: need.wire().into(),
                detail: "not probed".into(),
            })
        }),
        Err(why) => Err(process_unavailable(why.clone())),
    }
}

impl ReportRenderer for RenderHost {
    fn availability(&self, need: RenderNeed) -> Result<(), RenderUnavailable> {
        if let Some(why) = self.lock().used_up() {
            return Err(process_unavailable(why));
        }
        need_in(&self.probe(), need)
    }

    fn merge_word(&self, req: &WordMerge) -> Result<Vec<u8>, RenderFailure> {
        let need = if req.pictures {
            RenderNeed::MergePictures
        } else {
            RenderNeed::Merge
        };
        self.call(
            need,
            json!({"op": "word_merge", "layout": base64(&req.layout), "dataset": base64(&req.dataset),
                   "title": req.title, "company": req.company}),
        )
    }

    fn word_to_pdf(&self, docx: &[u8]) -> Result<Vec<u8>, RenderFailure> {
        self.call(RenderNeed::Pdf, json!({"op": "word_to_pdf", "docx": base64(docx)}))
    }

    fn word_to_html(&self, docx: &[u8]) -> Result<Vec<u8>, RenderFailure> {
        self.call(RenderNeed::Html, json!({"op": "word_to_html", "docx": base64(docx)}))
    }

    /// The assembly version of `Aspose.Words.dll` in the first probe folder that holds it (the process searches the top level
    /// of the folders in order, `wire_probe_dirs`), read once.
    fn converter_version(&self) -> Option<[u16; 4]> {
        let mut st = self.lock();
        if let Some(v) = st.converter {
            return v;
        }
        let v = self
            .pieces(&mut st)
            .dirs
            .iter()
            .find_map(|d| std::fs::read(d.join(CONVERTER)).ok())
            .and_then(|b| al_deps::assembly_refs::assembly_version(&b));
        st.converter = Some(v);
        v
    }
}

// ---- the real process ---------------------------------------------------------------------

struct ProcTransport {
    proc: Proc,
    next_id: u64,
    timeout: Duration,
}

impl Drop for ProcTransport {
    fn drop(&mut self) {
        // `Proc`'s own drop kills the process and removes its folder; say goodbye first so it ends cleanly.
        let _ = self.proc.send(&json!({"op": "bye", "id": 0}));
    }
}

impl ProcTransport {
    fn start(cfg: &SidecarConfig) -> Result<ProcTransport, String> {
        let r = resolve(cfg)?;
        static STARTS: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
        let n = STARTS.fetch_add(1, std::sync::atomic::Ordering::SeqCst) + 1;
        let folder = format!("al-runtime-render-{}-{n}", std::process::id());
        let proc = spawn_helper(cfg, &r, &folder, &["--render"])?;
        // Starting a process is not a call: it gets at least 30 s however short the call deadline.
        let mut t = ProcTransport {
            proc,
            next_id: 1,
            timeout: cfg.timeout.max(Duration::from_secs(30)),
        };
        let v = t
            .request(json!({"op": "hello", "protocol": PROTOCOL}))
            .map_err(|f| match f {
                CallError::Failed(f) => f.to_string(),
                CallError::Gone(why) => format!("{why} (hello)"),
            })?;
        check_hello(&v, &r, "render process", Some("render"))?;
        t.timeout = cfg.timeout;
        Ok(t)
    }

    /// The process is gone: how it ended, with its last stderr line.
    fn gone(&mut self, what: &str) -> CallError {
        CallError::Gone(format!("{what}{}", self.proc.exit_detail()))
    }
}

impl Transport for ProcTransport {
    fn request(&mut self, mut req: Value) -> Result<Value, CallError> {
        let id = self.next_id;
        self.next_id += 1;
        req["id"] = json!(id);
        if self.proc.send(&req).is_err() {
            return Err(self.gone("the pipe to the render process is closed"));
        }
        let bytes = match self.proc.replies.recv_timeout(self.timeout) {
            Ok(Some(b)) => b,
            Ok(None) | Err(RecvTimeoutError::Disconnected) => {
                return Err(self.gone("the render process ended during the call"));
            }
            Err(RecvTimeoutError::Timeout) => {
                let _ = self.proc.child.kill();
                return Err(CallError::Gone(no_answer_within(self.timeout)));
            }
        };
        let v: Value = serde_json::from_slice(&bytes).map_err(|e| {
            CallError::Failed(RenderFailure::Refused(format!(
                "the render process wrote invalid JSON: {e}"
            )))
        })?;
        reply_of(v, id)
    }
}

/// The reason of a call that hit its deadline (the process is then stopped).
fn no_answer_within(timeout: Duration) -> String {
    format!(
        "the render process gave no answer within {} s and was stopped",
        timeout.as_secs()
    )
}

/// A reply frame to the request `id`'s value or failure.
fn reply_of(v: Value, id: u64) -> Result<Value, CallError> {
    let failed = |f| Err(CallError::Failed(f));
    if v["id"] != json!(id) {
        return failed(RenderFailure::Refused(format!(
            "the render process answered out of order (expected {id}, got {})",
            v["id"]
        )));
    }
    if v["ok"] == json!(true) {
        return Ok(v["value"].clone());
    }
    if v["kind"] == "exception" {
        return failed(RenderFailure::Exception {
            clr_type: v["type"].as_str().unwrap_or("").to_string(),
            message: v["message"].as_str().unwrap_or("").to_string(),
        });
    }
    failed(RenderFailure::Refused(
        v["reason"]
            .as_str()
            .unwrap_or("refused by the render process")
            .to_string(),
    ))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::atomic::{AtomicUsize, Ordering};
    use std::sync::{OnceLock, mpsc};

    /// Answers like the render process: a probe with merge available and pdf missing a piece; a merge echoes the layout;
    /// `die_on_merge` merges end the process.
    struct Fake {
        log: Arc<Mutex<Vec<String>>>,
        die_on_merge: bool,
    }

    impl Transport for Fake {
        fn request(&mut self, req: Value) -> Result<Value, CallError> {
            let op = req["op"].as_str().unwrap().to_string();
            self.log.lock().unwrap().push(op.clone());
            match op.as_str() {
                "render_probe" => {
                    assert_eq!(req["dirs"][0]["recursive"], json!(false));
                    // Every file of both sets, by name, from the one list (al_deps::render_set::set_files).
                    assert_eq!(req["sets"]["merge"][0], "Microsoft.Dynamics.Nav.OpenXml");
                    assert_eq!(
                        req["sets"]["conversion"][0],
                        "Microsoft.BusinessCentral.DocumentProcessor"
                    );
                    Ok(json!({
                        "merge": {"ok": true},
                        "merge_pictures": {"ok": false, "piece": "libgdiplus", "detail": "install it"},
                        "pdf": {"ok": false, "piece": "libSkiaSharp 4.152.1", "detail": "x is Skia milestone 119.0"},
                        "html": {"ok": true},
                    }))
                }
                "word_merge" if self.die_on_merge => Err(CallError::Gone(
                    "the render process ended during the call (signal: 9; last stderr: boom)".into(),
                )),
                "word_merge" if req["title"] == "empty" => Ok(json!({"bytes": ""})),
                "word_merge" => Ok(json!({"bytes": req["layout"]})),
                "word_to_html" => reply_of(
                    json!({"id": 1, "ok": false, "kind": "exception", "type": "System.IO.InvalidDataException",
                           "message": "bad"}),
                    1,
                ),
                _ => panic!("unexpected {op}"),
            }
        }
    }

    type Counted = (RenderHost, Arc<Mutex<Vec<String>>>, Arc<AtomicUsize>, Arc<AtomicUsize>);

    fn host(die_on_merge: bool) -> Counted {
        let log = Arc::new(Mutex::new(Vec::new()));
        let (starts, prepares) = (Arc::new(AtomicUsize::new(0)), Arc::new(AtomicUsize::new(0)));
        let (l, s, p) = (log.clone(), starts.clone(), prepares.clone());
        let h = RenderHost::with_transport(
            Box::new(move || {
                s.fetch_add(1, Ordering::SeqCst);
                Ok(Box::new(Fake {
                    log: l.clone(),
                    die_on_merge,
                }) as Box<dyn Transport>)
            }),
            Box::new(move || {
                p.fetch_add(1, Ordering::SeqCst);
                RenderPieces {
                    dirs: vec![PathBuf::from("/svc")],
                    ..RenderPieces::default()
                }
            }),
        );
        (h, log, starts, prepares)
    }

    /// Issue 12727: a render on a .NET version taken from another build flags the running test.
    #[test]
    fn a_render_on_a_borrowed_dotnet_version_flags_the_test() {
        use al_builtins::assumptions::{Assumption, clear_hits, marked};
        for inherited in [None, Some(("28.0.1.1".to_string(), "28.0.46665.55698".to_string()))] {
            let (mut h, ..) = host(false);
            let flagged = inherited.is_some();
            h.runtime = Some(crate::dotnet_runtime::ServiceRuntime(Arc::new(move || {
                Ok(crate::dotnet_runtime::Need {
                    major: 8,
                    of: None,
                    inherited: inherited.clone(),
                    unread: None,
                })
            })));
            clear_hits();
            h.call(
                RenderNeed::Merge,
                json!({"op": "word_merge", "layout": "AA==", "title": "t"}),
            )
            .unwrap();
            assert_eq!(marked(Assumption::DotnetVersionInheritsNearestMeasured), flagged);
            assert!(!marked(Assumption::VersionInheritsNearestMeasured));
        }
    }

    /// L5 of the review of draft PR 8140: the converter's version is read from the pieces before any render, once, and
    /// starts no process.
    #[test]
    fn the_converter_version_is_read_once_from_the_first_folder_that_holds_it_without_a_process() {
        let t = tempfile::tempdir().unwrap();
        let (empty, other) = (t.path().join("a"), t.path().join("b"));
        std::fs::create_dir_all(&empty).unwrap();
        std::fs::create_dir_all(&other).unwrap();
        std::fs::write(other.join(CONVERTER), b"MZ, not an assembly").unwrap();
        let prepares = Arc::new(AtomicUsize::new(0));
        let p = prepares.clone();
        let dirs = vec![empty, other];
        let h = RenderHost::with_transport(
            Box::new(|| panic!("no process for a version read")),
            Box::new(move || {
                p.fetch_add(1, Ordering::SeqCst);
                RenderPieces {
                    dirs: dirs.clone(),
                    ..RenderPieces::default()
                }
            }),
        );
        assert_eq!(h.converter_version(), None);
        assert_eq!(h.converter_version(), None);
        assert_eq!(prepares.load(Ordering::SeqCst), 1);
        // The pinned BC 29 build's converter, when the artifact cache holds its service folder.
        let cached = al_deps::cache::cache_root_from_env(None).join("artifacts/29.0.54011.56262/service");
        if cached.join(CONVERTER).is_file() {
            let h = RenderHost::with_transport(
                Box::new(|| panic!("no process for a version read")),
                Box::new(move || RenderPieces {
                    dirs: vec![cached.clone()],
                    ..RenderPieces::default()
                }),
            );
            assert_eq!(h.converter_version(), Some([26, 8, 0, 0]));
        }
    }

    #[test]
    fn nothing_starts_before_the_first_need_and_the_probe_is_asked_once() {
        let (h, log, starts, prepares) = host(false);
        assert_eq!(starts.load(Ordering::SeqCst), 0);
        assert!(h.availability(RenderNeed::Merge).is_ok());
        assert_eq!(
            h.availability(RenderNeed::MergePictures).unwrap_err().to_string(),
            "libgdiplus not found (install it)"
        );
        assert_eq!(
            h.availability(RenderNeed::Pdf).unwrap_err().piece,
            "libSkiaSharp 4.152.1"
        );
        assert_eq!(
            h.merge_word(&WordMerge {
                layout: b"PK".to_vec(),
                ..WordMerge::default()
            })
            .unwrap(),
            b"PK"
        );
        assert_eq!(*log.lock().unwrap(), vec!["render_probe", "word_merge"]);
        assert_eq!((starts.load(Ordering::SeqCst), prepares.load(Ordering::SeqCst)), (1, 1));
    }

    /// The `--baseline-diff` warning reads the run's probe answer after the run (issue 7977's renderer on a machine that lacks
    /// its system libraries); asking it must not start a process.
    #[test]
    fn the_probe_answer_is_read_without_starting_a_process() {
        let (h, _, starts, _) = host(false);
        assert_eq!(h.probed(&[RenderNeed::Merge, RenderNeed::Pdf]), None);
        assert_eq!(starts.load(Ordering::SeqCst), 0);
        assert!(h.availability(RenderNeed::Merge).is_ok());
        assert_eq!(h.probed(&[RenderNeed::Merge, RenderNeed::Html]), Some(Ok(())));
        assert_eq!(
            h.probed(&[RenderNeed::Merge, RenderNeed::Pdf]),
            Some(h.availability(RenderNeed::Pdf))
        );
        assert_eq!(starts.load(Ordering::SeqCst), 1);
        let failed = RenderHost::with_transport(
            Box::new(|| Err("needs the .NET 8 runtime; 'dotnet' not found".to_string())),
            Box::new(RenderPieces::default),
        );
        let e = failed.availability(RenderNeed::Merge).unwrap_err();
        assert_eq!(failed.probed(&[RenderNeed::Merge]), Some(Err(e)));
    }

    #[test]
    fn a_call_whose_need_is_unavailable_is_refused_without_a_request() {
        let (h, log, _, _) = host(false);
        let e = h.word_to_pdf(b"PK").unwrap_err();
        assert_eq!(
            e,
            RenderFailure::Refused("libSkiaSharp 4.152.1 not found (x is Skia milestone 119.0)".into())
        );
        assert_eq!(*log.lock().unwrap(), vec!["render_probe"]);
    }

    #[test]
    fn an_exception_of_bcs_code_comes_back_with_its_clr_type() {
        let (h, _, _, _) = host(false);
        assert_eq!(
            h.word_to_html(b"PK").unwrap_err(),
            RenderFailure::Exception {
                clr_type: "System.IO.InvalidDataException".into(),
                message: "bad".into()
            }
        );
    }

    #[test]
    fn a_process_that_dies_is_started_again_with_its_pieces_and_at_most_max_starts_times() {
        let (h, log, starts, prepares) = host(true);
        for _ in 0..MAX_STARTS {
            let e = h.merge_word(&WordMerge::default()).unwrap_err();
            assert_eq!(
                e,
                RenderFailure::Refused(
                    "the render process ended during the call (signal: 9; last stderr: boom)".into()
                )
            );
        }
        let e = h.merge_word(&WordMerge::default()).unwrap_err();
        assert!(e.to_string().contains("started 3 times"), "{e}");
        assert_eq!(starts.load(Ordering::SeqCst), MAX_STARTS);
        // The pieces are prepared once; each new process is configured again.
        assert_eq!(prepares.load(Ordering::SeqCst), 1);
        let probes = log.lock().unwrap().iter().filter(|o| *o == "render_probe").count();
        assert_eq!(probes, MAX_STARTS);
    }

    #[test]
    fn an_answer_without_bytes_is_refused_not_an_empty_document() {
        let (h, _, _, _) = host(false);
        let e = h
            .merge_word(&WordMerge {
                title: "empty".into(),
                ..WordMerge::default()
            })
            .unwrap_err();
        assert_eq!(e, RenderFailure::Refused("the render process answered no bytes".into()));
    }

    #[test]
    fn after_the_last_start_every_need_is_unavailable_by_name() {
        let (h, _, _, _) = host(true);
        for _ in 0..MAX_STARTS {
            let _ = h.merge_word(&WordMerge::default());
        }
        let e = h.availability(RenderNeed::Merge).unwrap_err();
        assert_eq!(
            e.to_string(),
            "the render process not found (started 3 times in this run)"
        );
    }

    #[test]
    fn a_start_that_fails_makes_every_need_unavailable_and_names_why() {
        let h = RenderHost::with_transport(
            Box::new(|| Err("needs the .NET 8 runtime; 'dotnet' not found".to_string())),
            Box::new(RenderPieces::default),
        );
        let e = h.availability(RenderNeed::Merge).unwrap_err();
        assert_eq!(e.piece, "the render process");
        assert!(e.detail.contains("'dotnet' not found"), "{e}");
        assert!(h.merge_word(&WordMerge::default()).is_err());
    }

    #[test]
    fn a_merge_with_pictures_asks_for_the_picture_pieces_first() {
        let (h, log, _, _) = host(false);
        let e = h
            .merge_word(&WordMerge {
                pictures: true,
                ..WordMerge::default()
            })
            .unwrap_err();
        assert_eq!(e, RenderFailure::Refused("libgdiplus not found (install it)".into()));
        assert_eq!(*log.lock().unwrap(), vec!["render_probe"]);
    }

    #[test]
    fn a_deadline_is_named_as_such() {
        assert_eq!(
            no_answer_within(Duration::from_secs(120)),
            "the render process gave no answer within 120 s and was stopped"
        );
    }

    #[test]
    fn a_probe_answer_without_a_need_is_an_error_not_a_guess() {
        let e = parse_probe(&json!({"merge": {"ok": true}})).unwrap_err();
        assert!(e.contains("merge_pictures"), "{e}");
    }

    #[test]
    fn replies_out_of_order_or_refused_are_refusals() {
        assert!(matches!(
            reply_of(json!({"id": 2, "ok": true}), 1),
            Err(CallError::Failed(RenderFailure::Refused(_)))
        ));
        assert_eq!(
            reply_of(
                json!({"id": 1, "ok": false, "kind": "refused", "reason": "MergeWordDocument overload not found"}),
                1
            ),
            Err(CallError::Failed(RenderFailure::Refused(
                "MergeWordDocument overload not found".into()
            )))
        );
    }

    /// A `render_probe` answer with every need available.
    fn all_available() -> Value {
        json!({"merge": {"ok": true}, "merge_pictures": {"ok": true}, "pdf": {"ok": true}, "html": {"ok": true}})
    }

    /// Answers every call after `delay`, the render process's first-call cost (module text).
    struct Slow(Duration);

    impl Transport for Slow {
        fn request(&mut self, req: Value) -> Result<Value, CallError> {
            std::thread::sleep(self.0);
            match req["op"].as_str().unwrap() {
                "render_probe" => Ok(all_available()),
                _ => Ok(json!({"bytes": req["layout"]})),
            }
        }
    }

    /// The start and the first call of each operation are charged as start-up to the thread that waited; a second call of
    /// the same operation is not, and a new process makes every operation's first call start-up again.
    #[test]
    fn the_start_and_the_first_call_of_an_operation_count_as_start_up_time() {
        let delay = Duration::from_millis(40);
        let h = RenderHost::with_transport(
            Box::new(move || Ok(Box::new(Slow(delay)) as Box<dyn Transport>)),
            Box::new(RenderPieces::default),
        );
        let merge = WordMerge {
            layout: b"PK".to_vec(),
            ..WordMerge::default()
        };
        crate::dotnet::take_start_time();
        h.merge_word(&merge).unwrap();
        // The probe and the first merge.
        assert!(crate::dotnet::take_start_time() >= 2 * delay);
        h.merge_word(&merge).unwrap();
        assert!(crate::dotnet::take_start_time() < delay);
        h.lock().proc = None;
        h.merge_word(&merge).unwrap();
        assert!(crate::dotnet::take_start_time() >= 2 * delay);
    }

    /// A process whose `render_probe` (its start-up) tells the test it holds the lock and waits for the test's go, and
    /// whose merges fail (time that is not start-up) after holding the lock longer than the queued thread has waited.
    struct Gated {
        held: mpsc::Sender<()>,
        go: Arc<Mutex<mpsc::Receiver<()>>>,
        queued_at: Arc<OnceLock<Instant>>,
        merged_at: Arc<OnceLock<Instant>>,
    }

    impl Transport for Gated {
        fn request(&mut self, req: Value) -> Result<Value, CallError> {
            if req["op"] == "render_probe" {
                self.held.send(()).unwrap();
                self.go.lock().unwrap().recv().unwrap();
                return Ok(all_available());
            }
            self.merged_at.set(Instant::now()).unwrap();
            let queued_at = *self.queued_at.get().expect("a thread queued before the start-up ended");
            std::thread::sleep(queued_at.elapsed() + Duration::from_millis(1));
            Err(CallError::Failed(RenderFailure::Refused(
                "MergeWordDocument overload not found".into(),
            )))
        }
    }

    /// A host of [`Gated`] processes and the test's ends of the gate: the order of the threads is fixed by the channels
    /// and the host's `queued` count, never by a sleep (issue 9665).
    struct Gate {
        h: Arc<RenderHost>,
        held: mpsc::Receiver<()>,
        go: mpsc::Sender<()>,
        queued_at: Arc<OnceLock<Instant>>,
        merged_at: Arc<OnceLock<Instant>>,
    }

    impl Gate {
        fn new() -> Gate {
            let ((held_tx, held), (go, go_rx)) = (mpsc::channel(), mpsc::channel());
            let go_rx = Arc::new(Mutex::new(go_rx));
            let (queued_at, merged_at) = (Arc::new(OnceLock::new()), Arc::new(OnceLock::new()));
            let (q, m) = (queued_at.clone(), merged_at.clone());
            let start = move || -> Result<Box<dyn Transport>, String> {
                Ok(Box::new(Gated {
                    held: held_tx.clone(),
                    go: go_rx.clone(),
                    queued_at: q.clone(),
                    merged_at: m.clone(),
                }))
            };
            let h = Arc::new(RenderHost::with_transport(
                Box::new(start),
                Box::new(RenderPieces::default),
            ));
            Gate {
                h,
                held,
                go,
                queued_at,
                merged_at,
            }
        }

        /// Once a probe holds the lock: a thread that asks for the lock and answers the start-up it was charged,
        /// returned when it read the start-up count (it is queued behind the probe).
        fn queue_waiter(&self) -> std::thread::JoinHandle<Duration> {
            self.held.recv().unwrap();
            let before = self.h.queued.load(Ordering::SeqCst);
            let (h, at) = (self.h.clone(), self.queued_at.clone());
            let waiter = std::thread::spawn(move || {
                at.set(Instant::now()).unwrap();
                crate::dotnet::take_start_time();
                h.probed(&[RenderNeed::Merge]);
                crate::dotnet::take_start_time()
            });
            while self.h.queued.load(Ordering::SeqCst) == before {
                std::thread::yield_now();
            }
            waiter
        }
    }

    /// A thread that waits for the lock while another thread's start-up runs is charged its wait.
    #[test]
    fn a_wait_for_another_threads_start_up_counts_as_start_up_time() {
        let g = Gate::new();
        let holder = {
            let h = g.h.clone();
            std::thread::spawn(move || h.probe().unwrap())
        };
        let waiter = g.queue_waiter();
        let queued = Instant::now();
        // How long the start-up runs while the thread waits; the order of the threads does not depend on it.
        std::thread::sleep(Duration::from_millis(50));
        let waited = queued.elapsed();
        g.go.send(()).unwrap();
        holder.join().unwrap();
        // It began to wait before `queued`, and the start-up ended after `waited`.
        let charge = waiter.join().unwrap();
        assert!(charge >= waited, "{charge:?} {waited:?}");
    }

    /// A queued thread is charged only up to the end of the start-up it waited for, not for the calls that ran after it
    /// (review of draft PR 8614, LOW-2): here a first call that fails, which holds the lock longer than the thread waited
    /// before the end, so a charge up to the time the thread got the lock would pass the bound.
    #[test]
    fn a_waiter_is_not_charged_for_calls_that_ran_after_the_start_up_ended() {
        let g = Gate::new();
        // The first process: its probe is kept for the run, so the merge below starts the second without a probe call.
        g.go.send(()).unwrap();
        g.h.probe().unwrap();
        g.held.recv().unwrap();
        g.h.lock().proc = None;
        let holder = {
            let h = g.h.clone();
            std::thread::spawn(move || h.merge_word(&WordMerge::default()).unwrap_err())
        };
        let waiter = g.queue_waiter();
        g.go.send(()).unwrap();
        holder.join().unwrap();
        let charge = waiter.join().unwrap();
        // The start-up ended before the merge began, and the thread began to wait after `queued_at`.
        let bound = *g.merged_at.get().unwrap() - *g.queued_at.get().unwrap();
        assert!(charge > Duration::ZERO && charge <= bound, "{charge:?} {bound:?}");
    }

    /// A first call that fails is not start-up (review of draft PR 8614, LOW-3).
    #[test]
    fn a_failed_first_call_is_not_charged_as_start_up() {
        struct Failing(Duration);
        impl Transport for Failing {
            fn request(&mut self, req: Value) -> Result<Value, CallError> {
                std::thread::sleep(self.0);
                match req["op"].as_str().unwrap() {
                    "render_probe" => Ok(all_available()),
                    _ => Err(CallError::Gone("no answer in time".into())),
                }
            }
        }
        let delay = Duration::from_millis(150);
        let h = RenderHost::with_transport(
            Box::new(move || Ok(Box::new(Failing(delay)) as Box<dyn Transport>)),
            Box::new(RenderPieces::default),
        );
        h.probe().unwrap();
        crate::dotnet::take_start_time();
        h.merge_word(&WordMerge::default()).unwrap_err();
        assert!(crate::dotnet::take_start_time() < delay / 2);
    }

    /// A successful first call is charged at most [`FIRST_CALL_CHARGE_CAP`] (LOW-3).
    #[test]
    fn a_slow_first_call_is_charged_only_up_to_the_cap() {
        let delay = Duration::from_millis(300);
        let mut h = RenderHost::with_transport(
            Box::new(move || Ok(Box::new(Slow(delay)) as Box<dyn Transport>)),
            Box::new(RenderPieces::default),
        );
        h.first_call_cap = Duration::from_millis(50);
        h.probe().unwrap();
        crate::dotnet::take_start_time();
        h.merge_word(&WordMerge {
            layout: b"PK".to_vec(),
            ..WordMerge::default()
        })
        .unwrap();
        assert!(crate::dotnet::take_start_time() < delay / 2);
    }
}

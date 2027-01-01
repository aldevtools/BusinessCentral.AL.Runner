//! `al-runner serve` (ADR-028): the v2 server protocol on stdin and stdout, in this process. The compile of the
//! last request is kept (`WarmCtx`), a test line is written as each test finishes, and `cancel` stops the running test
//! and the run.

use crate::args::{Command, TestArgs};
use crate::run::{self, WarmCtx};
use al_testrun::events::Phase;
use serde_json::{Map, Value, json};
use std::io::{BufRead, Write};
use std::path::PathBuf;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc;

/// The request fields of `runTests` and what each becomes.
const RUN_TESTS_FIELDS: &[&str] = &[
    "command",
    "permissions",
    "sourcePaths",
    "packagePaths",
    "coverage",
    "perTestCoverage",
    "test",
    "testsExact",
    "excludeTests",
    "excludeTestsExact",
    "testIsolation",
    "testRunner",
    "testDriver",
    "captureValues",
    "iterationTracking",
    "recordEvents",
    "announceStart",
    "announcePhases",
    "serverUrl",
    "license",
    "companies",
    "tdd",
    "runSelectedOnly",
    "ignorePermissionMock",
    "devEndpointUi",
    "noClient",
    "allowWriteInTryFunctions",
    "strictOrder",
    "maxMemory",
    "testSuites",
    "dependenciesPublishedGlobal",
    "affectedOnly",
    "includeFailing",
    "strictEnvironment",
    "skipAfterTimeout",
    "stopAfterFirstFailure",
    "stopAfterTimeout",
    "testTimeoutSecs",
    "entries",
    "seed",
    "profile",
];
/// The fields of an entry of `runTests` (issue 5635).
const ENTRY_FIELDS: &[&str] = &[
    "id",
    "resources",
    "test",
    "testsExact",
    "excludeTests",
    "excludeTestsExact",
    "testTimeoutSecs",
    "stopGroup",
];
/// The request fields of `execute`.
const EXECUTE_FIELDS: &[&str] = &[
    "command",
    "sourcePaths",
    "code",
    "packagePaths",
    "captureValues",
    "iterationTracking",
    "recordEvents",
    "coverage",
    "perTestCoverage",
    "testIsolation",
    "announceStart",
];
/// Fields v2 reads for another command only: accepted, with a warning.
const OTHER_COMMAND: &[&str] = &["code"];
/// The request fields of `listTests` (al-runner issue 10245).
const LIST_TESTS_FIELDS: &[&str] = &["command", "sourcePaths", "packagePaths"];
/// The wire format, as v2's (`protocolVersion` of a `runTests` summary and of `capabilities`).
const PROTOCOL_VERSION: u32 = 2;
/// What `capabilities` names (al-runner issue 10243): the protocol additions a client may check before it uses one, in
/// the order they were added. A name stays as long as its addition does (ADR-028, amendment 2026-12-04).
/// `testLineMessages`: `messages` on the `test` lines of `runTests` (al-runner issue 9984); `executeCodeWithSourcePaths`:
/// `execute` with `code` and `sourcePaths` (issue 9987); `announcePhases`: the `runTests` field (issue 10244); `listTests`: the command (issue 10245);
/// `cancelStopsRunningTest`: `cancel` stops the running test of a `runTests` (issue 10247); `testsExact`: the
/// `runTests` field (issue 10248); `executeCompilationErrors`: `compilationErrors` on `execute` (issue 10250);
/// `absoluteCompilationErrorFiles`: `file` in `compilationErrors` is absolute (issue 10251);
/// `compileErrorsBeforeNoTest`: exit 6 is decided after the setup and the compile, so a setup error or exit 3 wins over it
/// (issue 10252); `testLineFrames`: `frames` on the `test` line of a failed test of `runTests`, and on a failed test
/// of `execute` (issue 9985); `capturedAssignedField`: `field` and `fieldValue` on a `capturedValues` record of a
/// statement that assigns one field of a record (ADR-030, amendment 2026-12-13); `recordWrites`: the `recordEvents` field of
/// `runTests` and `execute`, with events of kind `write` (issue 10894); `recordTransactionEnds`: events of kind
/// `transactionEnd` in that list (issue 10894 part 3); `recordLoads`: events of kind `load` in that list (issue 10894
/// part 2); `profileRecordOperations`: `alRunner.recordOperations` in the files of `profile`
/// (issue 10781).
const CAPABILITIES: &[&str] = &[
    "testLineMessages",
    "executeCodeWithSourcePaths",
    "announcePhases",
    "listTests",
    "cancelStopsRunningTest",
    "testsExact",
    "executeCompilationErrors",
    "absoluteCompilationErrorFiles",
    "compileErrorsBeforeNoTest",
    "testLineFrames",
    "capturedAssignedField",
    "recordWrites",
    "recordTransactionEnds",
    "recordLoads",
    "profileRecordOperations",
];

fn out(v: &Value) {
    let mut o = std::io::stdout().lock();
    let _ = writeln!(o, "{v}");
    let _ = o.flush();
}

fn error(message: impl Into<String>) {
    out(&json!({ "error": message.into() }));
}

enum Input {
    Line(String),
    Eof,
}

/// A run is in progress, and a `cancel` or the end of input asks it to stop (the running test too).
#[derive(Default)]
struct Flags {
    running: AtomicBool,
    cancel: Arc<AtomicBool>,
    /// The request asked for a `started` line, and it was not written yet.
    announce: AtomicBool,
    /// The request in progress asked for a `phase` line as each phase starts (`announcePhases`).
    phases: AtomicBool,
    /// The ids of the entries of the request in progress (`entries`), which its `test` lines carry.
    entry_ids: std::sync::Mutex<Vec<Value>>,
}

/// Reads stdin on a thread of its own: `cancel` is answered here, at once, also while a run keeps the main thread busy;
/// everything else is queued for the main loop.
fn reader(flags: Arc<Flags>) -> mpsc::Receiver<Input> {
    let (tx, rx) = mpsc::channel();
    std::thread::spawn(move || {
        let stdin = std::io::stdin();
        for line in stdin.lock().lines() {
            let Ok(line) = line else { break };
            if line.trim().is_empty() {
                continue;
            }
            let command = serde_json::from_str::<Value>(&line)
                .ok()
                .and_then(|v| v["command"].as_str().map(str::to_ascii_lowercase));
            match command.as_deref() {
                Some("cancel") => {
                    let running = flags.running.load(Ordering::SeqCst);
                    if running {
                        flags.cancel.store(true, Ordering::SeqCst);
                    }
                    out(&json!({ "type": "ack", "command": "cancel", "noop": !running }));
                    continue;
                }
                // The run in progress stops, then the loop sees the request.
                Some("shutdown") => flags.cancel.store(true, Ordering::SeqCst),
                _ => {}
            }
            if tx.send(Input::Line(line)).is_err() {
                return;
            }
        }
        flags.cancel.store(true, Ordering::SeqCst);
        let _ = tx.send(Input::Eof);
    });
    rx
}

pub fn serve(daemon: &[String]) -> Result<(), String> {
    let base = daemon_args(daemon)?;
    // Read once: a bad cap stops the server before it is ready, and every request uses these (al-runner issue 9174).
    let login_replay = Some(run::LoginReplay::read()?);
    let flags = Arc::new(Flags::default());
    let rx = reader(flags.clone());
    let ids = flags.clone();
    let mut ctx = WarmCtx {
        cancel: Some(flags.cancel.clone()),
        on_test: Some(Arc::new(
            move |e: al_testrun::events::TestEvent, captured: Option<Value>| {
                crate::dev_endpoint_ui::warnings_of(e.codeunit, &e.test, &e.ui_answered)
                    .iter()
                    .for_each(|w| eprintln!("{w}"));
                let mut line = event_line(&e);
                if let Some(k) = e.entry {
                    let id = ids.entry_ids.lock().ok().and_then(|v| v.get(k).cloned());
                    line.insert("entry".into(), id.unwrap_or(json!(k)));
                }
                // What the test's code did (`captureValues`, `iterationTracking`): the values, loops and tagged messages
                // are part of the line (al-runner issue 9984), and so are the frames of a failure (`run::line_extras`).
                if let Some(Value::Object(c)) = captured {
                    copy_capture(&mut line, &c);
                    if let Some(m) = c.get("messages") {
                        line.insert("messages".into(), m.clone());
                    }
                }
                out(&Value::Object(line));
            },
        )),
        on_start: Some({
            let flags = flags.clone();
            Arc::new(move |codeunit: u32, test: &str| {
                if flags.announce.swap(false, Ordering::SeqCst) {
                    out(&json!({ "type": "started", "codeunit": codeunit, "test": test }));
                }
            })
        }),
        on_phase: Some({
            let flags = flags.clone();
            Arc::new(move |p: Phase| {
                if flags.phases.load(Ordering::SeqCst) {
                    out(&phase_line(p));
                }
            })
        }),
        login_replay,
        ..WarmCtx::default()
    };
    crate::run::keep_backups();
    // A stop signal waits for the pending workspace layer writes too (issue 9232).
    crate::serve_stop::install();
    out(&json!({ "ready": true }));
    let mut n = 0u64;
    while let Ok(Input::Line(line)) = rx.recv() {
        let request: Value = match serde_json::from_str(&line) {
            Ok(v) => v,
            Err(e) => {
                error(format!("not a JSON object: {e}"));
                continue;
            }
        };
        let Some(fields) = request.as_object() else {
            error("a request is a JSON object");
            continue;
        };
        let command = fields
            .get("command")
            .and_then(Value::as_str)
            .unwrap_or("")
            .to_ascii_lowercase();
        match command.as_str() {
            "shutdown" => {
                // The reply waits for the pending workspace layer writes (bounded): a client stops the server soon
                // after it, and the entry would be lost (issue 9232).
                crate::serve_stop::finish_writes("shutdown", "replying now; the write goes on until the server exits");
                out(&json!({ "status": "shutting down" }));
                eprintln!("[server] request {} done", n + 1);
                return Ok(());
            }
            "runtests" => run_tests(&base, fields, &mut ctx, &flags),
            "execute" => execute(&base, fields, &mut ctx, &flags),
            "listtests" => list_tests(&base, fields, &mut ctx),
            "capabilities" => capabilities(fields),
            "" => error("a request needs a `command`"),
            other => error(format!("unknown command `{other}`")),
        }
        // The workspace layer entries of the request's compile are written now, after its response (ADR-022 amendment
        // 2026-11-15, decision 6).
        al_testrun::workspace_cache::start_writes();
        n += 1;
        eprintln!("[server] request {n} done");
    }
    Ok(())
}

/// The `test` line of a test that finished, before the entry and the captured values are added: the row of the `--output-json`
/// document ([`crate::output::test_row`]).
fn event_line(e: &al_testrun::events::TestEvent) -> Map<String, Value> {
    test_line(crate::output::test_row(e.into()))
}

/// The `al-runner test` options of the daemon, as the template of every request's.
fn daemon_args(daemon: &[String]) -> Result<TestArgs, String> {
    let (rest, store) = crate::args::split_affected_store(daemon)?;
    let mut probe = vec!["test".to_string(), "APP".to_string()];
    probe.extend(rest);
    match crate::args::parse(probe)? {
        Command::Test(t) => Ok(TestArgs {
            affected_store: store,
            ..*t
        }),
        _ => Err("al-runner serve: options of `al-runner test` only".into()),
    }
}

fn string_list(fields: &Map<String, Value>, name: &str) -> Result<Vec<String>, String> {
    match fields.get(name) {
        None | Some(Value::Null) => Ok(Vec::new()),
        Some(Value::Array(a)) => a
            .iter()
            .map(|v| {
                v.as_str()
                    .map(String::from)
                    .ok_or_else(|| format!("`{name}` holds only strings"))
            })
            .collect(),
        Some(_) => Err(format!("`{name}` is a list of strings")),
    }
}

/// The `test` selection of a request or an entry: one text, as in v2's protocol (`string? Test`). A list or another
/// value is an error, as a non-list `excludeTests` is (al-runner issue 5702: a list was ignored and every test ran).
fn test_filter(fields: &Map<String, Value>) -> Result<Option<String>, String> {
    match fields.get("test") {
        None | Some(Value::Null) => Ok(None),
        Some(Value::String(t)) => Ok(Some(t.clone()).filter(|t| !t.is_empty())),
        Some(_) => Err(
            "`test` is a text (one pattern); select several tests with `entries` or exclude with `excludeTests`".into(),
        ),
    }
}

/// `testTimeoutSecs` of a request or an entry (al-runner issue 8125): the test time limit in seconds, as
/// `--test-timeout-secs` (`0`: no limit). `None`: not given.
fn test_timeout_secs(fields: &Map<String, Value>) -> Result<Option<u64>, String> {
    match fields.get("testTimeoutSecs") {
        None | Some(Value::Null) => Ok(None),
        Some(v) => v
            .as_u64()
            .map(Some)
            .ok_or_else(|| format!("`testTimeoutSecs` is a whole number of seconds (0: no limit), not `{v}`")),
    }
}

fn flag(fields: &Map<String, Value>, name: &str) -> Result<bool, String> {
    match fields.get(name) {
        None | Some(Value::Null) => Ok(false),
        Some(Value::Bool(b)) => Ok(*b),
        Some(_) => Err(format!("`{name}` is true or false")),
    }
}

/// The `coverage` field of `runTests` and `execute`: whether statements are counted, and whether the `coverage` list
/// holds only those that ran (`"hit"`, issues 8244 and 9983) rather than every statement with its runs.
fn coverage_field(fields: &Map<String, Value>) -> Result<(bool, bool), String> {
    match fields.get("coverage") {
        None | Some(Value::Null) => Ok((false, false)),
        Some(Value::Bool(b)) => Ok((*b, false)),
        Some(Value::String(s)) if s == "hit" => Ok((true, true)),
        Some(_) => Err("`coverage` is true, false or \"hit\"".into()),
    }
}

/// The fields the run adds to a test line (`capture::json`, and the frames of a failure, `run::with_frames`), on
/// `runTests` and `execute` alike. The tagged `messages` are not among them: a `runTests` test line carries its own,
/// `execute` puts them on its response.
const LINE_CAPTURE: [&str; 8] = [
    "capturedValues",
    "loops",
    "capturedValuesTruncated",
    "recordEvents",
    "recordEventsTruncated",
    "recordLoadsTruncated",
    "transactionEndsTruncated",
    "frames",
];

/// Copies the `LINE_CAPTURE` fields of a test's capture onto its line.
fn copy_capture(line: &mut Map<String, Value>, capture: &Map<String, Value>) {
    for key in LINE_CAPTURE {
        if let Some(v) = capture.get(key) {
            line.insert(key.into(), v.clone());
        }
    }
}

/// The `al-runner test` arguments for a request, and the warnings the request earns.
fn request_args(base: &TestArgs, fields: &Map<String, Value>) -> Result<(TestArgs, Vec<String>), String> {
    let mut warnings = Vec::new();
    for key in fields.keys() {
        if OTHER_COMMAND.contains(&key.as_str()) {
            warnings.push(format!("`{key}` is read by `execute` only; `runTests` ignores it"));
        } else if !RUN_TESTS_FIELDS.contains(&key.as_str()) {
            return Err(format!("unknown field `{key}` for runTests"));
        }
    }
    let mut a = base.clone();
    a.apps = source_paths(fields)?;
    a.package_caches
        .extend(string_list(fields, "packagePaths")?.into_iter().map(PathBuf::from));
    if let Some(t) = test_filter(fields)? {
        a.filters.push(t);
    }
    // Al-runner issue 10248: `testsExact` is `--test-exact` for one request.
    a.exact.extend(string_list(fields, "testsExact")?);
    a.excludes.extend(string_list(fields, "excludeTests")?);
    a.excludes_exact.extend(string_list(fields, "excludeTestsExact")?);
    if let Some(i) = fields.get("testIsolation").and_then(Value::as_str) {
        // `required`: each test codeunit under its own RequiredTestIsolation, as BC's TestRunnerHub runs it on BC 28 and
        // later (`al-runner test --isolation required`).
        a.required_isolation = i.eq_ignore_ascii_case("required");
        a.isolation = match i.to_ascii_lowercase().as_str() {
            "codeunit" => Some(al_testrun::isolation::TestIsolation::Codeunit),
            "test" => Some(al_testrun::isolation::TestIsolation::Function),
            "disabled" => Some(al_testrun::isolation::TestIsolation::Disabled),
            "required" => None,
            _ => {
                return Err(format!(
                    "`testIsolation` is codeunit, test, disabled or required, not `{i}`"
                ));
            }
        };
    }
    match fields.get("testRunner") {
        None | Some(Value::Null) => {}
        Some(Value::String(r)) => {
            a.test_runner =
                Some(crate::args::parse_test_runner(r).map_err(|e| e.replace("--test-runner", "`testRunner`"))?);
        }
        Some(_) => return Err("`testRunner` is a codeunit id as text or `builtin`".into()),
    }
    // ADR-074: `testDriver` is `--test-driver` for one request.
    match fields.get("testDriver") {
        None | Some(Value::Null) => {}
        Some(Value::String(d)) => {
            a.test_driver =
                Some(crate::args::parse_test_driver(d).map_err(|e| e.replace("--test-driver", "`testDriver`"))?);
        }
        Some(_) => return Err("`testDriver` is `bc-linux` or `bccontainerhelper`".into()),
    }
    (a.coverage, a.coverage_hit_only) = coverage_field(fields)?;
    a.coverage |= flag(fields, "perTestCoverage")?;
    a.profile = crate::profile::from_json(fields.get("profile").unwrap_or(&Value::Null))?;
    a.capture = al_vm::CaptureConfig {
        values: flag(fields, "captureValues")?,
        loops: flag(fields, "iterationTracking")?,
        events: flag(fields, "recordEvents")?,
    };
    if let Some(u) = fields
        .get("serverUrl")
        .and_then(Value::as_str)
        .filter(|u| !u.is_empty())
    {
        a.server_url = Some(al_host::check_server_url(u).map_err(|e| format!("`serverUrl`: {e}"))?);
    }
    // ADR-060: `license`, the request's `--license FILE`.
    match fields.get("license") {
        None | Some(Value::Null) => {}
        Some(Value::String(p)) if !p.is_empty() => a.license = Some(PathBuf::from(p)),
        Some(_) => return Err("`license` is the path of a .bclicense file".into()),
    }
    // Issue 7775: `companies` is `--companies` for one request; absent, the server's.
    match fields.get("companies") {
        None | Some(Value::Null) => {}
        Some(Value::String(c)) => {
            a.companies = Some(al_host::Companies::parse(c).map_err(|e| format!("`companies` {e}"))?);
            a.companies_from_request = true;
        }
        Some(_) => {
            return Err(
                "`companies` is a text: company names, comma separated, the session company first, or `all`".into(),
            );
        }
    }
    // ADR-051 decision 1: `tdd` turns stubs on for this request; absent, the server's `--tdd` decides.
    if !matches!(fields.get("tdd"), None | Some(Value::Null)) {
        a.tdd = flag(fields, "tdd")?;
    }
    // Issue 5611: only the selected tests of a codeunit run, as `--run-selected-only`.
    if !matches!(fields.get("runSelectedOnly"), None | Some(Value::Null)) {
        a.run_selected_only = flag(fields, "runSelectedOnly")?;
    }
    // Issue 7207: a plain `test` that picks one test runs it alone, as an entry does (not in v2, not in the CLI).
    a.single_test_alone = true;
    // Issue 5996: tests that lower their own permissions run with every access granted, as `--ignore-permission-mock`.
    a.ignore_permission_mock = flag(fields, "ignorePermissionMock")?;
    // Issue 7517: absent, the server's `--skip-after-timeout`.
    if fields.get("skipAfterTimeout").is_some_and(|v| !v.is_null()) {
        a.skip_after_timeout = flag(fields, "skipAfterTimeout")?;
    }
    // Issue 8210: absent, the server's `--stop-after-first-failure`.
    if fields.get("stopAfterFirstFailure").is_some_and(|v| !v.is_null()) {
        a.stop_after_first_failure = flag(fields, "stopAfterFirstFailure")?;
    }
    // Issue 9213: absent or `null`, the server's `--stop-after-timeout`.
    if fields.get("stopAfterTimeout").is_some_and(|v| !v.is_null()) {
        a.stop_after_timeout = flag(fields, "stopAfterTimeout")?;
    }
    // Issue 8125: absent, the server's `--test-timeout-secs` or environment variable (`run::test_timeout_secs`).
    if let Some(n) = test_timeout_secs(fields)? {
        a.test_timeout_secs = Some(n);
    }
    // Issue 3697: UI calls no handler takes get the dev-endpoint runner's answer, as `--dev-endpoint-ui`.
    a.dev_endpoint_ui = flag(fields, "devEndpointUi")?;
    // Issue 7564: the test session has no client, as `--no-client`.
    a.no_client = flag(fields, "noClient")?;
    // Issue 7143: the service-tier setting DisableWriteInsideTryFunctions is off, as `--allow-write-in-try-functions`.
    a.allow_write_in_try_functions = flag(fields, "allowWriteInTryFunctions")?;
    // ADR-070: BC's order, as `--strict-order`.
    a.strict_order = flag(fields, "strictOrder")?;
    // ADR-066 amendment 6: `testSuites` is the path of a suites file, as `--test-suites FILE`.
    a.test_suites = match fields.get("testSuites") {
        None | Some(Value::Null) => None,
        Some(Value::String(p)) if !p.is_empty() => Some(PathBuf::from(p)),
        Some(_) => return Err("`testSuites` is the path of a test suites file".into()),
    };
    // Owner decision 2026-11-08: `maxMemory` caps this request's memory, as `--max-memory`; absent, the server's.
    if let Some(v) = fields.get("maxMemory").filter(|v| !v.is_null()) {
        a.max_memory =
            Some(v.as_str().ok_or("`maxMemory` is a size such as \"6G\"").and_then(|t| {
                crate::memory_budget::parse_size(t).map_err(|_| "`maxMemory` is a size such as \"6G\"")
            })?);
    }
    // Issue 7169: "Published As" of a dependency by another publisher is Global, as `--dependencies-published-global`.
    a.dependencies_published_global = flag(fields, "dependenciesPublishedGlobal")?;
    // ADR-062 section 5: `permissions: "off"` is `--permissions off`.
    a.permissions_off = match fields.get("permissions") {
        None | Some(Value::Null) => false,
        Some(Value::String(v)) if v.eq_ignore_ascii_case("on") => false,
        Some(Value::String(v)) if v.eq_ignore_ascii_case("off") => true,
        Some(_) => return Err("`permissions` is \"on\" or \"off\"".into()),
    };
    // ADR-050 decision 1: `affectedOnly` runs the test codeunits a change since the stored result can affect.
    a.affected = flag(fields, "affectedOnly")?;
    a.include_failing = flag(fields, "includeFailing")?;
    a.strict_environment = flag(fields, "strictEnvironment")?;
    if a.affected {
        for (set, field) in [
            (!a.filters.is_empty(), "test"),
            (!a.exact.is_empty(), "testsExact"),
            (!a.excludes.is_empty(), "excludeTests"),
            (!a.excludes_exact.is_empty(), "excludeTestsExact"),
        ] {
            if set {
                return Err(format!(
                    "`{field}` cannot be combined with `affectedOnly`: it selects the test codeunits itself, from the stored result of the last run"
                ));
            }
        }
    } else {
        for (set, field) in [
            (a.include_failing, "includeFailing"),
            (a.strict_environment, "strictEnvironment"),
        ] {
            if set {
                warnings.push(format!("`{field}` has no effect without `affectedOnly`"));
            }
        }
        a.include_failing = false;
        a.strict_environment = false;
    }
    // ADR-061 section 3: `seed` replays a run; a request without one gets the server's `--seed` or environment seed,
    // else a fresh one (`run::test_inner`). The warm slot's compile and install baseline do not depend on it.
    a.run_seed = None;
    match fields.get("seed") {
        None | Some(Value::Null) => {}
        Some(v) => {
            let n = v
                .as_i64()
                .and_then(|n| i32::try_from(n).ok())
                .filter(|n| *n >= 0)
                .ok_or_else(|| format!("`seed` is a whole number from 0 to 2147483647, not `{v}`"))?;
            a.seed = Some(n);
        }
    }
    a.quiet = true;
    Ok((a, warnings))
}

/// The `entries` of a `runTests` request (issue 5635): each entry's selection and resource texts, and its id (the
/// index when it has none).
fn entries_of(fields: &Map<String, Value>) -> Result<(Vec<run::Entry>, Vec<Value>), String> {
    let Some(v) = fields.get("entries").filter(|v| !v.is_null()) else {
        return Ok((Vec::new(), Vec::new()));
    };
    let list = v.as_array().ok_or("`entries` is a list of objects")?;
    for (field, why) in [
        ("test", "each entry has its own `test`"),
        ("testsExact", "each entry has its own `testsExact`"),
        ("excludeTests", "each entry has its own `excludeTests`"),
        ("excludeTestsExact", "each entry has its own `excludeTestsExact`"),
        ("affectedOnly", "it is not supported with entries"),
        ("coverage", "coverage is not supported with entries"),
        ("perTestCoverage", "coverage is not supported with entries"),
    ] {
        if fields
            .get(field)
            .is_some_and(|v| !v.is_null() && v != &Value::Bool(false))
        {
            return Err(format!("`{field}` cannot be combined with `entries`: {why}"));
        }
    }
    if list.is_empty() {
        return Err("`entries` needs at least one entry".into());
    }
    let mut entries = Vec::new();
    let mut ids = Vec::new();
    for (k, e) in list.iter().enumerate() {
        let e = e.as_object().ok_or("`entries` is a list of objects")?;
        if let Some(key) = e.keys().find(|key| !ENTRY_FIELDS.contains(&key.as_str())) {
            return Err(format!("unknown field `{key}` in an entry of `entries`"));
        }
        let id = match e.get("id") {
            None | Some(Value::Null) => json!(k),
            Some(id @ (Value::String(_) | Value::Number(_))) => id.clone(),
            Some(_) => return Err("the `id` of an entry is a text or a number".into()),
        };
        // Al-runner issue 5703: the answers of two entries with one id cannot be told apart.
        if ids.iter().any(|seen| id_key(seen) == id_key(&id)) {
            return Err(format!(
                "more than one entry has the `id` {id}: each entry needs its own id (the default id is the entry's index)"
            ));
        }
        ids.push(id);
        let mut resources = std::collections::BTreeMap::new();
        if let Some(r) = e.get("resources").filter(|v| !v.is_null()) {
            let r = r
                .as_object()
                .ok_or("the `resources` of an entry is an object: resource name -> text")?;
            for (name, text) in r {
                let text = text
                    .as_str()
                    .ok_or_else(|| format!("the `resources` of an entry: the value of `{name}` is not a text"))?;
                resources.insert(name.clone(), text.to_string());
            }
        }
        entries.push(run::Entry {
            filters: test_filter(e)?.into_iter().collect(),
            exact: string_list(e, "testsExact")?,
            excludes: string_list(e, "excludeTests")?,
            excludes_exact: string_list(e, "excludeTestsExact")?,
            resources,
            test_timeout_secs: test_timeout_secs(e)?,
            stop_group: stop_group(e)?,
        });
    }
    Ok((entries, ids))
}

/// The key of an entry's `id` or `stopGroup`: a text and a number that read alike are one key, as a client may key its
/// answers by text (al-runner issue 5703).
fn id_key(v: &Value) -> String {
    v.as_str().map_or_else(|| v.to_string(), String::from)
}

/// The `stopGroup` of an entry (issue 8210): a text or a number, keyed as `id_key`; absent or `null`: none.
fn stop_group(e: &Map<String, Value>) -> Result<Option<String>, String> {
    match e.get("stopGroup") {
        None | Some(Value::Null) => Ok(None),
        Some(g @ (Value::String(_) | Value::Number(_))) => Ok(Some(id_key(g))),
        Some(_) => Err("the `stopGroup` of an entry is a text or a number".into()),
    }
}

/// The `stopGroup`s of `entries` are all or none (issue 8210): a mix is refused, as an entry without a group has more
/// than one plausible reading there, and a refusal can be lifted later. Groups need a stop (`failure` or, issue 9213,
/// `timeout`: the request's field, or the server's option when it is absent): without one a group
/// changes nothing, so it is refused as a likely client mistake. The mix is checked first: it is wrong whatever the
/// stop.
fn stop_groups_checked(entries: &[run::Entry], failure: bool, timeout: bool) -> Result<(), String> {
    let grouped = entries.iter().filter(|e| e.stop_group.is_some()).count();
    if grouped > 0 && grouped < entries.len() {
        // Issue 9213: the tail names the stops that are on (`stop.rs` owns the words).
        let then = al_testrun::runtime::stop_triggers(failure, timeout);
        return Err(format!(
            "some entries have a `stopGroup` and some do not: give every entry one (an entry that stops alone gets a group of its own), or none ({then} then stops the whole request)"
        ));
    }
    if !(failure || timeout) && grouped > 0 {
        return Err("`stopGroup` needs `stopAfterFirstFailure` or `stopAfterTimeout` (or a server started with `--stop-after-first-failure` or `--stop-after-timeout`): without a stop a group changes nothing".into());
    }
    Ok(())
}

fn run_tests(base: &TestArgs, fields: &Map<String, Value>, ctx: &mut WarmCtx, flags: &Flags) {
    let (entries, ids) = match entries_of(fields) {
        Ok(x) => x,
        Err(e) => return error(e),
    };
    let (args, warnings) = match request_args(base, fields) {
        Ok(x) => x,
        Err(e) => return error(e),
    };
    if let Err(e) = stop_groups_checked(&entries, args.stop_after_first_failure, args.stop_after_timeout) {
        return error(e);
    }
    let phases = match flag(fields, "announcePhases") {
        Ok(p) => p,
        Err(e) => return error(e),
    };
    if let Ok(mut v) = flags.entry_ids.lock() {
        v.clone_from(&ids);
    }
    ctx.entries = entries;
    let (want_coverage, want_per_test) = (args.coverage, flag(fields, "perTestCoverage").unwrap_or(false));
    // A cancel that arrived while nothing ran was answered as a no-op: it does not stop the next run.
    flags.cancel.store(false, Ordering::SeqCst);
    flags
        .announce
        .store(flag(fields, "announceStart").unwrap_or(false), Ordering::SeqCst);
    flags.running.store(true, Ordering::SeqCst);
    ctx.report = None;
    ctx.used = None;
    ctx.timings = None;
    let started = std::time::Instant::now();
    flags.phases.store(phases, Ordering::SeqCst);
    if let Some(h) = &ctx.on_phase {
        h(Phase::Setup);
    }
    // A panic anywhere in a request ends the request, not the server; what is kept is dropped, as it may be inconsistent.
    let outcome = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| run::test_with(&args, Some(ctx))));
    flags.phases.store(false, Ordering::SeqCst);
    ctx.entries.clear();
    flags.running.store(false, Ordering::SeqCst);
    let cancelled = flags.cancel.swap(false, Ordering::SeqCst);
    match outcome {
        Err(p) => {
            ctx.runtime.clear();
            let msg = p
                .downcast_ref::<String>()
                .cloned()
                .or_else(|| p.downcast_ref::<&str>().map(|s| s.to_string()))
                .unwrap_or_default();
            error(format!("the run panicked (a runtime bug): {msg}"));
        }
        Ok(Err(e)) => error(e),
        Ok(Ok(code)) => {
            let Some(report) = ctx.report.take() else {
                return error("the run produced no report");
            };
            let doc = &report.doc;
            // ADR-028 item 7: a cancelled run (also one that `shutdown` or the end of input stopped) has exit code
            // 130, as in v2, whatever the tests that ran came to.
            let code = if cancelled { 130 } else { code };
            let mut warnings = warnings;
            warnings.extend(report.warnings.iter().cloned());
            let wall = started.elapsed();
            let mut summary = summary_head(doc, code);
            summary["cached"] = json!(ctx.used == Some(al_testrun::runtime::WarmUse::Reused));
            summary["wallSeconds"] = json!(wall.as_secs_f64());
            if let Some(t) = &ctx.timings {
                summary["timings"] = timings_json(t, wall);
            }
            if ctx.used == Some(al_testrun::runtime::WarmUse::Updated) {
                // Only the code of some routines changed: only those objects were compiled again.
                summary["incremental"] = json!(true);
            }
            if cancelled {
                summary["cancelled"] = json!(true);
            }
            // `--tdd` (ADR-051 decision 8): the stubbed counts and every stub of the program, as in `--output-json`;
            // the order mode of the request (ADR-070 step 4, `order_mode.rs`).
            for key in [
                "orderMode",
                "stubbed",
                "generatedStubs",
                "compilationErrors",
                "selection",
                "seed",
                "seedSource",
                "license",
                "skippedDependencies",
            ] {
                if let Some(v) = doc.get(key) {
                    summary[key] = v.clone();
                }
            }
            // ADR-066 amendment 12, decision 2: the order hints of the failed tests. The `test` lines stream before the
            // run's order analysis, so the hints come with the summary.
            if let Some(h) = order_hints(doc) {
                summary["orderHints"] = h;
            }
            // One summary per entry, in the order of the entries, before the summary of the request (issue 5635). An
            // entry's warnings are also the request's, with the entry's id (issue 5704).
            if let Some(counts) = doc.get("entries").and_then(Value::as_array) {
                for (k, c) in counts.iter().enumerate() {
                    let id = ids.get(k).cloned().unwrap_or(json!(k));
                    let mut line = json!({"type": "entrySummary", "entry": id});
                    for key in [
                        "exitCode", "passed", "flagged", "failed", "errors", "notRun", "total", "warnings",
                    ] {
                        if let Some(v) = c.get(key) {
                            line[key] = v.clone();
                        }
                    }
                    if let Some(pass) = ctx.timings.as_ref().and_then(|t| t.passes.get(k)) {
                        line["timings"] = json!({"resetMs": ms(pass.reset), "wallMs": ms(pass.wall)});
                        // The digest of the resource texts the entry's tests ran with, as installed for its run.
                        if let Some(h) = pass.resources_hash {
                            line["resourcesHash"] = json!(h.iter().map(|b| format!("{b:02x}")).collect::<String>());
                        }
                    }
                    for w in c["warnings"].as_array().into_iter().flatten().filter_map(Value::as_str) {
                        let shown = id.as_str().map_or_else(|| id.to_string(), String::from);
                        warnings.push(format!("entry `{shown}`: {w}"));
                    }
                    out(&line);
                }
            }
            if !warnings.is_empty() {
                summary["warnings"] = json!(warnings);
            }
            if let Some(cov) = &report.coverage {
                if want_coverage {
                    summary["coverage"] = cov["coverage"].clone();
                }
                if want_per_test {
                    summary["perTestCoverage"] = cov["perTestCoverage"].clone();
                }
            }
            if let Some(files) = crate::profile::take_written() {
                summary["profile"] = json!({ "files": files });
            }
            out(&summary);
        }
    }
}

/// The `phase` line of a phase that starts (`announcePhases`, al-runner issue 10244).
fn phase_line(p: Phase) -> Value {
    let mut line = json!({ "type": "phase", "phase": p.name() });
    if let Phase::Compile { incremental: true } = p {
        line["incremental"] = json!(true);
    }
    line
}

/// `capabilities` (al-runner issue 10243): the build and the protocol additions it has ([`CAPABILITIES`]).
fn capabilities(fields: &Map<String, Value>) {
    if let Some(k) = fields.keys().find(|k| *k != "command") {
        return error(format!("unknown field `{k}` for capabilities"));
    }
    out(&json!({
        "type": "capabilities",
        "version": crate::version::VERSION,
        "commit": crate::version::COMMIT,
        "protocolVersion": PROTOCOL_VERSION,
        "capabilities": CAPABILITIES,
    }));
}

/// `sourcePaths` of `runTests` and `listTests`: the apps under test, at least one.
fn source_paths(fields: &Map<String, Value>) -> Result<Vec<PathBuf>, String> {
    let sources = string_list(fields, "sourcePaths")?;
    if sources.is_empty() {
        return Err("`sourcePaths` needs at least one app folder".into());
    }
    Ok(sources.into_iter().map(PathBuf::from).collect())
}

/// `listTests` (al-runner issue 10245): the tests of the apps under `sourcePaths`, found as a run finds them
/// (`AppInput::test_codeunits`, the same scan), with where each procedure name starts; nothing is compiled or run. The
/// apps are read through the server's kept apps, as a run reads them. `packagePaths` is accepted, as `runTests` takes
/// it: tests of dependency apps are never run (ADR-013 decision 4), so it lists nothing.
fn list_tests(base: &TestArgs, fields: &Map<String, Value>, ctx: &mut WarmCtx) {
    if let Some(k) = fields.keys().find(|k| !LIST_TESTS_FIELDS.contains(&k.as_str())) {
        return error(format!("unknown field `{k}` for listTests"));
    }
    let read = source_paths(fields).and_then(|paths| {
        string_list(fields, "packagePaths")?;
        let inputs = crate::kept_apps::load(&paths, base.bc_version.as_deref(), Some(&mut ctx.apps))?;
        crate::apps::distinct_ids(&inputs)?;
        Ok(inputs)
    });
    let inputs = match read {
        Ok(i) => i,
        Err(e) => return error(e),
    };
    let cwd = std::env::current_dir().unwrap_or_default();
    let mut tests = Vec::new();
    for input in &inputs {
        for (file, text) in &input.source.files {
            for t in al_testrun::discover::test_procedures(text) {
                let mut line = crate::output::test_identity(t.codeunit, &t.codeunit_name, &t.name);
                line.insert(
                    "file".into(),
                    json!(crate::coverage::label(&input.path, file, &cwd).absolute),
                );
                line.insert("line".into(), json!(t.line));
                line.insert("column".into(), json!(t.column));
                tests.push(Value::Object(line));
            }
        }
    }
    out(&json!({ "type": "tests", "tests": tests }));
}

/// Milliseconds, to a tenth.
fn ms(d: std::time::Duration) -> f64 {
    (d.as_secs_f64() * 10_000.0).round() / 10.0
}

/// The start of the `summary` line of a `runTests` request: its exit code and the counts of the run's report `doc`.
fn summary_head(doc: &Value, code: u8) -> Value {
    json!({
        "type": "summary",
        "exitCode": code,
        "passed": doc["passed"], "flagged": doc["flagged"], "failed": doc["failed"], "errors": doc["errors"],
        "notRun": doc["notRun"], "total": doc["total"],
        "protocolVersion": PROTOCOL_VERSION,
    })
}

/// The `timings` of a summary (al-runner issue 5856): where the request spent its wall time `wall`, by phase. `otherMs`
/// is the rest (reading the request, the report, the output).
fn timings_json(t: &run::RequestTimings, wall: std::time::Duration) -> Value {
    let setup = t.setup.total();
    let known = setup + t.compile + t.engine + t.baseline + t.tests + t.coverage;
    let parts: serde_json::Map<String, Value> = t.setup.keyed().map(|(k, d)| (k.to_string(), json!(ms(d)))).collect();
    let mut v = json!({
        "setupMs": ms(setup),
        "setupParts": parts,
        "compileMs": ms(t.compile),
        "engineMs": ms(t.engine),
        "baselineMs": ms(t.baseline),
        "testsMs": ms(t.tests),
        "coverageMs": ms(t.coverage),
        "otherMs": ms(wall.saturating_sub(known)),
        // Al-runner issue 8211: sessions that took a login start, and the starts kept, over the requests of the engine.
        "loginReplays": t.login_replays,
        "loginStarts": t.login_starts,
    });
    if let Some(source) = t.baseline_source {
        v["baselineSource"] = json!(source);
    }
    if let Some(state) = t.test_data_index {
        v["testDataIndex"] = json!(state);
    }
    if t.engine_kept {
        v["engineKept"] = json!(true);
    }
    if let Some(state) = t.workspace_cache {
        v["workspaceCache"] = json!(state);
    }
    if t.passes.len() == 1 {
        v["resetMs"] = json!(ms(t.passes[0].reset));
    }
    v
}

/// The object keywords of AL: a `code` that starts with one (after white space and comments) is a whole object.
const OBJECT_KEYWORDS: &[&str] = &[
    "codeunit",
    "table",
    "tableextension",
    "page",
    "pageextension",
    "pagecustomization",
    "report",
    "reportextension",
    "query",
    "xmlport",
    "enum",
    "enumextension",
    "interface",
    "permissionset",
    "permissionsetextension",
    "profile",
    "controladdin",
    "entitlement",
    "dotnet",
];

/// Whether `code` is a declaration of an AL object (`// comments` and `/* comments */` first, then an object keyword),
/// as opposed to a list of statements.
fn is_object_declaration(code: &str) -> bool {
    let mut rest = code.trim_start_matches('\u{feff}');
    loop {
        rest = rest.trim_start();
        if let Some(after) = rest.strip_prefix("//") {
            rest = after.split_once('\n').map_or("", |(_, tail)| tail);
        } else if let Some(after) = rest.strip_prefix("/*") {
            rest = after.split_once("*/").map_or("", |(_, tail)| tail);
        } else {
            break;
        }
    }
    let word: String = rest.chars().take_while(|c| c.is_ascii_alphabetic()).collect();
    OBJECT_KEYWORDS.iter().any(|k| word.eq_ignore_ascii_case(k)) && rest[word.len()..].starts_with(char::is_whitespace)
}

/// The app id of the inline app a request with `code` runs.
const INLINE_APP_ID: &str = "6f3f1a4e-3d52-4c1e-9d4b-0a1c2e3f4a5b";
/// The id of the codeunit a statement list is wrapped in, unless another codeunit of the workspace has it
/// ([`settle_wrapper`]).
const WRAPPER_ID: u32 = 50100;

/// What the inline app of a request with `code` and `sourcePaths` takes from the apps under `sourcePaths` (issue
/// 9987): a dependency on each, so the inline object can name their objects, and their highest `platform` and
/// `application`. Without `sourcePaths` it is empty.
#[derive(Default)]
struct SourceApps {
    dependencies: Vec<Value>,
    platform: Option<al_deps::version::Version>,
    application: Option<al_deps::version::Version>,
}

impl SourceApps {
    /// Reads the apps `paths` through the server's kept apps (`kept_apps.rs`), so the run that follows reads none of them
    /// again.
    fn read(a: &TestArgs, paths: &[PathBuf], ctx: &mut WarmCtx) -> Result<SourceApps, String> {
        let mut s = SourceApps::default();
        for input in crate::kept_apps::load(paths, a.bc_version.as_deref(), Some(&mut ctx.apps))? {
            let j = &input.json;
            s.dependencies.push(json!({
                "id": j.id, "name": j.name, "publisher": j.publisher, "version": j.version.to_string(),
            }));
            s.platform = s.platform.max(j.platform);
            s.application = s.application.max(j.application);
        }
        Ok(s)
    }
}

/// The id of the codeunit a statement list is wrapped in when `taken` (the codeunits of the other apps of the
/// workspace) has [`WRAPPER_ID`]: the lowest id of the inline app's range (50000-99999) that `taken` does not have.
fn wrapper_id(taken: &std::collections::BTreeSet<u32>) -> Result<u32, String> {
    (std::iter::once(WRAPPER_ID).chain(50000..=99999))
        .find(|id| !taken.contains(id))
        .ok_or_else(|| "the workspace takes every codeunit id of 50000-99999: send `code` as a whole object".into())
}

/// The text of the inline app's one file: `code` as it is when it declares an object, else wrapped in codeunit `id`.
fn inline_source(code: &str, id: u32) -> String {
    if is_object_declaration(code) {
        code.to_string()
    } else {
        format!(
            "codeunit {id} \"AL Runner Inline Execute\"\n{{\n    trigger OnRun()\n    begin\n{code}\n    end;\n}}\n"
        )
    }
}

/// The folder of the inline app a request with `code` runs, written fresh: an `app.json` and one file
/// ([`inline_source`], a statement list in codeunit [`WRAPPER_ID`]). The app depends on the apps under `sourcePaths`
/// and takes their `platform` and `application` ([`SourceApps`]). Without either, and without Microsoft's apps in
/// sight, the app has no dependencies (it runs at once); with `--bc-version`, `--dep`, `--package-cache` or
/// `packagePaths` it is built for that BC version and sees the Base Application.
fn inline_app(
    code: &str,
    sources: &SourceApps,
    with_microsoft: bool,
    bc_version: Option<&str>,
) -> Result<PathBuf, String> {
    let dir = std::env::temp_dir().join(format!("al-runner-execute-{}", std::process::id()));
    std::fs::create_dir_all(&dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    let mut app = json!({
        "id": INLINE_APP_ID,
        "name": "AL Runner Inline Execute",
        "publisher": "AL Runner",
        "version": "1.0.0.0",
        "idRanges": [{ "from": 50000, "to": 99999 }],
    });
    let major = with_microsoft.then(|| {
        let major = bc_version
            .and_then(|v| v.split('.').next())
            .filter(|m| m.chars().all(|c| c.is_ascii_digit()) && !m.is_empty())
            .unwrap_or("27");
        format!("{major}.0.0.0")
    });
    for (key, of_sources) in [("platform", sources.platform), ("application", sources.application)] {
        if let Some(v) = of_sources.map(|v| v.to_string()).or_else(|| major.clone()) {
            app[key] = json!(v);
        }
    }
    if !sources.dependencies.is_empty() {
        app["dependencies"] = json!(sources.dependencies);
    }
    std::fs::write(dir.join("app.json"), app.to_string()).map_err(|e| e.to_string())?;
    std::fs::write(dir.join("Inline.al"), inline_source(code, WRAPPER_ID)).map_err(|e| e.to_string())?;
    Ok(dir)
}

/// A statement list with apps under `sourcePaths` (issue 9987, review): the request is compiled with its own runs
/// ([`WarmCtx::compile_only`]), and the wrapper is written again when its id is not the one [`wrapper_id`] gives for
/// the codeunits of the other apps of that compile, dependency packages included. The run that follows takes that
/// compile (issue 10393). The compile is made with the id of the last request ([`WarmCtx::wrapper_id`]), so a moved
/// wrapper compiles twice only the first time; the id the run gets always comes from this compile. A compile that fails
/// or panics here is left to that run to report.
fn settle_wrapper(a: &TestArgs, dir: &std::path::Path, code: &str, ctx: &mut WarmCtx) -> Result<(), String> {
    let write = |id: u32| std::fs::write(dir.join("Inline.al"), inline_source(code, id)).map_err(|e| e.to_string());
    let first = ctx.wrapper_id.unwrap_or(WRAPPER_ID);
    write(first)?;
    ctx.compile_only = true;
    let compiled = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| run::test_with(a, Some(ctx))));
    ctx.compile_only = false;
    if compiled.is_err() {
        ctx.runtime.clear();
        return Ok(());
    }
    let Some(c) = ctx.runtime.compiled() else {
        return Ok(());
    };
    let program = &c.lowered().program;
    let inline = program
        .apps
        .iter()
        .position(|app| app.id.eq_ignore_ascii_case(INLINE_APP_ID));
    let taken: std::collections::BTreeSet<u32> = (program.objects.heads().iter())
        .filter(|h| h.kind == al_ir::ObjKind::Codeunit && Some(h.app as usize) != inline)
        .filter_map(|h| h.id)
        .collect();
    let id = wrapper_id(&taken)?;
    if id != first {
        write(id)?;
    }
    ctx.wrapper_id = Some(id);
    Ok(())
}

/// `execute`: the `OnRun` trigger of one codeunit per app (the lowest object id, one that declares no test first), or of
/// the inline `code` only, compiled with the apps under `sourcePaths` as its dependencies when it has them, run in the
/// warm process. One answer line without a `type`, like v2's.
fn execute(base: &TestArgs, fields: &Map<String, Value>, ctx: &mut WarmCtx, flags: &Flags) {
    let mut warnings = Vec::new();
    for key in fields.keys() {
        if !EXECUTE_FIELDS.contains(&key.as_str()) {
            if RUN_TESTS_FIELDS.contains(&key.as_str()) {
                warnings.push(format!("`{key}` is read by `runTests` only; `execute` ignores it"));
            } else {
                return error(format!("unknown field `{key}` for execute"));
            }
        }
    }
    let code = match fields.get("code") {
        None | Some(Value::Null) => None,
        Some(Value::String(c)) => Some(c.clone()),
        Some(_) => return error("`code` is a string"),
    };
    let sources = match string_list(fields, "sourcePaths") {
        Ok(s) => s,
        Err(e) => return error(e),
    };
    if code.is_none() && sources.is_empty() {
        return error("`execute` needs `sourcePaths` or `code`");
    }
    let mut a = base.clone();
    match string_list(fields, "packagePaths") {
        Ok(p) => a.package_caches.extend(p.into_iter().map(PathBuf::from)),
        Err(e) => return error(e),
    }
    let inline = code.is_some();
    let mut wrapped: Option<PathBuf> = None;
    let sources: Vec<PathBuf> = sources.into_iter().map(PathBuf::from).collect();
    a.apps = match &code {
        // Inline code: the apps under `sourcePaths`, then the inline app, whose `OnRun` alone runs (issue 9987).
        Some(code) => {
            let with_microsoft = a.bc_version.is_some() || !a.deps.is_empty() || !a.package_caches.is_empty();
            let read = (!sources.is_empty())
                .then(|| SourceApps::read(&a, &sources, ctx))
                .transpose();
            let dir =
                read.and_then(|s| inline_app(code, &s.unwrap_or_default(), with_microsoft, a.bc_version.as_deref()));
            match dir {
                Ok(dir) => {
                    // A statement list over apps: its wrapper's id is settled on their compile below.
                    wrapped = (!sources.is_empty() && !is_object_declaration(code)).then(|| dir.clone());
                    a.scratch_runs = crate::args::ScratchRuns::Only(dir.clone());
                    sources.into_iter().chain([dir]).collect()
                }
                Err(e) => return error(e),
            }
        }
        None => sources,
    };
    if let Some(i) = fields.get("testIsolation").and_then(Value::as_str) {
        if !["codeunit", "test", "disabled", "required"].contains(&i.to_ascii_lowercase().as_str()) {
            return error(format!(
                "`testIsolation` is codeunit, test, disabled or required, not `{i}`"
            ));
        }
        warnings.push("`testIsolation` has no effect on `execute`: one OnRun trigger runs".into());
    }
    // One parser of `coverage` for `runTests` and `execute` (al-runner issue 9983).
    let ((covered, hit_only), want_per_test) = match (coverage_field(fields), flag(fields, "perTestCoverage")) {
        (Ok(c), Ok(p)) => (c, p),
        (Err(e), _) | (_, Err(e)) => return error(e),
    };
    let want_coverage = covered || want_per_test;
    a.coverage = want_coverage;
    a.coverage_hit_only = hit_only;
    a.capture = al_vm::CaptureConfig {
        values: flag(fields, "captureValues").unwrap_or(false),
        loops: flag(fields, "iterationTracking").unwrap_or(false),
        events: flag(fields, "recordEvents").unwrap_or(false),
    };
    a.quiet = true;
    a.execute = true;
    // `execute` runs no tests, so `tdd` (of the request, with a warning above, or of the server) does nothing here.
    a.tdd = false;
    flags.cancel.store(false, Ordering::SeqCst);
    flags
        .announce
        .store(flag(fields, "announceStart").unwrap_or(false), Ordering::SeqCst);
    flags.running.store(true, Ordering::SeqCst);
    ctx.report = None;
    ctx.used = None;
    // The answer is one line: no `test` line is streamed.
    let streaming = ctx.on_test.take();
    if let (Some(dir), Some(code)) = (&wrapped, &code) {
        if let Err(e) = settle_wrapper(&a, dir, code, ctx) {
            ctx.on_test = streaming;
            flags.running.store(false, Ordering::SeqCst);
            return error(e);
        }
    }
    let outcome = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| run::test_with(&a, Some(ctx))));
    ctx.on_test = streaming;
    flags.running.store(false, Ordering::SeqCst);
    let cancelled = flags.cancel.swap(false, Ordering::SeqCst);
    match outcome {
        Err(p) => {
            ctx.runtime.clear();
            let msg = p
                .downcast_ref::<String>()
                .cloned()
                .or_else(|| p.downcast_ref::<&str>().map(|s| s.to_string()))
                .unwrap_or_default();
            error(format!("the run panicked (a runtime bug): {msg}"));
        }
        Ok(Err(e)) => error(e),
        Ok(Ok(code_)) => {
            let Some(report) = ctx.report.take() else {
                return error("the run produced no report");
            };
            let mut tests = Vec::new();
            let mut tagged_messages: Vec<Value> = Vec::new();
            for (i, row) in report.doc["tests"].as_array().into_iter().flatten().enumerate() {
                let mut line = test_line(row.as_object().cloned().unwrap_or_default());
                line.remove("type");
                // An inline object is named by its own name: `X.OnRun`.
                if inline {
                    if let Some(name) = report.object_names.get(i) {
                        line.insert("name".into(), json!(format!("{name}.OnRun")));
                    }
                }
                if let Some(m) = report.messages.get(i).filter(|m| !m.is_empty()) {
                    line.insert("messages".into(), json!(m));
                }
                // What the code did. The tagged messages are the response's, not the test's.
                if let Some(Some(Value::Object(c))) = report.captured.get(i) {
                    copy_capture(&mut line, c);
                    if let Some(Value::Array(m)) = c.get("messages") {
                        tagged_messages.extend(m.iter().cloned());
                    }
                }
                tests.push(Value::Object(line));
            }
            // Code that does not compile: the errors and the warning of a `runTests` summary (al-runner issue 10250).
            let compile_errors = report.doc.get("compilationErrors");
            if compile_errors.is_some() {
                warnings.extend(report.warnings.iter().cloned());
            } else if tests.is_empty() {
                warnings.push("no codeunit with an OnRun trigger in the app".into());
            }
            let mut response = json!({ "exitCode": code_, "tests": tests });
            if let Some(errors) = compile_errors {
                response["compilationErrors"] = errors.clone();
            }
            if cancelled {
                response["cancelled"] = json!(true);
            }
            if a.capture.loops {
                response["messages"] = json!(tagged_messages);
            }
            if !warnings.is_empty() {
                response["warnings"] = json!(warnings);
            }
            if let Some(cov) = &report.coverage {
                if want_coverage {
                    response["coverage"] = cov["coverage"].clone();
                }
                if want_per_test {
                    response["perTestCoverage"] = cov["perTestCoverage"].clone();
                }
            }
            out(&response);
        }
    }
}

/// The `orderHints` of a `runTests` summary (ADR-066 amendment 12, decision 2): `{"name", "orderHint"}` for each test row
/// of the run's JSON document that has an `orderHint`; `None` when no test has one.
fn order_hints(doc: &Value) -> Option<Value> {
    let hints: Vec<Value> = doc["tests"]
        .as_array()
        .into_iter()
        .flatten()
        .filter_map(|t| t.get("orderHint").map(|h| json!({"name": t["name"], "orderHint": h})))
        .collect();
    (!hints.is_empty()).then(|| json!(hints))
}

/// A `test` line of v2: every field of the row of the JSON document (al-runner issue 7954: a key list here
/// dropped `flagged` and `uiAnswered`), with `stackFrames` split out of the stack text. `codeunit`,
/// `codeunitName` and `method` are on every line, as on the row: a method name may hold a dot, so `name` cannot be split
/// back (issue 5798).
fn test_line(row: Map<String, Value>) -> Map<String, Value> {
    let mut line = row;
    line.insert("type".into(), json!("test"));
    let frames: Option<Vec<Value>> = line
        .get("stackTrace")
        .and_then(Value::as_str)
        .map(|stack| stack.lines().map(|l| json!(l)).collect());
    if let Some(frames) = frames {
        line.insert("stackFrames".into(), Value::Array(frames));
    }
    line
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fields(v: Value) -> Map<String, Value> {
        v.as_object().unwrap().clone()
    }

    fn base() -> TestArgs {
        daemon_args(&["--define".into(), "S".into()]).unwrap()
    }

    /// Issue 9987: a statement list is wrapped in codeunit 50100 unless another codeunit of the workspace has it, then in
    /// the lowest free id of 50000-99999; with none free the request is an error.
    #[test]
    fn the_wrapper_codeunit_takes_50100_or_the_lowest_free_id() {
        let taken = |ids: std::ops::RangeInclusive<u32>| wrapper_id(&ids.collect());
        assert_eq!(wrapper_id(&Default::default()), Ok(50100));
        assert_eq!(taken(50100..=50100), Ok(50000));
        assert_eq!(taken(50000..=50100), Ok(50101));
        assert!(taken(50000..=99999).unwrap_err().contains("whole object"));
    }

    /// Issue 10393: a statement list over apps compiles once, with the runs of the request. Where an app has the id
    /// 50100, the first request compiles twice (the id is only known from a compile) and the next one not at all.
    #[test]
    fn a_statement_list_over_apps_compiles_once() {
        let root = std::env::temp_dir().join(format!("al-runner-compile-count-{}", std::process::id()));
        let app = root.join("app");
        std::fs::create_dir_all(&app).unwrap();
        std::fs::write(
            app.join("app.json"),
            json!({ "id": "7f1c0a52-9d7e-4a3b-8a55-2f0d6c1b9e11", "name": "Dep", "publisher": "T", "version": "1.0.0.0" })
                .to_string(),
        )
        .unwrap();
        let request = fields(json!({ "code": "Message('x');", "sourcePaths": [app.to_str().unwrap()] }));
        let mut ctx = WarmCtx::default();
        let flags = Flags::default();
        let mut compiles = |id: u32| {
            let source = format!("codeunit {id} \"Dep Unit\" {{ }}");
            std::fs::write(app.join("Dep.al"), source).unwrap();
            let before = ctx.runtime.compiles();
            execute(&base(), &request, &mut ctx, &flags);
            ctx.runtime.compiles() - before
        };
        assert_eq!([compiles(50001), compiles(50001)], [1, 0], "the wrapper keeps 50100");
        assert_eq!([compiles(50100), compiles(50100)], [2, 0], "the wrapper moves");
        assert_eq!(
            compiles(50001),
            2,
            "and back: the id comes from this compile, not from the request before"
        );
        std::fs::remove_dir_all(&root).unwrap();
    }

    #[test]
    fn code_that_starts_with_an_object_keyword_is_an_object_and_anything_else_is_statements() {
        for object in [
            "codeunit 50100 X { }",
            "  \n// a comment\n/* another\n one */\nTable 50101 T { }",
            "\u{feff}pageextension 50102 P extends \"Customer Card\" { }",
            "interface IFoo { }",
        ] {
            assert!(is_object_declaration(object), "{object}");
        }
        for statements in [
            "Message('hi');",
            "codeunitCount := 1;",
            "tableName := 'x';",
            "",
            "// only a comment",
            "var x: Integer; begin end;",
        ] {
            assert!(!is_object_declaration(statements), "{statements}");
        }
    }

    #[test]
    fn a_request_may_set_the_run_seed_and_a_bad_one_is_an_error() {
        let run = |v: Value| {
            request_args(
                &base(),
                &fields(json!({"command": "runTests", "sourcePaths": ["/a"], "seed": v})),
            )
        };
        assert_eq!(run(json!(4271833)).unwrap().0.seed, Some(4271833));
        assert_eq!(run(Value::Null).unwrap().0.seed, None);
        for bad in [json!(-1), json!(2147483648_i64), json!("7"), json!(1.5)] {
            assert!(run(bad).unwrap_err().contains("`seed`"));
        }
    }

    #[test]
    fn a_request_may_set_the_server_address_and_a_bad_one_is_an_error() {
        let (a, _) = request_args(
            &base(),
            &fields(json!({"command": "runTests", "sourcePaths": ["/a"], "serverUrl": "https://bc.example/BC/"})),
        )
        .unwrap();
        assert_eq!(a.server_url.as_deref(), Some("https://bc.example/BC/"));
        let e = request_args(
            &base(),
            &fields(json!({"command": "runTests", "sourcePaths": ["/a"], "serverUrl": "nope"})),
        )
        .unwrap_err();
        assert!(e.contains("serverUrl"), "{e}");
        let (a, _) = request_args(&base(), &fields(json!({"command": "runTests", "sourcePaths": ["/a"]}))).unwrap();
        assert!(a.server_url.is_none());
    }

    /// ADR-060: `license` is the request's `--license FILE`.
    #[test]
    fn the_license_field_names_the_license_file() {
        let (a, _) = request_args(
            &base(),
            &fields(json!({"command": "runTests", "sourcePaths": ["/a"], "license": "/l/Dev.bclicense"})),
        )
        .unwrap();
        assert_eq!(a.license.as_deref(), Some(std::path::Path::new("/l/Dev.bclicense")));
        let (a, _) = request_args(&base(), &fields(json!({"command": "runTests", "sourcePaths": ["/a"]}))).unwrap();
        assert!(a.license.is_none());
        let e = request_args(
            &base(),
            &fields(json!({"command": "runTests", "sourcePaths": ["/a"], "license": 5})),
        )
        .unwrap_err();
        assert!(e.contains("`license`"), "{e}");
    }

    #[test]
    fn a_run_request_becomes_the_arguments_of_a_test_run() {
        let f = fields(json!({
            "command": "runTests", "sourcePaths": ["/a", "/b"], "packagePaths": ["/p"], "test": "Codeunit1.X",
            "excludeTests": ["Codeunit1.Y"], "testIsolation": "test", "coverage": true,
        }));
        let (a, w) = request_args(&base(), &f).unwrap();
        assert_eq!(a.apps, [PathBuf::from("/a"), PathBuf::from("/b")]);
        assert_eq!(a.package_caches, [PathBuf::from("/p")]);
        assert_eq!(a.defines, ["S"]);
        assert_eq!(
            (a.filters.as_slice(), a.excludes.as_slice()),
            (&["Codeunit1.X".to_string()][..], &["Codeunit1.Y".to_string()][..])
        );
        assert_eq!(a.isolation, Some(al_testrun::isolation::TestIsolation::Function));
        assert!(a.coverage && a.quiet);
        assert!(w.is_empty());
    }

    #[test]
    fn a_run_request_with_profile_profiles_the_run() {
        let f = fields(json!({
            "command": "runTests", "sourcePaths": ["/a"],
            "profile": {"path": "/tmp/p", "mode": "sampling", "intervalUs": 500},
        }));
        let (a, w) = request_args(&base(), &f).unwrap();
        let r = a.profile.unwrap();
        assert_eq!(r.path, PathBuf::from("/tmp/p"));
        assert_eq!((r.mode, r.interval_us), (al_testrun::profiling::Mode::Sampling, 500));
        assert!(w.is_empty(), "{w:?}");
        let f = fields(json!({"command": "runTests", "sourcePaths": ["/a"], "profile": {"mode": "x"}}));
        assert!(
            request_args(&base(), &f)
                .unwrap_err()
                .contains("`profile` needs `path`")
        );
    }

    #[test]
    fn fields_are_checked_and_the_other_commands_warned_about() {
        let run = |v: Value| request_args(&base(), &fields(v));
        assert!(run(json!({"command": "runTests"})).unwrap_err().contains("sourcePaths"));
        // ADR-050: `affectedOnly` is `--affected`; `includeFailing` alone changes nothing and says so.
        let (a, w) = run(json!({"sourcePaths": ["/a"], "affectedOnly": true, "includeFailing": true})).unwrap();
        assert!(a.affected && a.include_failing && w.is_empty(), "{w:?}");
        let (a, w) = run(json!({"sourcePaths": ["/a"], "includeFailing": true})).unwrap();
        assert!(!a.affected && !a.include_failing, "{w:?}");
        assert!(w[0].contains("includeFailing"), "{w:?}");
        assert!(
            run(json!({"sourcePaths": ["/a"], "affectedOnly": true, "excludeTests": ["X"]}))
                .unwrap_err()
                .contains("cannot be combined")
        );
        assert!(run(json!({"sourcePaths": ["/a"], "tdd": true})).unwrap().0.tdd);
        assert!(run(json!({"sourcePaths": ["/a"], "tdd": 1})).is_err());
        // Issue 5611: `runSelectedOnly` is `--run-selected-only` for one request.
        assert!(
            run(json!({"sourcePaths": ["/a"], "runSelectedOnly": true}))
                .unwrap()
                .0
                .run_selected_only
        );
        assert!(!run(json!({"sourcePaths": ["/a"]})).unwrap().0.run_selected_only);
        // Issue 5996: `ignorePermissionMock` is `--ignore-permission-mock` for one request.
        assert!(
            run(json!({"sourcePaths": ["/a"], "ignorePermissionMock": true}))
                .unwrap()
                .0
                .ignore_permission_mock
        );
        assert!(!run(json!({"sourcePaths": ["/a"]})).unwrap().0.ignore_permission_mock);
        // ADR-066 amendment 12, decision 2: the summary lists the order hints of the test rows that have one.
        let doc = json!({"tests": [
            {"name": "Codeunit1.A", "status": "pass"},
            {"name": "Codeunit2.B", "status": "fail", "orderHint": "this test read global Flag"}
        ]});
        assert_eq!(
            order_hints(&doc),
            Some(json!([{"name": "Codeunit2.B", "orderHint": "this test read global Flag"}]))
        );
        assert_eq!(order_hints(&json!({"tests": [{"name": "Codeunit1.A"}]})), None);
        // Issue 7517: `skipAfterTimeout` is `--skip-after-timeout` for one request; absent, the server's setting.
        assert!(
            run(json!({"sourcePaths": ["/a"], "skipAfterTimeout": true}))
                .unwrap()
                .0
                .skip_after_timeout
        );
        assert!(!run(json!({"sourcePaths": ["/a"]})).unwrap().0.skip_after_timeout);
        assert!(run(json!({"sourcePaths": ["/a"], "skipAfterTimeout": 1})).is_err());
        // Issue 8244: `coverage: "hit"` is coverage of the statements that ran; other texts are refused.
        let cov = |v: Value| run(json!({"sourcePaths": ["/a"], "coverage": v}));
        let hit = cov(json!("hit")).unwrap().0;
        assert!(hit.coverage && hit.coverage_hit_only);
        let full = cov(json!(true)).unwrap().0;
        assert!(full.coverage && !full.coverage_hit_only);
        assert!(!cov(json!(false)).unwrap().0.coverage);
        assert!(cov(json!("all")).is_err());
        // Issue 8492: a value of another type gets the same answer as another text.
        assert_eq!(cov(json!(1)).unwrap_err(), cov(json!("all")).unwrap_err());
        let per_test = run(json!({"sourcePaths": ["/a"], "perTestCoverage": true})).unwrap().0;
        assert!(per_test.coverage && !per_test.coverage_hit_only);
        // Issue 8210: `stopAfterFirstFailure` is `--stop-after-first-failure` for one request; absent, the server's setting.
        let stop = |v: Value| run(json!({"sourcePaths": ["/a"], "stopAfterFirstFailure": v}));
        assert!(stop(json!(true)).unwrap().0.stop_after_first_failure);
        assert!(!stop(json!(false)).unwrap().0.stop_after_first_failure);
        assert!(!run(json!({"sourcePaths": ["/a"]})).unwrap().0.stop_after_first_failure);
        assert!(stop(json!("yes")).is_err());
        // Issue 8492: against a server started with the option, `false` turns it off and `null` keeps it.
        let started = TestArgs {
            stop_after_first_failure: true,
            ..base()
        };
        let stop_on = |v: Value| {
            request_args(
                &started,
                &fields(json!({"sourcePaths": ["/a"], "stopAfterFirstFailure": v})),
            )
        };
        assert!(!stop_on(json!(false)).unwrap().0.stop_after_first_failure);
        assert!(stop_on(json!(null)).unwrap().0.stop_after_first_failure);
        assert!(
            request_args(&started, &fields(json!({"sourcePaths": ["/a"]})))
                .unwrap()
                .0
                .stop_after_first_failure
        );
        // Issue 9213: `stopAfterTimeout` is `--stop-after-timeout` for one request; absent or `null`, the server's setting.
        let stop = |v: Value| run(json!({"sourcePaths": ["/a"], "stopAfterTimeout": v}));
        assert!(stop(json!(true)).unwrap().0.stop_after_timeout);
        assert!(!stop(json!(false)).unwrap().0.stop_after_timeout);
        assert!(!run(json!({"sourcePaths": ["/a"]})).unwrap().0.stop_after_timeout);
        assert!(stop(json!("yes")).is_err());
        let started = TestArgs {
            stop_after_timeout: true,
            ..base()
        };
        let stop_on = |v: Value| request_args(&started, &fields(json!({"sourcePaths": ["/a"], "stopAfterTimeout": v})));
        assert!(!stop_on(json!(false)).unwrap().0.stop_after_timeout);
        assert!(stop_on(json!(null)).unwrap().0.stop_after_timeout);
        // ADR-066 amendment 4: `strictOrder` is `--strict-order` for one request.
        assert!(
            run(json!({"sourcePaths": ["/a"], "strictOrder": true}))
                .unwrap()
                .0
                .strict_order
        );
        assert!(!run(json!({"sourcePaths": ["/a"]})).unwrap().0.strict_order);
        // ADR-074: `testDriver` is `--test-driver` for one request; absent, bc-linux.
        assert_eq!(
            run(json!({"sourcePaths": ["/a"], "testDriver": "bccontainerhelper"}))
                .unwrap()
                .0
                .test_driver,
            Some(al_testrun::runtime::TestDriver::BcContainerHelper)
        );
        assert_eq!(run(json!({"sourcePaths": ["/a"]})).unwrap().0.test_driver, None);
        let e = run(json!({"sourcePaths": ["/a"], "testDriver": "al-go"})).unwrap_err();
        assert!(e.contains("`testDriver` needs bc-linux or bccontainerhelper"), "{e}");
        assert!(run(json!({"sourcePaths": ["/a"], "testDriver": 1})).is_err());
        // Owner decision 2026-11-08: `maxMemory` is `--max-memory` for one request.
        assert_eq!(
            run(json!({"sourcePaths": ["/a"], "maxMemory": "6G"}))
                .unwrap()
                .0
                .max_memory,
            Some(6 << 30)
        );
        assert_eq!(run(json!({"sourcePaths": ["/a"]})).unwrap().0.max_memory, None);
        assert!(run(json!({"sourcePaths": ["/a"], "maxMemory": 6})).is_err());
        assert!(run(json!({"sourcePaths": ["/a"], "maxMemory": "lots"})).is_err());
        // ADR-066 amendment 6: `testSuites` is `--test-suites FILE` for one request.
        assert_eq!(
            run(json!({"sourcePaths": ["/a"], "testSuites": "/s/suites.txt"}))
                .unwrap()
                .0
                .test_suites,
            Some(PathBuf::from("/s/suites.txt"))
        );
        assert_eq!(run(json!({"sourcePaths": ["/a"]})).unwrap().0.test_suites, None);
        assert!(run(json!({"sourcePaths": ["/a"], "testSuites": 3})).is_err());
        // Issue 3697: `devEndpointUi` is `--dev-endpoint-ui` for one request.
        assert!(
            run(json!({"sourcePaths": ["/a"], "devEndpointUi": true}))
                .unwrap()
                .0
                .dev_endpoint_ui
        );
        assert!(!run(json!({"sourcePaths": ["/a"]})).unwrap().0.dev_endpoint_ui);
        // Issue 7169: `dependenciesPublishedGlobal` is `--dependencies-published-global` for one request.
        assert!(
            run(json!({"sourcePaths": ["/a"], "dependenciesPublishedGlobal": true}))
                .unwrap()
                .0
                .dependencies_published_global
        );
        assert!(
            !run(json!({"sourcePaths": ["/a"]}))
                .unwrap()
                .0
                .dependencies_published_global
        );
        // ADR-062 section 5: `permissions: "off"` is `--permissions off` for one request.
        assert!(
            run(json!({"sourcePaths": ["/a"], "permissions": "off"}))
                .unwrap()
                .0
                .permissions_off
        );
        assert!(
            !run(json!({"sourcePaths": ["/a"], "permissions": "on"}))
                .unwrap()
                .0
                .permissions_off
        );
        assert!(!run(json!({"sourcePaths": ["/a"]})).unwrap().0.permissions_off);
        assert!(run(json!({"sourcePaths": ["/a"], "permissions": true})).is_err());
        assert!(run(json!({"sourcePaths": ["/a"], "runSelectedOnly": "yes"})).is_err());
        assert!(
            run(json!({"sourcePaths": ["/a"], "frobnicate": 1}))
                .unwrap_err()
                .contains("unknown field")
        );
        assert!(run(json!({"sourcePaths": ["/a"], "testIsolation": "x"})).is_err());
        assert!(run(json!({"sourcePaths": "/a"})).is_err());
        let (_, w) = run(json!({"sourcePaths": ["/a"], "code": "x"})).unwrap();
        assert_eq!(w.len(), 1);
        let (a, w) = run(json!({"sourcePaths": ["/a"], "captureValues": true, "iterationTracking": true})).unwrap();
        assert!(w.is_empty() && a.capture.values && a.capture.loops);
    }

    /// Al-runner issue 8125: `testTimeoutSecs` is `--test-timeout` for one request, and for one entry; absent, the
    /// server's. A value that is not a whole number of seconds is an error of the request.
    #[test]
    fn a_request_and_an_entry_may_set_the_test_time_limit_and_a_bad_one_is_an_error() {
        let run = |v: Value| request_args(&base(), &fields(v));
        let request = |v: Value| run(json!({"sourcePaths": ["/a"], "testTimeoutSecs": v}));
        assert_eq!(request(json!(7)).unwrap().0.test_timeout_secs, Some(7));
        assert_eq!(request(json!(0)).unwrap().0.test_timeout_secs, Some(0));
        let started = daemon_args(&["--test-timeout".into(), "30".into()]).unwrap();
        let kept = request_args(&started, &fields(json!({"sourcePaths": ["/a"]})))
            .unwrap()
            .0;
        assert_eq!(kept.test_timeout_secs, Some(30), "absent: the server's");
        let kept = request_args(
            &started,
            &fields(json!({"sourcePaths": ["/a"], "testTimeoutSecs": null})),
        )
        .unwrap()
        .0;
        assert_eq!(kept.test_timeout_secs, Some(30), "null: the server's");
        let entry = |v: Value| {
            entries_of(&fields(
                json!({"entries": [{"test": "X", "testTimeoutSecs": v}, {"test": "Y"}]}),
            ))
        };
        let (e, _) = entry(json!(4)).unwrap();
        assert_eq!((e[0].test_timeout_secs, e[1].test_timeout_secs), (Some(4), None));
        assert_eq!(entry(json!(0)).unwrap().0[0].test_timeout_secs, Some(0));
        for bad in [json!(-1), json!(1.5), json!("3"), json!(true), json!([2])] {
            assert!(request(bad.clone()).unwrap_err().contains("`testTimeoutSecs`"), "{bad}");
            assert!(entry(bad.clone()).unwrap_err().contains("`testTimeoutSecs`"), "{bad}");
        }
    }

    /// al-runner issue 7954: a pass through an unprobed assumption is flagged on its `test` line and counted in the summary,
    /// as in the `--output-json` document.
    #[test]
    fn a_flagged_pass_is_flagged_on_the_serve_line_and_in_the_summary_as_in_output_json() {
        let marks = vec![al_builtins::assumptions::Assumption::NoClientSession];
        let mut result = crate::output::tests::r(50120, "Flag Tests", "D_TestPage", al_testrun::Outcome::Pass);
        result.assumptions = marks.clone();
        let clean = crate::output::tests::r(50120, "Flag Tests", "Clean", al_testrun::Outcome::Pass);
        let doc: Value = serde_json::from_str(&crate::output::json(&[&result, &clean], 0, 1.0)).unwrap();
        assert_eq!(doc["tests"][0]["flagged"], true);
        assert_eq!(doc["tests"][1].get("flagged"), None);
        let mut event =
            al_testrun::events::TestEvent::not_run(50120, "Flag Tests", "D_TestPage", "placeholder outcome, replaced");
        event.outcome = al_testrun::Outcome::Pass;
        event.assumptions = marks;
        let line = event_line(&event);
        assert_eq!(line["flagged"], true, "{line:?}");
        // Al-runner issue 12835: the line names the ids.
        assert_eq!(line["assumptions"], json!(["no-client-session"]), "{line:?}");
        let row = doc["tests"][0].as_object().unwrap().clone();
        assert_eq!(test_line(row), line, "the serve line is the output-json row");
        // Al-runner issue 9914: a skipped row is flagged on its line too.
        event.outcome = al_testrun::Outcome::Skipped("off".into());
        assert_eq!(event_line(&event)["flagged"], true);
        let summary = summary_head(&doc, 0);
        assert_eq!(
            (summary["passed"].clone(), summary["flagged"].clone()),
            (json!(2), json!(1))
        );
    }

    #[test]
    fn a_test_line_carries_the_stack_as_frames() {
        let row = crate::output::json_row(
            1,
            "T",
            "X",
            &al_testrun::Outcome::Fail("m".into()),
            "a\nb",
            std::time::Duration::from_millis(3),
        );
        let l = test_line(row);
        assert_eq!(l["type"], "test");
        assert_eq!(l["name"], "Codeunit1.X");
        assert_eq!(l["stackFrames"], json!(["a", "b"]));
        assert_eq!(l["durationMs"], 3);
    }

    /// Issue 8210: the `stopGroup` of an entry is a text or a number; a number and the text that reads alike are one
    /// group.
    #[test]
    fn an_entry_may_name_its_stop_group() {
        let group = |v: Value| {
            entries_of(&fields(json!({"entries": [{"test": "X", "stopGroup": v}]})))
                .map(|(e, _)| e[0].stop_group.clone())
        };
        assert_eq!(group(json!(7)), Ok(Some("7".to_string())));
        assert_eq!(group(json!("7")), Ok(Some("7".to_string())));
        assert_eq!(group(json!("m1")), Ok(Some("m1".to_string())));
        assert_eq!(group(Value::Null), Ok(None));
        for bad in [json!(true), json!([]), json!({})] {
            assert_eq!(
                group(bad.clone()),
                Err("the `stopGroup` of an entry is a text or a number".to_string()),
                "{bad}"
            );
        }
        let (e, _) = entries_of(&fields(json!({"entries": [{"test": "X"}]}))).unwrap();
        assert_eq!(e[0].stop_group, None);
    }

    /// Issue 8210: groups are all or none, and need a stop (issue 9213: either of the two).
    #[test]
    fn stop_groups_are_all_or_none_and_need_the_stop() {
        let entry = |g: Option<&str>| run::Entry {
            stop_group: g.map(String::from),
            ..run::Entry::default()
        };
        let none = [entry(None), entry(None)];
        let all = [entry(Some("m1")), entry(Some("m2"))];
        let mixed = [entry(None), entry(Some("m1"))];
        let needs_the_stop = "`stopGroup` needs `stopAfterFirstFailure` or `stopAfterTimeout` (or a server started with `--stop-after-first-failure` or `--stop-after-timeout`): without a stop a group changes nothing";
        let mix = "some entries have a `stopGroup` and some do not: give every entry one (an entry that stops alone gets a group of its own), or none (a failure then stops the whole request)";
        for stop in [false, true] {
            assert_eq!(
                stop_groups_checked(&none, stop, false),
                Ok(()),
                "no groups, stop {stop}"
            );
            assert_eq!(
                stop_groups_checked(&none, false, stop),
                Ok(()),
                "no groups, timeout stop {stop}"
            );
        }
        assert_eq!(stop_groups_checked(&all, true, false), Ok(()));
        assert_eq!(stop_groups_checked(&all, false, true), Ok(()));
        assert_eq!(
            stop_groups_checked(&mixed, true, false),
            Err(mix.to_string()),
            "a mix is refused"
        );
        assert_eq!(stop_groups_checked(&all, false, false), Err(needs_the_stop.to_string()));
        assert_eq!(
            stop_groups_checked(&mixed, false, true),
            Err(mix.replace("(a failure then", "(a timeout then")),
            "issue 9213: the tail names the stop that is on"
        );
    }
}

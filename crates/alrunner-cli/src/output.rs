//! What a run prints and writes: the summary, the lines per test, JUnit XML.
//!
//! Counts, exit codes (0, 1, 6, 7), the summary line, the one-line warnings shown by default
//! (`baseline_warning`, `dependency_line_is_problem`; the rest is `--verbose`), JUnit XML of a run,
//! and the `--output-json` document; `test_row` is the one builder of a test's JSON row, for the
//! document and for serve's `test` lines (al-runner issue 7954). Entry points: `exit_code`, `junit`,
//! `json_tdd`, `test_row`.

use al_testrun::Outcome;
use al_testrun::runtime::TestResult;

/// Counts of a set of results.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct Counts {
    pub total: usize,
    pub pass: usize,
    /// Of the passes: the tests that ran through an unprobed assumption (`al_builtins::assumptions`).
    pub flagged: usize,
    pub fail: usize,
    pub not_run: usize,
    /// Tests the test runner skipped as BC does (`Outcome::Skipped`): in `total`, neither passed, failed nor not run.
    pub skipped: usize,
    /// Of the not run: the tests a missing or unusable .NET helper stopped (the reason starts with `dotnet-unavailable`).
    pub dotnet_unavailable: usize,
    /// `--tdd` (ADR-051): of the passes, failures and tests not run, those that ran a stub.
    pub stubbed_pass: usize,
    pub stubbed_fail: usize,
    pub stubbed_not_run: usize,
    /// `--affected` (ADR-050 decision 11): the skipped tests whose stored outcome is a failure or a refusal (`Outcome::is_failing`). They are not counted
    /// in `fail`; the failed count says them apart.
    pub still_failing: usize,
    /// The time the tests that ended not run took (al-runner issue 7517): a test the time limit stopped counts its full
    /// limit, a test refused before it started counts nothing.
    pub not_run_time: std::time::Duration,
}

impl Counts {
    pub fn of<'a>(results: impl IntoIterator<Item = &'a TestResult>) -> Counts {
        let mut c = Counts::default();
        for r in results {
            c.total += 1;
            let stubbed = usize::from(!r.stubs.is_empty());
            match r.outcome {
                Outcome::Pass => {
                    c.pass += 1;
                    c.flagged += usize::from(!r.assumptions.is_empty());
                    c.stubbed_pass += stubbed;
                }
                Outcome::Fail(_) => {
                    c.fail += 1;
                    c.stubbed_fail += stubbed;
                }
                Outcome::Skipped(_) => c.skipped += 1,
                Outcome::NotRun(ref why) => {
                    c.not_run += 1;
                    c.not_run_time += r.time;
                    c.stubbed_not_run += stubbed;
                    if why.starts_with(al_vm::dotnet::UNAVAILABLE) {
                        c.dotnet_unavailable += 1;
                    }
                }
            }
        }
        c
    }
}

/// The label of a test that did not pass or fail in the `--verbose` lines: a refusal is `NOT RUN`, a method the test runner
/// skipped is `SKIPPED`.
pub fn not_run_label(o: &Outcome) -> &'static str {
    if matches!(o, Outcome::Skipped(_)) {
        "SKIPPED"
    } else {
        "NOT RUN"
    }
}

/// The exit code of a finished run (ADR-016 rule 2): 6 when nothing was selected, 1 when a test
/// failed, 8 when a test was not run because the .NET helper is unavailable (a problem of the
/// machine, not of the tests; unless `allow_not_run`), 7 when a test was not run (unless
/// `allow_not_run`), else 0. Codes 2 and 3 are decided
/// before this point.
/// The exit code of a run whose APPs do not compile: no test ran (al-runner issue 5602; AL Runner v2 used 3 too).
pub const COMPILE_ERRORS: u8 = 3;

/// One compile error after its file, in the AL compiler's form: `(line,column): error AL0118: text`; a parse error has
/// no code.
pub fn compile_error_line(e: &al_testrun::runtime::CompileError) -> String {
    if e.code.is_empty() {
        format!("({},{}): error: {}", e.line, e.column, e.message)
    } else {
        format!("({},{}): error {}: {}", e.line, e.column, e.code, e.message)
    }
}

/// The `--output-json` document of a run whose APPs do not compile: no tests, every count 0, and `compilationErrors`
/// as AL Runner v2 had it (`[{file, errors[]}]`, one entry per file, each error the AL compiler's line after the file).
pub fn json_compile_errors(exit_code: u8, wall_s: f64, errors: &[(String, String)]) -> String {
    use serde_json::json;
    let mut groups: Vec<(String, Vec<String>)> = Vec::new();
    for (file, line) in errors {
        match groups.iter_mut().find(|(f, _)| f == file) {
            Some((_, v)) => v.push(format!("{file}{line}")),
            None => groups.push((file.clone(), vec![format!("{file}{line}")])),
        }
    }
    let doc = json!({
        "tests": [],
        "passed": 0,
        "failed": 0,
        "errors": 0,
        "skipped": 0,
        "notRun": 0,
        "total": 0,
        "exitCode": exit_code,
        "wallSeconds": (wall_s * 1000.0).round() / 1000.0,
        "compilationErrors": groups.iter().map(|(f, e)| json!({"file": f, "errors": e})).collect::<Vec<_>>(),
    });
    serde_json::to_string_pretty(&doc).expect("a JSON value serializes")
}

pub fn exit_code(c: &Counts, allow_not_run: bool) -> u8 {
    if c.total == 0 {
        6
    } else if c.fail > 0 {
        1
    } else if c.dotnet_unavailable > 0 && !allow_not_run {
        8
    } else if c.not_run > 0 && !allow_not_run {
        7
    } else {
        0
    }
}

/// Whether a dependency-resolution log line shows without `--verbose`. A symbol package without
/// `NavxManifest.xml` (Microsoft's, in `.alpackages`) is expected and harmless: `--verbose` only.
pub fn dependency_line_is_problem(line: &str) -> bool {
    line.starts_with("dependency skipped")
        || line.starts_with("warning:")
        || (line.starts_with("dependency note") && !line.ends_with("the package has no NavxManifest.xml"))
}

/// The one-line warning for an install baseline in which some install roots did not run to their end
/// (`ran` of `total`): tests may see less setup data than real BC. `None` when all ran or none was tried.
pub fn baseline_warning(ran: usize, total: usize) -> Option<String> {
    (ran < total).then(|| {
        format!("baseline incomplete: {ran} of {total} install roots ran to their end (--verbose for details)")
    })
}

/// The warning for a run whose tests were stopped by a missing or unusable .NET helper, so that it
/// is never mistaken for a lower pass count. `why` is the reason of one such test.
pub fn dotnet_warning(c: &Counts, why: &str) -> Option<String> {
    (c.dotnet_unavailable > 0).then(|| {
        format!(
            "WARNING: DotNet unavailable: {} test(s) not run because the .NET helper could not be used ({}). The pass count of this run is not comparable with one that had the helper.",
            c.dotnet_unavailable,
            first_line(why.trim_start_matches(al_vm::dotnet::UNAVAILABLE).trim_start_matches(':').trim(), usize::MAX)
        )
    })
}

/// The first line of a message, cut to `max` characters.
pub fn first_line(s: &str, max: usize) -> String {
    let line = s.lines().next().unwrap_or("");
    // A control character (a NUL in a compared text, say) is shown as `\x00`, a tab stays.
    let shown: String = line
        .chars()
        .map(|c| {
            if c.is_control() && c != '\t' {
                format!("\\x{:02X}", u32::from(c))
            } else {
                c.to_string()
            }
        })
        .collect();
    al_testrun::refusals::clip(&shown, max)
}

/// `Tests: 12 total, 5 passed, 1 failed, 6 not run`, and with `no_data_note` the warning that goes
/// with a run that needed test data and has none (see [`needs_no_data_note`]).
pub fn summary_line(c: &Counts, no_data_note: bool) -> String {
    let mut pass_notes = Vec::new();
    if c.stubbed_pass > 0 {
        pass_notes.push(format!("{} stubbed", c.stubbed_pass));
    }
    if c.flagged > 0 {
        pass_notes.push(format!("{} flagged: rely on unprobed assumptions", c.flagged));
    }
    let flagged = if pass_notes.is_empty() {
        String::new()
    } else {
        format!(" ({})", pass_notes.join(", "))
    };
    let stubbed = |n: usize| {
        if n > 0 {
            format!(" ({n} stubbed)")
        } else {
            String::new()
        }
    };
    let still = if c.still_failing > 0 {
        format!(" (+{} still failing, not re-run)", c.still_failing)
    } else {
        String::new()
    };
    // One line: the builds that ran on the values of another measured version (owner decision 2026-12-01).
    let inherited = al_builtins::assumptions::inherited_summary().map_or_else(String::new, |l| format!("\n{l}"));
    format!(
        "Tests: {} total, {} passed{flagged}, {} failed{}{still}, {} not run{}{}{}{inherited}",
        c.total,
        c.pass,
        c.fail,
        stubbed(c.stubbed_fail),
        c.not_run,
        stubbed(c.stubbed_not_run),
        if c.skipped > 0 {
            format!(", {} skipped", c.skipped)
        } else {
            String::new()
        },
        if no_data_note {
            " (no test data: failures are mostly missing setup data and are not trusted; the not-run counts and reasons are)"
        } else {
            ""
        }
    )
}

/// Whether the summary warns that the run has no test data: only when the run uses a Microsoft app
/// (its tests expect a CRONUS company) and no data is open. An app with no Microsoft dependency (no
/// `platform` or `application` in its app.json) never looks for test data, so the warning does not apply.
pub fn needs_no_data_note(uses_microsoft_apps: bool, has_test_data: bool) -> bool {
    uses_microsoft_apps && !has_test_data
}

/// The compact time line of the default output, under the totals table: the total wall time, then
/// compile and run (the two phases a user can act on) and the test rate, the parenthesis dimmed.
/// The other phases and the peak memory are in the `Time:` line of `--verbose`.
pub fn time_line(
    total: std::time::Duration,
    compile: std::time::Duration,
    run: std::time::Duration,
    rate: f64,
) -> String {
    let s = |d: std::time::Duration| format!("{:.2} s", d.as_secs_f64());
    format!(
        "  {:<8}{:>10}   {}",
        "time",
        s(total),
        crate::style::dim(&format!("(compile {}, run {}, {rate:.0} tests/s)", s(compile), s(run)))
    )
}

/// The totals as a small aligned table under the `Tests:` line: count and share per outcome, the flagged
/// passes in cyan. The `Tests:` line itself stays the parseable form.
pub fn summary_table(c: &Counts) -> Vec<String> {
    let pct = |n: usize| {
        if c.total == 0 {
            0.0
        } else {
            n as f64 * 100.0 / c.total as f64
        }
    };
    let row = |label: &str, n: usize, extra: String| format!("  {label:<8}{n:>7}  {:>5.1} %{extra}", pct(n));
    let flagged = if c.flagged > 0 {
        crate::style::cyan(&format!("  ({} flagged)", c.flagged))
    } else {
        String::new()
    };
    let mut rows = vec![
        row("passed", c.pass, flagged),
        row("failed", c.fail, String::new()),
        row("not run", c.not_run, String::new()),
    ];
    if c.skipped > 0 {
        rows.push(row("skipped", c.skipped, String::new()));
    }
    // Time that went to tests which ended not run (a test the time limit stopped): shown from one second on, so that a
    // run can see what `--skip-after-timeout` would save.
    if c.not_run_time >= std::time::Duration::from_secs(1) {
        rows.push(format!(
            "  spent {:.1} s on tests that ended not run",
            c.not_run_time.as_secs_f64()
        ));
    }
    rows
}

/// `notRunSeconds` of the JSON document: the time the tests that ended not run took, in seconds to the millisecond.
pub fn not_run_seconds(c: &Counts) -> f64 {
    (c.not_run_time.as_secs_f64() * 1000.0).round() / 1000.0
}

/// JUnit XML grouped by test codeunit. A test that did not run is `<skipped>` with its reason.
/// `bc_build` is recorded as a property, so a build change that flips a test shows its cause.
/// The frames of an error's call stack for a person: one per line, innermost first. A frame whose
/// format is not known is in the stack as a marker; it reads as such.
pub fn stack_lines(stack: &str) -> Vec<String> {
    stack
        .lines()
        .map(|l| {
            if l.contains(al_testrun::UNTRACKED_CALL_STACK) {
                "(a frame whose format is not known)".to_string()
            } else {
                l.to_string()
            }
        })
        .collect()
}

/// The `--output-json` document, shaped like AL Runner v2's (`Reporter.SerializeJsonOutput`), pretty printed so that the
/// document starts with a `{` in column 0.
///
/// - `tests[].name` is `Codeunit<ID>.<Method>`; `status` is `pass`, `fail` or `error`; `durationMs`, `message` and
///   `stackTrace` (the AL call stack, one frame per line) are left out when empty. `sleptMs` is the time the test's
///   `Sleep` calls asked for, summed, left out when zero.
/// - v2 told an assertion failure (`fail`) from an unexpected exception (`error`). v3 has no such difference to
///   draw: every failing test is `fail`.
/// - A test that did not run is `error` with the message `NotRun: out-of-scope: <reason>`, and `notRun: true`; one that
///   the time limit stopped is `error` with `Test exceeded <N>s timeout.` (the sentence v2 used). So `errors` counts the
///   tests not run.
/// - A test the test runner skipped (its OnBeforeTestRun answered false, `Outcome::Skipped`) has `status` `skipped`, `skipped: true` and
///   the reason as `message`; the document's `skipped` counts them. They are not in `errors` or `notRun`.
/// - `codeunit`, `codeunitName` and `method` are v3's additions, and so is `clock` on the row of a test the time limit
///   stopped: `virtual` when its `Sleep` time stopped it, `cpu` when its CPU time did (issue 5793).
pub fn json(results: &[&TestResult], exit_code: u8, wall_s: f64) -> String {
    json_tdd(results, exit_code, wall_s, None)
}

/// The counts of a part of a run (an entry of a `serve` request), named as in the summary.
pub fn json_counts(c: &Counts) -> serde_json::Value {
    serde_json::json!({"passed": c.pass, "flagged": c.flagged, "failed": c.fail, "errors": c.not_run, "skipped": c.skipped, "notRun": c.not_run, "total": c.total, "notRunSeconds": not_run_seconds(c)})
}

/// [`json`] of a run with `--tdd` (ADR-051 decision 8) when `tdd_stubs` (every stub of the program) is given: the
/// summary adds `stubbed` (`passed`, `failed`, `error`) and `generatedStubs`. A stubbed test's row has `stubbed: true`
/// and `generatedStubs` with or without it.
pub fn json_tdd(results: &[&TestResult], exit_code: u8, wall_s: f64, tdd_stubs: Option<&[String]>) -> String {
    use serde_json::{Value, json};
    let c = Counts::of(results.iter().copied());
    let tests: Vec<Value> = results
        .iter()
        .map(|r| {
            let mut row = test_row(RowOf::from(*r));
            // ADR-070 decision 3 (additive): why a failed test may pass in BC's order. A passing test gets no hint.
            if let Some(h) = r.order_hint.as_ref().filter(|_| !matches!(r.outcome, Outcome::Pass)) {
                row.insert("orderHint".into(), json!(h.text()));
            }
            Value::Object(row)
        })
        .collect();
    let mut doc = json!({
        "tests": tests,
        "passed": c.pass,
        "flagged": c.flagged,
        "failed": c.fail,
        "errors": c.not_run,
        "skipped": c.skipped,
        "notRun": c.not_run,
        "total": c.total,
        "exitCode": exit_code,
        "wallSeconds": (wall_s * 1000.0).round() / 1000.0,
        "notRunSeconds": not_run_seconds(&c),
    });
    if let Some(all) = tdd_stubs {
        doc["stubbed"] = json!({"passed": c.stubbed_pass, "failed": c.stubbed_fail, "error": c.stubbed_not_run});
        doc["generatedStubs"] = json!(all);
    }
    serde_json::to_string_pretty(&doc).expect("a JSON value serializes")
}

/// What a test's JSON row is built from: a finished result ([`TestResult`], the `--output-json` document) or a streamed event
/// (`al_testrun::events::TestEvent`, a `test` line of `al-runner serve`), so both carry the same fields (al-runner issue 7954).
pub struct RowOf<'a> {
    pub codeunit: u32,
    pub codeunit_name: &'a str,
    pub test: &'a str,
    pub outcome: &'a Outcome,
    pub call_stack: &'a str,
    pub time: std::time::Duration,
    pub stubs: &'a [String],
    pub ui_answered: &'a [String],
    pub slept_ms: u64,
    pub assumptions: &'a [al_builtins::assumptions::Assumption],
    /// ADR-083 decision 5: the reporter line of a test after a refused step (written for a pass or a failure).
    pub ran_after_refused: Option<&'a str>,
    /// `TestResult::errors_before_failure`.
    pub errors_before_failure: &'a [String],
    pub refusal: Option<&'a al_testrun::explain::TestDetail>,
}

impl<'a> From<&'a TestResult> for RowOf<'a> {
    fn from(r: &'a TestResult) -> Self {
        RowOf {
            codeunit: r.codeunit,
            codeunit_name: &r.codeunit_name,
            test: &r.test,
            outcome: &r.outcome,
            call_stack: &r.call_stack,
            time: r.time,
            stubs: &r.stubs,
            ui_answered: &r.ui_answered,
            slept_ms: r.slept_ms,
            assumptions: &r.assumptions,
            ran_after_refused: r.ran_after_refused.as_deref(),
            errors_before_failure: &r.errors_before_failure,
            refusal: r.refusal.as_deref(),
        }
    }
}

impl<'a> From<&'a al_testrun::events::TestEvent> for RowOf<'a> {
    fn from(e: &'a al_testrun::events::TestEvent) -> Self {
        RowOf {
            codeunit: e.codeunit,
            codeunit_name: &e.codeunit_name,
            test: &e.test,
            outcome: &e.outcome,
            call_stack: &e.call_stack,
            time: e.time,
            stubs: &e.stubs,
            ui_answered: &e.ui_answered,
            slept_ms: e.slept_ms,
            assumptions: &e.assumptions,
            ran_after_refused: e.ran_after_refused.as_deref(),
            errors_before_failure: &e.errors_before_failure,
            refusal: e.refusal.as_deref(),
        }
    }
}

/// The row of a test in `tests[]` of the `--output-json` document and the body of a `test` line of `al-runner serve`:
/// [`json_row`], the stubs, the answered UI calls, the slept time, `flagged` with `assumptions`, and
/// `ranAfterRefused` (ADR-083).
pub fn test_row(r: RowOf) -> serde_json::Map<String, serde_json::Value> {
    let mut row = json_row(r.codeunit, r.codeunit_name, r.test, r.outcome, r.call_stack, r.time);
    add_stubs(&mut row, r.stubs);
    crate::dev_endpoint_ui::add_json(&mut row, r.ui_answered);
    add_slept(&mut row, r.slept_ms);
    // A row of any outcome that ran through an unprobed assumption (additive: v2 readers ignore it); the matrix report
    // shows a flagged pass as PASS* (ADR-052 3.6). `assumptions` names them as the JUnit property does (al-runner
    // issue 12835): the same list, in the same order.
    if !r.assumptions.is_empty() {
        row.insert("flagged".into(), serde_json::json!(true));
        let ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        row.insert("assumptions".into(), serde_json::json!(ids));
    }
    // ADR-083 decision 5: a pass or a failure after a refused step names it (a failure also carries the line in its message).
    if let (Outcome::Pass | Outcome::Fail(_), Some(line)) = (r.outcome, r.ran_after_refused) {
        row.insert("ranAfterRefused".into(), serde_json::json!(line));
    }
    // al-runner issue 12632: the errors before a failure on an unhandled UI call, beside `message`.
    if !r.errors_before_failure.is_empty() {
        row.insert("errorsBeforeFailure".into(), serde_json::json!(r.errors_before_failure));
    }
    if let (Outcome::NotRun(_), Some(site)) = (r.outcome, r.refusal) {
        add_refusal_site(&mut row, site);
    }
    row
}

/// `raisedIn` (the routines a refusal left from, innermost first) or `refusedIn` (the routine a refusal decided before the
/// run belongs to) on the JSON row of a not-run test, the stack `--explain` prints (al-runner issue 9971). Each entry is
/// `{"who": "codeunit 50100 \"Name\".Routine", "at": "app: path:line:col"}`. Nothing when no place was recorded.
fn add_refusal_site(row: &mut serde_json::Map<String, serde_json::Value>, site: &al_testrun::explain::TestDetail) {
    let line = |l: &al_testrun::explain::StackLine| serde_json::json!({"who": l.who, "at": l.at});
    if !site.raised_in.is_empty() {
        row.insert("raisedIn".into(), site.raised_in.iter().map(line).collect());
    }
    if let Some(l) = &site.refused_in {
        row.insert("refusedIn".into(), line(l));
    }
}

/// `sleptMs` on the JSON row of a test whose `Sleep` calls asked for time: their sum in milliseconds (`Sleep` returns at
/// once, so `durationMs` does not hold it; asked for by LethAL). Nothing for a test that did not sleep.
pub fn add_slept(row: &mut serde_json::Map<String, serde_json::Value>, slept_ms: u64) {
    if slept_ms > 0 {
        row.insert("sleptMs".into(), serde_json::json!(slept_ms));
    }
}

/// `stubbed: true` and `generatedStubs` on the JSON row of a test that ran stubs (ADR-051); nothing otherwise.
pub fn add_stubs(row: &mut serde_json::Map<String, serde_json::Value>, stubs: &[String]) {
    if !stubs.is_empty() {
        row.insert("stubbed".into(), serde_json::json!(true));
        row.insert("generatedStubs".into(), serde_json::json!(stubs));
    }
}

/// The closing block of a `--tdd` run on stderr, as v2 printed it: the stubs of the program, then the tests that ran
/// one with their outcome and stubs. Empty when the program has no stub.
pub fn tdd_block(results: &[&TestResult], all: &[String]) -> Vec<String> {
    if all.is_empty() {
        return Vec::new();
    }
    let mut out = vec![format!("--tdd: generated {} member(s) this run:", all.len())];
    out.extend(all.iter().map(|s| format!("  {s}")));
    let reached: Vec<&&TestResult> = results.iter().filter(|r| !r.stubs.is_empty()).collect();
    out.push(format!(
        "--tdd: {} test(s) reach generated stubs this run:",
        reached.len()
    ));
    for r in reached {
        let outcome = match r.outcome {
            Outcome::Pass => "pass",
            Outcome::Fail(_) => "fail",
            Outcome::NotRun(_) => "not run",
            Outcome::Skipped(_) => "skipped",
        };
        out.push(format!(
            "  {}.{} ({outcome}): {}",
            r.codeunit_name,
            r.test,
            r.stubs.join(", ")
        ));
    }
    out
}

/// How a row of `tests[]` names its test: `name`, `codeunit`, `codeunitName`, `method`; also a test of serve's
/// `listTests` (al-runner issue 10245).
pub fn test_identity(codeunit: u32, codeunit_name: &str, test: &str) -> serde_json::Map<String, serde_json::Value> {
    use serde_json::json;
    let mut t = serde_json::Map::new();
    t.insert("name".into(), json!(crate::run::qualified(codeunit, test)));
    t.insert("codeunit".into(), json!(codeunit));
    t.insert("codeunitName".into(), json!(codeunit_name));
    t.insert("method".into(), json!(test));
    t
}

/// One row of `tests[]` of the `--output-json` document, also the body of a `test` line of `al-runner serve`.
pub fn json_row(
    codeunit: u32,
    codeunit_name: &str,
    test: &str,
    outcome: &Outcome,
    call_stack: &str,
    time: std::time::Duration,
) -> serde_json::Map<String, serde_json::Value> {
    use serde_json::json;
    let mut t = test_identity(codeunit, codeunit_name, test);
    let (status, message) = match outcome {
        Outcome::Pass => ("pass", None),
        Outcome::Fail(m) => ("fail", Some(m.clone())),
        Outcome::Skipped(why) => {
            t.insert("skipped".into(), json!(true));
            ("skipped", Some(why.lines().next().unwrap_or("").to_string()))
        }
        Outcome::NotRun(why) => {
            t.insert("notRun".into(), json!(true));
            if let Some(clock) = stopped_by_clock(why) {
                t.insert("clock".into(), json!(clock));
            }
            ("error", Some(not_run_message(why)))
        }
    };
    t.insert("status".into(), json!(status));
    if !time.is_zero() {
        t.insert("durationMs".into(), json!(time.as_millis() as u64));
    }
    if let Some(m) = message {
        t.insert("message".into(), json!(m));
    }
    if !call_stack.is_empty() {
        t.insert("stackTrace".into(), json!(stack_lines(call_stack).join("\n")));
    }
    t
}

/// The `frames` of a failed test's line (issue 9985): one object per line of `stackFrames`, in its order (innermost
/// first). `name` is `Object.Routine`, as the debugger names a frame; `objectType` is BC's name of the kind, as the stack
/// text and a profile have it (`CodeUnit`, `Table`, ...); `objectId` is left out for an object without one. `file`
/// (named as `coverage[].file` is), `line` and `column` are where the statement the frame was running starts: the
/// `Error` call in the innermost frame, the call of the next frame in the others; all three are left out where the run
/// has no source of it, or `files` no name for its app (`coverage::AppFiles::absolute`).
pub fn frames_json(
    frames: &[al_testrun::events::FrameAt],
    files: &dyn Fn(usize, &str) -> Option<String>,
) -> serde_json::Value {
    use serde_json::json;
    let list = frames.iter().map(|f| {
        let mut m = serde_json::Map::new();
        m.insert("name".into(), json!(format!("{}.{}", f.object_name, f.routine)));
        m.insert(
            "objectType".into(),
            json!(al_testrun::profiling::bc_object_type(f.object_kind)),
        );
        if let Some(id) = f.object_id {
            m.insert("objectId".into(), json!(id));
        }
        m.insert("routine".into(), json!(f.routine));
        if let Some((at, file)) = (f.at.as_ref()).and_then(|at| Some((at, files(at.app, &at.file)?))) {
            m.insert("file".into(), json!(file));
            m.insert("line".into(), json!(at.line));
            m.insert("column".into(), json!(at.column));
        }
        serde_json::Value::Object(m)
    });
    serde_json::Value::Array(list.collect())
}

/// The clock that stopped a test the time limit stopped (issue 5793): `virtual` when the time its `Sleep` calls asked
/// for passed the limit (`Sleep` does not wait, so the stop took less real time than the limit names), `cpu` when its
/// CPU time did, `wall` when the wall clock did (the backstop of 10 times the limit, or the limit where no CPU clock can be
/// read; issue 8168). `None` for any other test. `durationMs` stays the real time in every case.
fn stopped_by_clock(why: &str) -> Option<&'static str> {
    let rest = why.strip_prefix("the test used more than the time limit of ")?;
    let (_, unit) = rest.split_once(' ')?;
    if unit.starts_with("s of CPU time") {
        Some("cpu")
    } else if unit.starts_with("s of wall time") {
        Some("wall")
    } else if unit.starts_with("s and was stopped") && why.contains("its Sleep calls asked to wait") {
        Some("virtual")
    } else {
        None
    }
}

/// The message of a not-run test in the JSON document: v2's timeout sentence for a test the time limit stopped, else the
/// refusal reason in the form LethAL recognizes as "the runner refused" (`<Type>: out-of-scope: ...`).
fn not_run_message(why: &str) -> String {
    const LIMIT: &str = "the test used more than the time limit of ";
    if let Some(rest) = why.strip_prefix(LIMIT) {
        if let Some(n) = rest
            .split_whitespace()
            .next()
            .filter(|n| n.bytes().all(|b| b.is_ascii_digit()))
        {
            return format!("Test exceeded {n}s timeout.");
        }
    }
    format!("NotRun: out-of-scope: {}", why.lines().next().unwrap_or(""))
}

/// [`junit_with`] without further properties (an impact run adds its change class).
pub fn junit(
    results: &[&TestResult],
    bc_build: Option<&str>,
    wall_s: f64,
    disabled: &dyn Fn(u32, &str) -> bool,
    baseline_assumptions: &[String],
) -> String {
    junit_with(results, bc_build, wall_s, disabled, baseline_assumptions, &|_| {
        Vec::new()
    })
}

/// The lines under a failed test's line in the run output: the errors before a failure on an unhandled UI call
/// (al-runner issue 12632), its call stack, then the order hint (ADR-066 amendment 12,
/// decision 2: why the test may pass in BC's order), then the refused step it ran after (ADR-083 decision 5).
pub fn failure_tail(r: &TestResult) -> String {
    let mut tail: String = (r.errors_before_failure.iter())
        .cloned()
        .chain(stack_lines(&r.call_stack))
        .map(|line| format!("\n          {line}"))
        .collect();
    if let Some(h) = &r.order_hint {
        tail.push_str(&format!("\n          order hint: {}", h.text()));
    }
    // ADR-083 decision 5: the failure line shows only the message's first line; the reporter line is its last.
    if let Some(line) = &r.ran_after_refused {
        tail.push_str(&format!("\n          {line}"));
    }
    tail
}

/// [`junit`], with further properties per test (an impact run's change class, ADR-043 step 3).
pub fn junit_with(
    results: &[&TestResult],
    bc_build: Option<&str>,
    wall_s: f64,
    disabled: &dyn Fn(u32, &str) -> bool,
    baseline_assumptions: &[String],
    properties: &dyn Fn(&TestResult) -> Vec<(String, String)>,
) -> String {
    let suites = suites_of(results, &|i| disabled(results[i].codeunit, &results[i].test), &|i| {
        properties(results[i])
    });
    al_testrun::junit::write_with_baseline(
        &suites,
        al_testrun::junit::Dialect::Runner,
        bc_build,
        wall_s,
        baseline_assumptions,
    )
}

/// One suite per run of results of the same app and codeunit. `disabled` and `properties` take the result's index.
fn suites_of<'a>(
    results: &[&'a TestResult],
    disabled: &dyn Fn(usize) -> bool,
    properties: &dyn Fn(usize) -> Vec<(String, String)>,
) -> Vec<al_testrun::junit::Suite<'a>> {
    let mut suites: Vec<al_testrun::junit::Suite> = Vec::new();
    let mut i = 0;
    while i < results.len() {
        let first = results[i];
        let mut j = i;
        while j < results.len() && results[j].app == first.app && results[j].codeunit == first.codeunit {
            j += 1;
        }
        suites.push(al_testrun::junit::Suite {
            name: first.codeunit_name.clone(),
            codeunit: first.codeunit,
            properties: Vec::new(),
            cases: (i..j)
                .map(|k| {
                    let r = results[k];
                    al_testrun::junit::Case {
                        class: r.codeunit_name.clone(),
                        name: &r.test,
                        time: r.time.as_secs_f64(),
                        outcome: &r.outcome,
                        assumptions: &r.assumptions,
                        stack: if r.call_stack.is_empty() {
                            String::new()
                        } else {
                            stack_lines(&r.call_stack).join("\n")
                        },
                        disabled: disabled(k),
                        properties: {
                            let mut p = properties(k);
                            // `--tdd` (ADR-051 decision 8): the stubs a test ran.
                            if !r.stubs.is_empty() {
                                p.push(("stubbed".into(), r.stubs.join(", ")));
                            }
                            p.extend(crate::dev_endpoint_ui::junit_property(r));
                            p.extend(
                                (r.errors_before_failure.iter()).map(|l| ("errorBeforeFailure".into(), l.clone())),
                            );
                            // ADR-083 decision 5: the reporter line of a pass or failure after a refused step.
                            if let (Outcome::Pass | Outcome::Fail(_), Some(line)) = (&r.outcome, &r.ran_after_refused) {
                                p.push(("ran_after_refused".into(), line.clone()));
                            }
                            // ADR-070: why a failed test may pass in BC's order (decision 3), and the carried state a
                            // passing test read (decision 4).
                            match (&r.order_hint, &r.outcome) {
                                (Some(h), Outcome::Pass) => p.push(("singleInstanceCarried".into(), h.reads_text())),
                                (Some(h), _) => p.push(("orderHint".into(), h.text())),
                                (None, _) => {}
                            }
                            p
                        },
                    }
                })
                .collect(),
        });
        i = j;
    }
    suites
}

/// One part of a JUnit file that several runs fill (ADR-052 1.6: the own tests, then each run of each source).
#[derive(Debug, Clone, Default)]
pub struct JunitPart {
    pub results: Vec<TestResult>,
    /// Per result: its further properties (an impact run's change class).
    pub properties: Vec<Vec<(String, String)>>,
    /// Per result: Microsoft turns the test off.
    pub disabled: Vec<bool>,
    pub bc_build: Option<String>,
    pub baseline_assumptions: Vec<String>,
    /// Properties of every suite of the part (`test_source`).
    pub suite_properties: Vec<(String, String)>,
    /// Further properties of the part's first suite (`not_selected`).
    pub first_suite_properties: Vec<(String, String)>,
    /// A part with no result and first-suite properties gets an empty suite of this name, so that they are still in
    /// the file.
    pub empty_name: String,
}

/// One JUnit document of several parts, in their order.
pub fn junit_parts(parts: &[JunitPart], wall_s: f64) -> String {
    let mut suites: Vec<al_testrun::junit::Suite> = Vec::new();
    let mut baseline: Vec<String> = Vec::new();
    for part in parts {
        let first = &part.first_suite_properties;
        let refs: Vec<&TestResult> = part.results.iter().collect();
        let mut own = suites_of(&refs, &|i| part.disabled.get(i).copied().unwrap_or(false), &|i| {
            part.properties.get(i).cloned().unwrap_or_default()
        });
        if own.is_empty() && !first.is_empty() {
            own.push(al_testrun::junit::Suite {
                name: part.empty_name.clone(),
                codeunit: 0,
                cases: Vec::new(),
                properties: Vec::new(),
            });
        }
        for (k, suite) in own.iter_mut().enumerate() {
            suite.properties.extend(part.suite_properties.iter().cloned());
            if k == 0 {
                suite.properties.extend(first.iter().cloned());
            }
        }
        suites.extend(own);
        for b in &part.baseline_assumptions {
            if !baseline.contains(b) {
                baseline.push(b.clone());
            }
        }
    }
    let bc_build = parts.iter().find_map(|p| p.bc_build.as_deref());
    al_testrun::junit::write_with_baseline(&suites, al_testrun::junit::Dialect::Runner, bc_build, wall_s, &baseline)
}

#[cfg(test)]
pub(crate) mod tests {
    use super::*;

    // al-runner issue 10150 / ADR-083 decision 5: a failure after a refused step carries `ranAfterRefused` like a pass.
    #[test]
    fn a_failure_after_a_refused_step_has_the_ran_after_refused_field_and_junit_property() {
        let line = "ran after refused test X (no answer); the missing state may cause this";
        for (outcome, has) in [
            (Outcome::Pass, true),
            (Outcome::Fail(format!("boom\n{line}")), true),
            (Outcome::NotRun("r".into()), false),
        ] {
            let mut res = r(50100, "T", "A", outcome);
            res.ran_after_refused = Some(line.into());
            let row = test_row(RowOf::from(&res));
            assert_eq!(
                row.get("ranAfterRefused").and_then(|v| v.as_str()),
                has.then_some(line),
                "{row:?}"
            );
            let xml = junit(&[&res], None, 0.0, &|_, _| false, &[]);
            assert_eq!(xml.contains("ran_after_refused"), has, "{xml}");
        }
    }

    #[test]
    fn the_time_line_has_the_total_first_then_compile_run_and_rate() {
        use std::time::Duration as D;
        let line = time_line(D::from_millis(2280), D::from_millis(1240), D::from_millis(730), 440.0);
        assert_eq!(line, "  time        2.28 s   (compile 1.24 s, run 0.73 s, 440 tests/s)");
    }

    #[test]
    fn the_time_of_tests_that_ended_not_run_is_in_the_summary_and_the_json() {
        let c = Counts {
            total: 3,
            pass: 1,
            not_run: 2,
            not_run_time: std::time::Duration::from_millis(40_250),
            ..Default::default()
        };
        assert_eq!(
            summary_table(&c).last().unwrap(),
            "  spent 40.2 s on tests that ended not run"
        );
        assert_eq!(json_counts(&c)["notRunSeconds"], 40.25);
        // Under a second it stays out of the table.
        let quick = Counts {
            not_run_time: std::time::Duration::from_millis(900),
            ..c
        };
        assert_eq!(summary_table(&quick).len(), 3);
    }

    #[test]
    fn the_summary_table_aligns_counts_and_percentages() {
        let c = Counts {
            total: 8,
            pass: 6,
            fail: 0,
            not_run: 2,
            flagged: 0,
            dotnet_unavailable: 0,
            ..Default::default()
        };
        assert_eq!(
            summary_table(&c),
            vec![
                "  passed        6   75.0 %",
                "  failed        0    0.0 %",
                "  not run       2   25.0 %"
            ]
        );
    }

    #[test]
    fn only_dependency_lines_that_matter_show_by_default() {
        assert!(!dependency_line_is_problem(
            "dependency note: C/.alpackages/Microsoft_Any_27.app: the package has no NavxManifest.xml"
        ));
        assert!(dependency_line_is_problem(
            "dependency note: X.app: app.json holds a build variable"
        ));
        assert!(dependency_line_is_problem("dependency skipped: Y"));
        assert!(!dependency_line_is_problem("fetching the feed"));
    }

    #[test]
    fn an_incomplete_baseline_is_one_short_line_and_a_complete_one_is_silent() {
        assert_eq!(
            baseline_warning(16, 17).as_deref(),
            Some("baseline incomplete: 16 of 17 install roots ran to their end (--verbose for details)")
        );
        assert_eq!(baseline_warning(17, 17), None);
        assert_eq!(baseline_warning(0, 0), None);
    }

    pub(crate) fn r(cu: u32, name: &str, test: &str, outcome: Outcome) -> TestResult {
        TestResult {
            suite: 0,
            app: 0,
            codeunit: cu,
            codeunit_name: name.into(),
            test: test.into(),
            outcome,
            call_stack: String::new(),
            frames: Vec::new(),
            assumptions: Vec::new(),
            time: std::time::Duration::ZERO,
            coverage: Vec::new(),
            messages: Vec::new(),
            captured: None,
            impact: Vec::new(),
            stubs: Vec::new(),
            ui_answered: Vec::new(),
            slept_ms: 0,
            entered: Vec::new(),
            dotnet: false,
            order_hint: None,
            cells: None,
            skipped_by_option: false,
            ran_after_refused: None,
            errors_before_failure: Vec::new(),
            refusal: None,
        }
    }

    #[test]
    fn junit_parts_put_every_run_in_one_file_with_its_source_properties() {
        let own = JunitPart {
            results: vec![r(1, "Own", "O", Outcome::Pass)],
            ..Default::default()
        };
        let source = JunitPart {
            results: vec![
                r(5, "Ms", "M1", Outcome::Pass),
                r(6, "Ms2", "M2", Outcome::Fail("x".into())),
            ],
            properties: vec![vec![("impact_class".into(), "same, reached".into())], Vec::new()],
            disabled: vec![false, true],
            bc_build: Some("29.0.1.2".into()),
            suite_properties: vec![("test_source".into(), "microsoft".into())],
            ..Default::default()
        };
        let not_selected = vec![("not_selected".to_string(), "40".to_string())];
        let source = JunitPart {
            first_suite_properties: not_selected.clone(),
            ..source
        };
        let nothing = JunitPart {
            suite_properties: vec![("test_source".into(), "microsoft".into())],
            first_suite_properties: not_selected,
            empty_name: "microsoft Tests-B".into(),
            ..Default::default()
        };
        let x = junit_parts(&[own, source, nothing], 1.0);
        assert!(x.contains("<testsuites tests=\"3\" failures=\"1\""), "{x}");
        assert_eq!(x.matches("<testsuite ").count(), 4, "{x}");
        assert!(
            x.contains("<property name=\"codeunit\" value=\"5\" /><property name=\"test_source\" value=\"microsoft\" /><property name=\"not_selected\" value=\"40\" />"),
            "{x}"
        );
        assert!(
            x.contains("<property name=\"codeunit\" value=\"6\" /><property name=\"test_source\" value=\"microsoft\" /></properties>"),
            "{x}"
        );
        assert!(
            x.contains("<property name=\"codeunit\" value=\"1\" /></properties>"),
            "{x}"
        );
        // A source run that selected nothing still says how many it left out.
        assert!(x.contains("<testsuite name=\"microsoft Tests-B\" tests=\"0\""), "{x}");
        assert!(x.contains("impact_class") && x.contains("disabled_by_microsoft"), "{x}");
        assert!(x.contains("29.0.1.2"), "{x}");
    }

    #[test]
    fn json_has_the_shape_of_v2_and_rows_for_the_tests_not_run() {
        let mut slow = r(
            1,
            "A",
            "Slow",
            Outcome::NotRun(
                "the test used more than the time limit of 5 s of CPU time and was stopped (--test-timeout-secs); x"
                    .into(),
            ),
        );
        slow.time = std::time::Duration::from_millis(5000);
        let mut f = r(1, "A", "Bad", Outcome::Fail("boom".into()));
        f.call_stack = "\"A\"(CodeUnit 1).Bad line 1".into();
        f.time = std::time::Duration::from_millis(12);
        let rs = [
            r(1, "A", "Good", Outcome::Pass),
            f,
            r(2, "B", "Refused", Outcome::NotRun("no provider\nsecond line".into())),
            slow,
        ];
        let refs: Vec<&TestResult> = rs.iter().collect();
        let text = json(&refs, 1, 1.23456);
        assert!(text.starts_with("{\n"), "{text}");
        let v: serde_json::Value = serde_json::from_str(&text).unwrap();
        assert_eq!(
            (v["passed"].as_u64(), v["failed"].as_u64(), v["errors"].as_u64()),
            (Some(1), Some(1), Some(2))
        );
        assert_eq!(
            (v["total"].as_u64(), v["skipped"].as_u64(), v["exitCode"].as_u64()),
            (Some(4), Some(0), Some(1))
        );
        assert_eq!(v["wallSeconds"].as_f64(), Some(1.235));
        let t = &v["tests"];
        assert_eq!(t[0]["name"], "Codeunit1.Good");
        assert_eq!(t[0]["status"], "pass");
        assert!(t[0].get("message").is_none() && t[0].get("durationMs").is_none());
        assert_eq!(
            (
                t[1]["status"].as_str(),
                t[1]["message"].as_str(),
                t[1]["durationMs"].as_u64()
            ),
            (Some("fail"), Some("boom"), Some(12))
        );
        assert_eq!(t[1]["stackTrace"], "\"A\"(CodeUnit 1).Bad line 1");
        assert_eq!(t[2]["name"], "Codeunit2.Refused");
        assert_eq!(
            (t[2]["status"].as_str(), t[2]["message"].as_str()),
            (Some("error"), Some("NotRun: out-of-scope: no provider"))
        );
        assert_eq!(t[3]["message"], "Test exceeded 5s timeout.");
        assert_eq!(t[3]["clock"], "cpu");
        assert!(t[0].get("clock").is_none() && t[2].get("clock").is_none());
    }

    /// Issue 5793: a test the summed Sleep time stopped (a virtual clock) has the same message as one the CPU limit
    /// stopped, and `clock: "virtual"` tells the two apart. `durationMs` stays the real time.
    #[test]
    fn json_marks_a_test_the_sleep_time_stopped_as_stopped_on_the_virtual_clock() {
        let mut slept = r(
            1,
            "A",
            "LongSleep",
            Outcome::NotRun(
                "the test used more than the time limit of 3 s and was stopped (--test-timeout-secs): its Sleep calls asked to wait 600000 ms in total (Sleep does not wait here; the time it asks for counts toward the limit)"
                    .into(),
            ),
        );
        slept.time = std::time::Duration::from_millis(7);
        let rs = [slept];
        let refs: Vec<&TestResult> = rs.iter().collect();
        let v: serde_json::Value = serde_json::from_str(&json(&refs, 7, 0.1)).unwrap();
        let t = &v["tests"][0];
        assert_eq!(t["message"], "Test exceeded 3s timeout.");
        assert_eq!(t["clock"], "virtual");
        assert_eq!(t["durationMs"], 7);
    }

    /// Issue 8168: a test the wall clock stopped (the backstop, or no CPU clock) has the same message as one the CPU limit
    /// stopped, and `clock: "wall"`; in a test method and in the codeunit's OnRun.
    #[test]
    fn json_marks_a_test_the_wall_clock_stopped_as_stopped_on_the_wall_clock() {
        let rs = [
            r(
                1,
                "A",
                "Waits",
                Outcome::NotRun(
                    "the test used more than the time limit of 4 s of wall time and was stopped (--test-timeout-secs); BC may have ended it differently or not at all"
                        .into(),
                ),
            ),
            r(
                1,
                "A",
                "OnRunWaits",
                Outcome::NotRun(
                    "the test used more than the time limit of 4 s of wall time and was stopped (--test-timeout-secs) in the test codeunit's OnRun trigger, before its tests; BC may have ended it differently or not at all"
                        .into(),
                ),
            ),
        ];
        let refs: Vec<&TestResult> = rs.iter().collect();
        let v: serde_json::Value = serde_json::from_str(&json(&refs, 7, 0.1)).unwrap();
        for t in v["tests"].as_array().unwrap() {
            assert_eq!(t["message"], "Test exceeded 4s timeout.");
            assert_eq!(t["clock"], "wall");
        }
    }

    #[test]
    fn exit_codes_follow_the_rank_failure_then_not_run() {
        let c = |pass, fail, not_run| Counts {
            total: pass + fail + not_run,
            pass,
            flagged: 0,
            fail,
            not_run,
            dotnet_unavailable: 0,
            ..Default::default()
        };
        assert_eq!(exit_code(&c(3, 0, 0), false), 0);
        assert_eq!(exit_code(&c(2, 1, 0), false), 1);
        assert_eq!(exit_code(&c(2, 0, 1), false), 7);
        assert_eq!(exit_code(&c(2, 0, 1), true), 0);
        assert_eq!(exit_code(&c(1, 1, 1), true), 1);
        assert_eq!(exit_code(&c(0, 0, 0), true), 6);
    }

    #[test]
    fn tests_stopped_by_a_missing_dotnet_helper_have_their_own_exit_code_and_warning() {
        let rs = [
            r(1, "A", "T1", Outcome::Pass),
            r(
                1,
                "A",
                "T2",
                Outcome::NotRun("dotnet-unavailable: DotNet 'System.Convert' sidecar not built; run ...".into()),
            ),
            r(1, "A", "T3", Outcome::NotRun("something else".into())),
        ];
        let c = Counts::of(rs.iter());
        assert_eq!((c.not_run, c.dotnet_unavailable), (2, 1));
        assert_eq!(exit_code(&c, false), 8);
        assert_eq!(
            exit_code(&c, true),
            0,
            "--allow-not-run is the user's word that not run is fine"
        );
        let w = dotnet_warning(&c, "dotnet-unavailable: DotNet 'System.Convert' sidecar not built").unwrap();
        assert!(w.contains("DotNet unavailable: 1 test(s)"), "{w}");
        // The reason names its own remedy; the warning adds no advice that fits only one cause, and keeps the whole reason.
        assert!(!w.contains("--dotnet-sidecar"), "{w}");
        let long = format!(
            "dotnet-unavailable: DotNet 'System.Convert' {} downloading is off",
            "x".repeat(200)
        );
        assert!(dotnet_warning(&c, &long).unwrap().contains("downloading is off"));
        assert!(
            w.contains("sidecar not built") && !w.contains("dotnet-unavailable"),
            "{w}"
        );
        let none = Counts::of(rs[..1].iter().chain(rs[2..].iter()));
        assert_eq!(exit_code(&none, false), 7);
        assert!(dotnet_warning(&none, "").is_none());
    }

    #[test]
    fn the_no_test_data_note_is_only_for_a_run_on_microsoft_apps_without_data() {
        assert!(
            needs_no_data_note(true, false),
            "Microsoft apps and no data: the note applies"
        );
        assert!(!needs_no_data_note(true, true), "data is open");
        assert!(
            !needs_no_data_note(false, false),
            "no Microsoft app: no CRONUS company is needed"
        );
        let c = Counts::of([r(1, "A", "T1", Outcome::Fail("x".into()))].iter());
        assert!(summary_line(&c, true).ends_with("(no test data: failures are mostly missing setup data and are not trusted; the not-run counts and reasons are)"));
        assert!(!summary_line(&c, false).contains("no test data"));
    }

    /// Al-runner issue 9971: a not-run row names where the refusal was raised, the routines innermost first
    /// (`raisedIn`) or the routine a refusal decided before the run belongs to (`refusedIn`); other outcomes and a
    /// refusal with no place recorded get neither key.
    #[test]
    fn a_not_run_row_carries_where_it_was_refused() {
        use al_testrun::explain::{StackLine, TestDetail};
        let line = |who: &str, at: &str| StackLine {
            who: who.into(),
            at: at.into(),
        };
        let mut run = r(1, "A", "T1", Outcome::NotRun("refused".into()));
        run.refusal = Some(std::sync::Arc::new(TestDetail {
            raised_in: vec![
                line("codeunit 2 \"B\".Inner", "a: src/b.al:9:5"),
                line("codeunit 1 \"A\".T1", "a: src/a.al:4:9"),
            ],
            ..Default::default()
        }));
        let row = test_row(RowOf::from(&run));
        assert_eq!(
            row["raisedIn"],
            serde_json::json!([
                {"who": "codeunit 2 \"B\".Inner", "at": "a: src/b.al:9:5"},
                {"who": "codeunit 1 \"A\".T1", "at": "a: src/a.al:4:9"}
            ])
        );
        assert!(!row.contains_key("refusedIn"));
        run.refusal = Some(std::sync::Arc::new(TestDetail {
            refused_in: Some(line("codeunit 1 \"A\".T1", "a: src/a.al:3:5")),
            ..Default::default()
        }));
        let row = test_row(RowOf::from(&run));
        assert_eq!(row["refusedIn"]["at"], "a: src/a.al:3:5");
        assert!(!row.contains_key("raisedIn"));
        run.refusal = None;
        let row = test_row(RowOf::from(&run));
        assert!(!row.contains_key("raisedIn") && !row.contains_key("refusedIn"));
        let mut pass = r(1, "A", "T2", Outcome::Pass);
        pass.refusal = Some(Default::default());
        assert!(!test_row(RowOf::from(&pass)).contains_key("raisedIn"));
    }

    /// ADR-083 decision 5: a pass after a refused step carries the reporter line in the JUnit property `ran_after_refused`
    /// and the JSON field `ranAfterRefused` (the same row writer serves `al-runner serve`); a failure carries it in its
    /// message, and on the console under its first line.
    #[test]
    fn a_pass_after_a_refused_step_names_the_step_in_junit_and_json() {
        let line = "ran after refused test T1 (r); the missing state may cause this";
        let mut pass = r(1, "A", "T2", Outcome::Pass);
        pass.assumptions = vec![al_testrun::assumptions::Assumption::RanAfterRefusedStep];
        pass.ran_after_refused = Some(line.into());
        let mut fail = r(1, "A", "T3", Outcome::Fail(format!("x\n{line}")));
        fail.assumptions = pass.assumptions.clone();
        fail.ran_after_refused = pass.ran_after_refused.clone();
        let x = junit(&[&pass, &fail], None, 0.0, &|_, _| false, &[]);
        assert!(
            x.contains(&format!("name=\"T2\" time=\"0.000\"><properties><property name=\"assumptions\" value=\"ran-after-refused-step\" /><property name=\"ran_after_refused\" value=\"{line}\" /></properties></testcase>")),
            "{x}"
        );
        assert_eq!(x.matches("name=\"ran_after_refused\"").count(), 2, "{x}");
        let row = test_row(RowOf::from(&pass));
        assert_eq!(row["ranAfterRefused"], serde_json::json!(line));
        assert_eq!(row["flagged"], serde_json::json!(true));
        let row = test_row(RowOf::from(&fail));
        assert_eq!(row["ranAfterRefused"], serde_json::json!(line));
        assert!(row["message"].as_str().unwrap().ends_with(line), "{row:?}");
        // The console shows a failure's first line; the reporter line goes under it.
        assert!(
            failure_tail(&fail).ends_with(&format!("\n          {line}")),
            "{}",
            failure_tail(&fail)
        );
    }

    /// Al-runner issue 9914: a row that ran through an unprobed assumption is flagged whatever its outcome; the summary
    /// counts the flagged passes only.
    #[test]
    fn a_row_that_ran_through_an_assumption_is_flagged_whatever_its_outcome() {
        for outcome in [
            Outcome::Fail("x".into()),
            Outcome::NotRun("x".into()),
            Outcome::Skipped("x".into()),
        ] {
            let mut row = r(1, "A", "T1", outcome);
            assert_eq!(test_row(RowOf::from(&row)).get("flagged"), None);
            row.assumptions = vec![al_testrun::assumptions::Assumption::TextDigitsToInteger];
            let doc: serde_json::Value = serde_json::from_str(&json(&[&row], 1, 1.0)).unwrap();
            assert_eq!(doc["tests"][0]["flagged"], serde_json::json!(true), "{doc}");
            assert_eq!(doc["flagged"], serde_json::json!(0), "{doc}");
        }
    }

    /// Al-runner issue 12835: a flagged row of the `--output-json` document names the ids of the JUnit property
    /// `assumptions`, in its order; a row without `flagged` has the same bytes as before the field.
    #[test]
    fn a_flagged_row_names_its_assumptions_as_junit_does() {
        use al_testrun::assumptions::Assumption;
        let mut one = r(1, "A", "T1", Outcome::Pass);
        one.assumptions = vec![Assumption::VersionInheritsNearestMeasured];
        let mut two = r(1, "A", "T2", Outcome::Fail("x".into()));
        // Not in the order of the ids, so a sort would show.
        two.assumptions = vec![
            Assumption::TextDigitsToInteger,
            Assumption::CodeCoverageSnapshotWhileLogging,
        ];
        let clean = r(1, "A", "T3", Outcome::Pass);
        let doc: serde_json::Value = serde_json::from_str(&json(&[&one, &two, &clean], 1, 1.0)).unwrap();
        assert_eq!(
            doc["tests"][0]["assumptions"],
            serde_json::json!(["version-inherits-nearest-measured"])
        );
        assert_eq!(
            doc["tests"][1]["assumptions"],
            serde_json::json!(["text-digits-to-integer", "code-coverage-snapshot-while-logging"])
        );
        let x = junit(&[&one, &two], None, 0.0, &|_, _| false, &[]);
        assert!(x.contains("value=\"version-inherits-nearest-measured\""), "{x}");
        assert!(
            x.contains("value=\"text-digits-to-integer,code-coverage-snapshot-while-logging\""),
            "{x}"
        );
        assert_eq!(
            serde_json::to_string(&test_row(RowOf::from(&clean))).unwrap(),
            r#"{"codeunit":1,"codeunitName":"A","method":"T3","name":"Codeunit1.T3","status":"pass"}"#
        );
    }

    #[test]
    fn a_pass_that_ran_through_an_assumption_is_flagged_in_the_summary_and_junit_and_still_a_pass() {
        let mut flagged = r(1, "A", "T1", Outcome::Pass);
        flagged.assumptions = vec![
            al_testrun::assumptions::Assumption::TextDigitsToInteger,
            al_testrun::assumptions::Assumption::CodeCoverageSnapshotWhileLogging,
        ];
        let rs = [
            flagged,
            r(1, "A", "T2", Outcome::Pass),
            r(1, "A", "T3", Outcome::Fail("x".into())),
        ];
        let c = Counts::of(rs.iter());
        assert_eq!((c.pass, c.flagged), (2, 1));
        assert_eq!(
            summary_line(&c, false),
            "Tests: 3 total, 2 passed (1 flagged: rely on unprobed assumptions), 1 failed, 0 not run"
        );
        let clean = Counts::of(rs[1..].iter());
        assert_eq!(
            summary_line(&clean, false),
            "Tests: 2 total, 1 passed, 1 failed, 0 not run"
        );
        let refs: Vec<&TestResult> = rs.iter().collect();
        let x = junit(&refs, None, 0.0, &|_, _| false, &[]);
        assert!(
            x.contains("name=\"T1\" time=\"0.000\"><properties><property name=\"assumptions\" value=\"text-digits-to-integer,code-coverage-snapshot-while-logging\" /></properties></testcase>"),
            "{x}"
        );
        assert!(x.contains("name=\"T2\" time=\"0.000\" />"), "{x}");
        assert!(x.contains("failures=\"1\""), "{x}");
        assert!(
            !x.contains("name=\"T1\"><skipped") && !x.contains("name=\"T1\"><failure"),
            "{x}"
        );
    }

    /// A test the test runner skipped (`Outcome::Skipped`, al-runner issue 6924) is in the total and its own count, in the
    /// JSON as `status: skipped`, in JUnit as `<skipped>`; it is no pass, failure or refusal and does not change the exit code.
    #[test]
    fn a_test_the_runner_skipped_is_counted_apart_and_does_not_fail_the_run() {
        let rs = [
            r(1, "A", "T1", Outcome::Pass),
            r(1, "A", "T2", Outcome::Skipped("by the runner".into())),
        ];
        let refs: Vec<&TestResult> = rs.iter().collect();
        let c = Counts::of(rs.iter());
        assert_eq!((c.total, c.pass, c.fail, c.not_run, c.skipped), (2, 1, 0, 0, 1));
        assert_eq!(
            summary_line(&c, false),
            "Tests: 2 total, 1 passed, 0 failed, 0 not run, 1 skipped"
        );
        assert_eq!(exit_code(&c, false), 0);
        let v: serde_json::Value = serde_json::from_str(&json(&refs, 0, 0.0)).unwrap();
        assert_eq!(
            (v["skipped"].as_u64(), v["notRun"].as_u64(), v["errors"].as_u64()),
            (Some(1), Some(0), Some(0))
        );
        assert_eq!(v["tests"][1]["status"], "skipped");
        assert_eq!(v["tests"][1]["message"], "by the runner");
        let x = junit(&refs, None, 0.0, &|_, _| false, &[]);
        assert!(
            x.contains("<skipped message=\"by the runner\" />") && x.contains("skipped=\"1\""),
            "{x}"
        );
    }

    #[test]
    fn a_control_character_in_a_message_is_shown_as_an_escape() {
        // Tests-Workflow has a failure whose text holds a NUL (`Expected:<asdf\0>`): printed raw it made
        // the whole output a binary file to grep and to a terminal.
        assert_eq!(
            first_line("Expected:<asdf\u{0}> and \u{7}bell\tab", 80),
            "Expected:<asdf\\x00> and \\x07bell\tab"
        );
    }

    #[test]
    fn junit_groups_by_codeunit_and_escapes() {
        let rs = [
            r(1, "A <b>", "T1", Outcome::Pass),
            r(1, "A <b>", "T2", Outcome::Fail("bad \"x\"\nline2".into())),
            r(2, "B", "T3", Outcome::NotRun("no & way".into())),
        ];
        let refs: Vec<&TestResult> = rs.iter().collect();
        let x = junit(&refs, Some("27.5.1.2"), 1.5, &|_, _| false, &[]);
        assert!(
            x.contains("<testsuites tests=\"3\" failures=\"1\" errors=\"0\" skipped=\"1\" time=\"1.500\">"),
            "{x}"
        );
        assert!(
            x.contains("<testsuite name=\"A &lt;b&gt;\" tests=\"2\" failures=\"1\""),
            "{x}"
        );
        assert!(x.contains("<failure message=\"bad &quot;x&quot;&#10;line2\" />"), "{x}");
        assert!(x.contains("<skipped message=\"no &amp; way\" />"), "{x}");
        assert!(x.contains("name=\"bc_build\" value=\"27.5.1.2\""), "{x}");
        assert_eq!(x.matches("<testsuite ").count(), 2);
    }

    #[test]
    fn junit_carries_the_time_of_each_test_and_the_sum_for_its_codeunit() {
        let mut a = r(1, "A", "T1", Outcome::Pass);
        a.time = std::time::Duration::from_millis(1250);
        let mut b = r(1, "A", "T2", Outcome::Fail("x".into()));
        b.time = std::time::Duration::from_millis(500);
        let mut c = r(1, "A", "T3", Outcome::NotRun("y".into()));
        c.time = std::time::Duration::ZERO;
        let refs = [&a, &b, &c];
        let x = junit(&refs, None, 2.0, &|_, _| false, &[]);
        assert!(
            x.contains("<testcase classname=\"A\" name=\"T1\" time=\"1.250\" />"),
            "{x}"
        );
        assert!(x.contains("name=\"T2\" time=\"0.500\">"), "{x}");
        assert!(x.contains("name=\"T3\" time=\"0.000\">"), "{x}");
        assert!(
            x.contains("<testsuite name=\"A\" tests=\"3\" failures=\"1\" errors=\"0\" skipped=\"1\" time=\"1.750\">"),
            "{x}"
        );
    }

    #[test]
    fn junit_puts_the_call_stack_in_the_failure_and_names_an_unknown_frame() {
        let mut f = r(1, "A", "T1", Outcome::Fail("boom".into()));
        f.call_stack = format!(
            "\"A\"(CodeUnit 1).Inner line 2\n{}\n\"A\"(CodeUnit 1).T1 line 1",
            al_testrun::UNTRACKED_CALL_STACK
        );
        let refs = [&f];
        let x = junit(&refs, None, 0.0, &|_, _| false, &[]);
        assert!(x.contains("<failure message=\"boom\">&quot;A&quot;(CodeUnit 1).Inner line 2&#10;(a frame whose format is not known)&#10;"), "{x}");
        assert!(x.contains("</failure>"), "{x}");
        assert!(!x.contains(al_testrun::UNTRACKED_CALL_STACK), "{x}");
    }
}

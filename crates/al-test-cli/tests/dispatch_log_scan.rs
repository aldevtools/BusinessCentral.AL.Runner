//! Every builtin AL code runs reaches the recorders that read it (al-vm `fieldref_reach.rs` and the runner's log) through one
//! entry, `Session::note_dispatch`: the scan fails when `Session::runner_log_op` gets a caller other than that entry, when
//! a dispatch site of al-vm calls the entry that is not listed in [`SITES`] (a new site is added there, where review sees it),
//! or when the run loop gets a second way to a builtin: a second caller of a dispatch function ([`DISPATCH`]) or a second
//! arm for a dispatch op ([`DISPATCH_ARMS`]).
//! The other two parts of the check: `exec::Op::session_effect` (every op classed, no catch-all arm) and
//! `exec/builtin_log_tests.rs` (every builtin id compiles to one op that passes the entry). Exempt: test code and comments.

mod rust_scan;

use rust_scan::{blank, production_files, root};
use std::collections::BTreeMap;

/// Each file of al-vm that calls `note_dispatch`, with how many calls: `op_builtin`, `run_special` and `op_dotnet` in
/// `exec/run.rs`, the subscriber dispatch in `dispatch.rs`.
const SITES: &[(&str, usize)] = &[("crates/al-vm/src/dispatch.rs", 1), ("crates/al-vm/src/exec/run.rs", 3)];

/// The functions that run a builtin, a DotNet call or a special call, each called once, from `exec/run.rs`: the ops' arms
/// call `op_builtin`, `run_special` and `op_dotnet`, which call the entry, then `run_builtin`, `run_plain_builtin`,
/// `run_stream_builtin` and `run_dotnet`.
const DISPATCH: &[&str] = &[
    "run_builtin",
    "run_plain_builtin",
    "run_stream_builtin",
    "run_dotnet",
    "run_special",
    "op_builtin",
    "op_dotnet",
];

/// The run loop's file and the ops that dispatch, each with one arm there.
const RUN_LOOP: &str = "crates/al-vm/src/exec/run.rs";
const DISPATCH_ARMS: &[&str] = &["Op::Builtin {", "Op::Special {", "Op::DotNet {"];

/// The calls of `name` in `code` (comments and literals blanked): `name(` not part of a longer name and not its `fn` item.
fn calls(code: &str, name: &str) -> usize {
    let pat = format!("{name}(");
    code.match_indices(&pat)
        .filter(|(i, _)| {
            let before = code[..*i].trim_end();
            let ident = code[..*i]
                .chars()
                .next_back()
                .is_some_and(|c| c.is_alphanumeric() || c == '_');
            !ident && !before.ends_with("fn")
        })
        .count()
}

fn callers(name: &str) -> BTreeMap<String, usize> {
    production_files(&root(), "al-vm")
        .into_iter()
        .filter_map(|(path, text)| {
            let code: String = blank(&text).into_iter().collect();
            let n = calls(&code, name);
            (n > 0).then_some((path, n))
        })
        .collect()
}

#[test]
fn runner_log_op_has_one_caller_the_dispatch_entry() {
    let found = callers("runner_log_op");
    let want: BTreeMap<String, usize> = [("crates/al-vm/src/storage_checkpoint.rs".to_string(), 1)].into();
    assert_eq!(found, want, "only `Session::note_dispatch` calls `runner_log_op`");
}

#[test]
fn every_dispatch_site_is_listed() {
    let found = callers("note_dispatch");
    let want: BTreeMap<String, usize> = SITES.iter().map(|(p, n)| (p.to_string(), *n)).collect();
    assert_eq!(found, want, "a new dispatch site of `note_dispatch` is listed in SITES");
}

#[test]
fn a_call_is_counted_and_an_item_is_not() {
    assert_eq!(calls("fn f(&mut self) { self.f(x); g.f(y); ff(z); }", "f"), 2);
}

#[test]
fn each_dispatch_function_has_one_caller_in_the_run_loop() {
    for name in DISPATCH {
        let want: BTreeMap<String, usize> = [(RUN_LOOP.to_string(), 1)].into();
        assert_eq!(callers(name), want, "`{name}` is called once, from the run loop");
    }
}

#[test]
fn each_dispatch_op_has_one_arm_in_the_run_loop() {
    let (_, text) = production_files(&root(), "al-vm")
        .into_iter()
        .find(|(path, _)| path == RUN_LOOP)
        .expect("the run loop's file");
    let code: String = blank(&text).into_iter().collect();
    for pat in DISPATCH_ARMS {
        assert_eq!(code.matches(pat).count(), 1, "`{pat}` is matched once in the run loop");
    }
}

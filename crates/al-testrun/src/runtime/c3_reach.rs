//! The ADR-086 step 2 counting diagnostic (al-vm `exec/reach.rs`) per test: on under `AL_C3_REACH`, it prints one
//! stderr line per test, `C3REACH <codeunit id>::<method>`, then the counts of [`al_vm::reach::TestReach`] in field
//! order, then three id lists: the test's marks, and its marks if the marks the codeunit's OnRun left were not carried
//! into it (the OnRun marks it did not set again itself: by `assume` or a marked use, or also by `add_hit_bits`). It
//! changes no result.

use super::Lowered;
use al_builtins::assumptions::{self, HitBits};
use std::cell::Cell;
use std::sync::OnceLock;

fn on() -> bool {
    static ON: OnceLock<bool> = OnceLock::new();
    *ON.get_or_init(|| {
        let on = std::env::var_os("AL_C3_REACH").is_some();
        if on {
            al_vm::reach::enable();
        }
        on
    })
}

thread_local! {
    /// The marks the running test got only from its codeunit's OnRun.
    static ON_RUN: Cell<HitBits> = const { Cell::new(HitBits::EMPTY) };
}

/// A test starts with the marks `on_run` that only its codeunit's OnRun left: what earlier code did is not its.
pub(super) fn start(on_run: HitBits) {
    if on() {
        al_vm::reach::take_test();
        assumptions::take_origin_hits();
        ON_RUN.with(|o| o.set(on_run));
    }
}

/// The test `method` of codeunit `object` ended: its line.
pub(super) fn end(lowered: &Lowered, object: usize, method: &str) {
    if !on() {
        return;
    }
    let r = al_vm::reach::take_test();
    let id = lowered
        .program
        .objects
        .get(object)
        .and_then(|o| o.id)
        .unwrap_or_default();
    let marks = assumptions::peek_hit_bits();
    let (used, added) = assumptions::take_origin_hits();
    let on_run = ON_RUN.with(Cell::get);
    let ids = |b: HitBits| b.assumptions().map(|a| a.info().id).collect::<Vec<_>>().join(",");
    eprintln!(
        "C3REACH\tCodeunit {id}::{method}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}",
        r.uses,
        r.outside,
        r.branch_assert,
        r.branch_test,
        r.branch_setup,
        r.check,
        r.raise_origin,
        r.raise_call,
        ids(marks),
        ids(marks.without(on_run.without(used))),
        ids(marks.without(on_run.without(used | added))),
    );
}

//! The ADR-086 step 2 counting diagnostic (al-vm `exec/reach.rs`) per test: on under `AL_C3_REACH`, it prints one
//! stderr line per test, `C3REACH <codeunit id>::<method> uses outside branch check raise`. It changes no result.

use super::Lowered;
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

/// A test starts: what earlier code did is not its.
pub(super) fn start() {
    if on() {
        al_vm::reach::take_test();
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
    eprintln!(
        "C3REACH\tCodeunit {id}::{method}\t{}\t{}\t{}\t{}\t{}",
        r.uses, r.outside, r.branch, r.check, r.raise
    );
}

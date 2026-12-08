//! A marked value that reached an effect the marks do not follow (`tracked.rs`): refuse the test, or flag it and keep
//! the reason for the tests after it (review round 1 of PR 10360, H1).

use super::tracked;
use al_builtins::assumptions::{self, HitSet};

/// A value marked with `tracked::REFUSED_SOURCE` reached an effect the marks do not follow (`why`, the refusal text).
/// The test is refused when it read a row the assumed install code wrote itself. Otherwise it is flagged with that
/// mark here, the one place a test that main ran gains the id, and `why` is kept for the tests after it (`leaked`).
pub(super) fn unfollowed(leaked: &mut Option<String>, why: Option<String>) -> Option<String> {
    let why = why?;
    if assumptions::install_rows_read().has(tracked::REFUSED_SOURCE) {
        return Some(why);
    }
    assumptions::flag(assumptions::HitBits::EMPTY.with(tracked::REFUSED_SOURCE));
    leaked.get_or_insert(why);
    None
}

/// A value that carries `m` decided the course of the running test (a conditional jump, a check, an instruction that
/// raises or may raise). When `m` holds the mark of `tracked::REFUSED_SOURCE`, `decided` keeps that mark for the
/// effects after it (`tracked::refusal`), and the decision is kept for the tests after this one (`leaked`): what the
/// test wrote or left out after it depended on the marked value and carries no mark, so they run as after a test
/// refused while it ran. Main refuses the test that read the source and runs the tests after it that way, so this
/// takes no clean pass of main. The marks of every other source decide as before.
pub(super) fn decide(decided: &mut HitSet, leaked: &mut Option<String>, m: HitSet) {
    if tracked::refused(m) {
        *decided = *decided | m;
        leaked.get_or_insert_with(tracked::decision);
    }
}

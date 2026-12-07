//! A marked value that reached an effect the marks do not follow (`tracked.rs`): refuse the test, or flag it and keep
//! the reason for the tests after it (review round 1 of PR 10360, H1).

use super::tracked;
use al_builtins::assumptions;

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

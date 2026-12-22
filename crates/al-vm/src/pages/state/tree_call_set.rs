//! The calls the test client made on a page and its direct parts since it opened, as facts that do not fill up
//! (`TreeCallSet`, field `PageState::tree_call_set` of the top-level page): `PageState::tree_calls` keeps only the first
//! ones, in order, and a count of calls is no shape (CLAUDE.md rule 3). Written by `pages/pinned_shape.rs`
//! (`note_tree_call`, `test_call_ended`); read by `Session::test_calls_since_open_only` and `pages/part_caption.rs`.

use crate::pages::pinned_shape::TestCall;
use al_builtins::page_op::PageMethod;

#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct TreeCallSet {
    /// Each distinct call, with the control index of the part it was made on (`None` for the page itself).
    calls: Vec<(Option<usize>, TestCall)>,
    /// A Next or GoToKey answered No or raised.
    move_unanswered: bool,
    /// The test wrote to the store between two calls.
    written_between: bool,
}

impl TreeCallSet {
    pub fn started(&mut self, part: Option<usize>, call: TestCall, written_since_last: bool) {
        if !self.calls.contains(&(part, call)) {
            self.calls.push((part, call));
        }
        self.written_between |= written_since_last;
    }

    /// A call of `method` ended; `unanswered` when it answered No or raised.
    pub fn ended(&mut self, method: PageMethod, unanswered: bool) {
        self.move_unanswered |= unanswered && matches!(method, PageMethod::Next | PageMethod::GoToKey);
    }

    pub fn move_unanswered(&self) -> bool {
        self.move_unanswered
    }

    pub fn written_between(&self) -> bool {
        self.written_between
    }

    /// Whether `allowed` holds for every call, given the part it was made on.
    pub fn all(&self, mut allowed: impl FnMut(Option<usize>, TestCall) -> bool) -> bool {
        self.calls.iter().all(|&(part, call)| allowed(part, call))
    }
}

//! The calls the test client made on a page and its direct parts since it opened, as facts that do not fill up
//! (`TreeCallSet`, field `PageState::tree_call_set` of the top-level page): `PageState::tree_calls` keeps only the first
//! ones, in order, and a count of calls is no shape (CLAUDE.md rule 3). Written by `pages/pinned_shape.rs`
//! (`note_tree_call`, `test_call_ended`); read by `Session::test_calls_since_open_only`, `pages/part_caption.rs` and `pages/read_only_host_part.rs`.

use crate::pages::pinned_shape::TestCall;
use al_builtins::page_op::PageMethod;

#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct TreeCallSet {
    /// Each distinct call, with the control index of the part it was made on (`None` for the page itself).
    calls: Vec<(Option<usize>, TestCall)>,
    /// A Next, Previous or GoToKey answered No or raised.
    move_unanswered: bool,
    /// The test wrote to the store between two calls.
    written_between: bool,
    /// The test invoked an action control of the page or of a part.
    control_invoked: bool,
}

impl TreeCallSet {
    /// `control`: the call was made on a control (an action's `Invoke`; a built-in action is no control).
    pub fn started(&mut self, part: Option<usize>, call: TestCall, control: bool, written_since_last: bool) {
        self.control_invoked |= call == TestCall::Other(PageMethod::Invoke) && (control || part.is_some());
        if !self.calls.contains(&(part, call)) {
            self.calls.push((part, call));
        }
        self.written_between |= written_since_last;
    }

    /// A call of `method` ended; `unanswered` when it answered No or raised.
    pub fn ended(&mut self, method: PageMethod, unanswered: bool) {
        self.move_unanswered |=
            unanswered && matches!(method, PageMethod::Next | PageMethod::Previous | PageMethod::GoToKey);
    }

    pub fn move_unanswered(&self) -> bool {
        self.move_unanswered
    }

    pub fn control_invoked(&self) -> bool {
        self.control_invoked
    }

    pub fn written_between(&self) -> bool {
        self.written_between
    }

    /// Whether the page itself took a call `is` holds for.
    pub fn page_any(&self, mut is: impl FnMut(&TestCall) -> bool) -> bool {
        self.calls.iter().any(|(part, call)| part.is_none() && is(call))
    }

    /// Whether `allowed` holds for every call, given the part it was made on.
    pub fn all(&self, mut allowed: impl FnMut(Option<usize>, TestCall) -> bool) -> bool {
        self.calls.iter().all(|&(part, call)| allowed(part, call))
    }
}

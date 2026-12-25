//! An entry longer than its field that an open TestPage still holds when the test method ends: the page closes as `Close()`
//! closes it. A test that passed stays passed, the error of that close is lost (corpus-pr2633:"LT OVN Test End Tests"/CEnd,
//! LEnd, SDEnd, CDEnd, CDYesEnd; `close_test_pages_at_test_end`). A test that failed shows that error in place of its own, at
//! the place of its own (standalone-r9-test-end-11383: CEndRaise, LEndRaise, SDEndRaise, CDEndRaise, CDYesEndRaise;
//! `held_entry_replaces_error`). A test that failed while two pages hold one, or a page that is no local of the test method, is
//! not measured and is refused.

use super::*;

/// The pages the end of the test asks for an entry (`Session::held_entry_replaces_error`).
#[derive(Default)]
pub(crate) struct HeldAtTestEnd {
    /// Every page that took an entry, a part under its host; most have closed since.
    pub(crate) pages: Vec<std::rc::Weak<RefCell<PageState>>>,
    /// A procedure of the test has returned with an open page in a local that held one.
    pub(crate) left_by_helper: bool,
}

impl Session {
    /// `locals`: the declared locals, without the parameters, of a routine that is no test method and returns now.
    pub(super) fn held_entry_left_by_helper(&mut self, locals: &[Value]) {
        let held = &mut self.pages.held_at_test_end;
        if held.pages.is_empty() {
            return;
        }
        for v in locals {
            if let Value::TestPage(p) = v
                && let page = st_of(p)
                && Self::tree_holds_unsaved(page)
            {
                held.left_by_helper = true;
                held.pages.retain(|w| w.as_ptr() != Rc::as_ptr(page));
            }
        }
    }

    /// What a test method that returned with `outcome` ends with; `locals` are those of its frame.
    pub(super) fn held_entry_replaces_error(
        &mut self,
        locals: &[Value],
        outcome: Result<(), Signal>,
    ) -> Result<(), Signal> {
        let held = std::mem::take(&mut self.pages.held_at_test_end);
        let mut pages: Vec<St> = Vec::new();
        for page in held.pages.iter().filter_map(std::rc::Weak::upgrade) {
            if Self::tree_holds_unsaved(&page) && !pages.iter().any(|p| Rc::ptr_eq(p, &page)) {
                pages.push(page);
            }
        }
        let is_local = |page: &St| {
            locals
                .iter()
                .any(|v| matches!(v, Value::TestPage(p) if Rc::ptr_eq(st_of(p), page)))
        };
        // A page in a variable of the codeunit goes on to the next test; one in a local does not, though its own `CurrPage`
        // keeps it alive.
        self.pages.held_at_test_end.pages = pages.iter().filter(|p| !is_local(p)).map(Rc::downgrade).collect();
        let raised = outcome.as_ref().err().and_then(Signal::raised);
        let Some(own) = raised.filter(|_| held.left_by_helper || !pages.is_empty()) else {
            return outcome;
        };
        // An `asserterror` that met no error keeps its own text (standalone-r9 cells P15 RawL FPrevious_1, FPrevious_3).
        if own.code == "AssertError" {
            return outcome;
        }
        if let (false, [page], Err(Signal::Error(_))) = (held.left_by_helper, pages.as_slice(), &outcome)
            && is_local(page)
            && let Err(Signal::Error(mut closing)) = self.page_close(page)
        {
            closing.call_stack.clone_from(&own.call_stack);
            return Err(Signal::Error(closing));
        }
        unsupported(
            "a test that fails while an open TestPage holds an entry longer than its field, for another page than one local of the test method (not pinned)",
        )
    }

    /// Whether page `st` or an open part of it holds an entry its next save fails with.
    fn tree_holds_unsaved(st: &St) -> bool {
        Self::holds_unsaved(st) || Self::parts_that_are_open(st).iter().any(Self::holds_unsaved)
    }
}

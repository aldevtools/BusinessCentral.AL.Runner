//! Which Page and TestPage calls the TestPage cells of the committed-before-failure assumption make
//! ([`DataAccess::unmeasured_page_calls`](super::DataAccess::unmeasured_page_calls) and
//! [`DataAccess::unmeasured_stretch_page_calls`](super::DataAccess::unmeasured_stretch_page_calls), read by al-testrun
//! `isolation/failed_test.rs` `committed_after_insert`). Entry point: `PageCallKind::of`.
//!
//! Corpus PR 1713 (open), commit f9d58561f (not pushed yet), tests/al-language-isolation-probe/src/SqTestPageAfterCommit.al
//! TA-TM, measured on BC 27.5, 28.5 and 29.0 under runners 130450 and 61301, and SqEarlierCommit.al EG. The pages are a
//! card (SqMixedAccessFixture.al page 79523) and a list (SqTestPageFixture.al page 79585), with no code of their own.
//! Between the Commit() and the failure, on the card: OpenEdit (TA :60), OpenNew (TD), OpenView (TE), Trap and Page.Run
//! of the page by its id (TL; EG :536 with a handler that closes it), GoToKey, TestField SetValue and Close; on the list:
//! OpenEdit, OpenNew, OpenView, GoToKey, TestField SetValue and AssertEquals (TF), and Close. Between the insert and the
//! Commit(): OpenEdit, GoToKey, SetValue and Close of the card (TM). Every other pair (Trap or Page.Run of a list,
//! AssertEquals on a card), every other method (an action, Next, Previous, New, GoToRecord, a part, RunModal, ...) and
//! every other page type (ListPart, Worksheet, Document, a request page, ...) is a call no cell has.

use crate::Session;
use al_builtins::page_op::PageOp;
use al_builtins::value::Value;
use al_ir::PageType;

impl Session {
    /// The page object a Page or TestPage call acts on: the page of its TestPage or TestField receiver, or the page a
    /// `Page.Run` names by its id; `None` for any other call (a Page variable, a page name, id 0, which no page has).
    pub(crate) fn page_call_object(&self, method: PageOp, recv: Option<&Value>, args: &[Value]) -> Option<usize> {
        match (recv, method, args.first()) {
            (Some(Value::TestPage(h)), ..) => Some(crate::pages::st_of(h).borrow().object as usize),
            (Some(Value::TestControl(c)), ..) => Some(crate::pages::control_of(c).page.borrow().object as usize),
            (None, PageOp::PageRunStatic, Some(Value::Integer(id))) => {
                u32::try_from(*id).ok().and_then(|id| self.compiled_page(id))
            }
            _ => None,
        }
    }
}

/// Whether one Page or TestPage call is one the cells make.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) struct PageCallKind {
    /// Between the Commit() and the failure (TA-TL, EG).
    pub after_commit: bool,
    /// Between the insert and the Commit() (TM).
    pub stretch: bool,
}

impl PageCallKind {
    /// The call `method` on a page of type `page_type` (`None`: the page is not known).
    pub(crate) fn of(method: PageOp, page_type: Option<&PageType>) -> PageCallKind {
        // One set per page type, the pairs the cells make: Trap and Page.Run of a list and AssertEquals on a card are not.
        let after_commit = match page_type {
            Some(PageType::Card) => matches!(
                method,
                PageOp::TestPageOpenEdit
                    | PageOp::TestPageOpenNew
                    | PageOp::TestPageOpenView
                    | PageOp::TestPageTrap
                    | PageOp::TestPageGoToKey
                    | PageOp::TestPageClose
                    | PageOp::TestFieldSetValue
                    | PageOp::PageRunStatic
            ),
            Some(PageType::List) => matches!(
                method,
                PageOp::TestPageOpenEdit
                    | PageOp::TestPageOpenNew
                    | PageOp::TestPageOpenView
                    | PageOp::TestPageGoToKey
                    | PageOp::TestPageClose
                    | PageOp::TestFieldSetValue
                    | PageOp::TestFieldAssertEquals
            ),
            _ => false,
        };
        let stretch = matches!(page_type, Some(PageType::Card))
            && matches!(
                method,
                PageOp::TestPageOpenEdit | PageOp::TestPageGoToKey | PageOp::TestFieldSetValue | PageOp::TestPageClose
            );
        PageCallKind { after_commit, stretch }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_cells_method_and_page_type_pairs_are_measured_and_the_rest_is_not() {
        let card = Some(&PageType::Card);
        let list = Some(&PageType::List);
        assert_eq!(
            PageCallKind::of(PageOp::TestPageOpenEdit, card),
            PageCallKind {
                after_commit: true,
                stretch: true
            }
        );
        assert_eq!(
            PageCallKind::of(PageOp::TestPageOpenEdit, list),
            PageCallKind {
                after_commit: true,
                stretch: false
            }
        );
        assert_eq!(
            PageCallKind::of(PageOp::TestPageOpenView, card),
            PageCallKind {
                after_commit: true,
                stretch: false
            }
        );
        let none = PageCallKind {
            after_commit: false,
            stretch: false,
        };
        let part = PageType::Other("listpart".into());
        assert_eq!(PageCallKind::of(PageOp::TestPageOpenView, Some(&part)), none);
        assert_eq!(
            PageCallKind::of(PageOp::TestPageOpenView, Some(&PageType::Worksheet)),
            none
        );
        assert_eq!(PageCallKind::of(PageOp::TestPageOpenView, None), none);
        // X5 and X7 of review round 2: pairs no cell makes.
        assert_eq!(PageCallKind::of(PageOp::TestPageTrap, list), none);
        assert_eq!(PageCallKind::of(PageOp::PageRunStatic, list), none);
        assert_eq!(PageCallKind::of(PageOp::TestFieldAssertEquals, card), none);
        assert!(PageCallKind::of(PageOp::TestFieldAssertEquals, list).after_commit);
        assert!(PageCallKind::of(PageOp::TestPageTrap, card).after_commit);
        for method in [
            PageOp::TestActionInvoke,
            PageOp::TestPageNext,
            PageOp::TestPageGoToRecord,
            PageOp::PageRunModalStatic,
        ] {
            assert_eq!(PageCallKind::of(method, card), none, "{method:?}");
        }
    }
}

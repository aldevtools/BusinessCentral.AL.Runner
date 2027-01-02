//! The close code around Previous on the top row a list holds after its open read stepped back (`held_above.rs`): which code
//! the close of the page tree may run while the read Close then makes of the cursor row is served (al-runner issue 10469).
//! Entry points: `close_code_around_previous_on_top_row` (by `previous_on_top_row_held`, `previous_on_the_first_row` and
//! `rows_held_above_read_at_close`), `refuse_close_action_after_previous_on_top_row` (by `rows_held_above_read_at_close`),
//! `refuse_veto_after_previous_on_top_row` (by `close_with` where OnQueryClosePage vetoes), `held_above_close_scope_end` (by
//! `end_unpinned_page_scope`).
//!
//! Measured (corpus PR 2038, testpage/PnF06FindListMoves.al writer WD, codeunit 73874; assumption
//! list-previous-on-top-held-row-close-code-reads-first): the read of the cursor row comes first, before every close trigger
//! (`R10;Q;C;`, `R10;HQ;HC;`, `R10;XC;`, `R10;PQ;PC;`, and `R10;Q;`, `R10;C;` with one trigger), for exactly one page of the
//! tree with close code:
//! - the list Previous moved on, opened by the test's OpenView, with its own OnQueryClosePage, OnClosePage or both;
//! - the ListPlus host of the part Previous moved on, run by Page.Run(Page, Row) behind TestPage.Trap or by Page.RunModal(Page,
//!   Row) under a ModalPageHandler, with its own OnQueryClosePage, OnClosePage or both, or with a page extension's OnClosePage
//!   alone;
//! - the ListPart Previous moved on, by the same two routes, with its own OnQueryClosePage, OnClosePage or both.
//!
//! The state Previous left decides the read as without close code: none on the first row after a step-up, after no row above
//! and after First; `R1;` on the first row after a read-on; `R11;` after Next from a read-on's step-up. The page closes by
//! `TestPage.Close()` or by an invoked OK (`refuse_close_action_after_previous_on_top_row`).
//!
//! Every OnQueryClosePage in those cells lets the page close. Not measured, refused: a subscriber of the close events, a page
//! extension's OnQueryClosePage, a page extension's close trigger on a list or a part, a host with its own close trigger and a
//! page extension's, close code on another part, another route, another close action (the host run by Page.RunModal has no
//! Cancel), a close this runtime makes for the test (a handler that leaves the page open), a close that OnQueryClosePage vetoes
//! (`refuse_veto_after_previous_on_top_row`: the page stays open after the read, and what a second close reads then is not
//! measured), and the end of the scope of a TestPage left open (`held_above_close_scope_end`; BC closes it then, `R10;Q;C;`).
//! Measured but refused: close code on the host and on its part, whose triggers run first (`R10;PQ;HQ;PC;HC;`); the order of
//! the close of the pages of a tree is not modeled here.

use super::*;
use crate::pages::page_run_close::PageRunCall;
use crate::pages::state::ModalRun;
use al_builtins::assumptions::{Assumption, assume};

/// The close code of the page tree of a list Previous moved on (`close_code_around_previous_on_top_row`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum CloseCode {
    /// No page of the tree runs code when it closes.
    None,
    /// One page of the tree runs code in a measured shape (the module header).
    Measured,
}

impl Session {
    /// The close code of the tree of `st`, the list Previous moved on (or is to move on): `None`, `Measured` (and the assumption
    /// marked), or refused when a page of the tree runs close code in a shape no cell measures (the module header).
    pub(super) fn close_code_around_previous_on_top_row(&mut self, st: &St) -> Result<CloseCode, Signal> {
        // The walk over the rows above a part's window is measured under OpenEdit too (corpus PR 3228 `HostTriggers_OpenEdit_*`,
        // `PartTrigger_OpenEdit_*`).
        let walked = st.borrow().window_held_above.is_some_and(|h| h.walk.is_some());
        match self.close_code_shape(st, walked) {
            Some(CloseCode::None) => return Ok(CloseCode::None),
            Some(CloseCode::Measured) => {}
            None => {
                return unsupported(
                    "Previous() on the top row a list holds after its open read stepped back, on a page whose close runs code in a shape not measured (where the Close read falls among it is not pinned)",
                );
            }
        }
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let root = host.unwrap_or_else(|| st.clone());
        assume(Assumption::ListPreviousOnTopHeldRowCloseCodeReadsFirst);
        // The close at the end of the scope of the TestPage is not modeled (`held_above_close_scope_end`).
        if !self.pages.scope_unpinned.iter().any(|p| Rc::ptr_eq(p, &root)) {
            self.pages.scope_unpinned.push(root);
        }
        Ok(CloseCode::Measured)
    }

    /// The close code of the tree of `st`: `None` when a page of it runs close code in a shape no cell measures. `open_edit_too`:
    /// a ListPlus host opened by the test's OpenEdit is a measured route.
    pub(super) fn close_code_shape(&mut self, st: &St, open_edit_too: bool) -> Option<CloseCode> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let root = host.clone().unwrap_or_else(|| st.clone());
        let with_code: Vec<St> = Self::page_and_parts(&root)
            .into_iter()
            .filter(|p| self.runs_close_code(p))
            .collect();
        let measured = match (with_code.as_slice(), &host) {
            ([], _) => return Some(CloseCode::None),
            ([p], None) => Rc::ptr_eq(p, st) && st.borrow().test_open_view() && self.own_close_triggers_only(p),
            ([p], Some(host)) => {
                (self.measured_host_route(host) || (open_edit_too && host.borrow().test_open_edit()))
                    && self.engine.object_facts[st.borrow().object as usize].page_type_lower() == "listpart"
                    && if Rc::ptr_eq(p, host) {
                        self.own_close_triggers_only(p) || self.extension_close_page_only(p)
                    } else {
                        Rc::ptr_eq(p, st) && self.own_close_triggers_only(p)
                    }
            }
            _ => false,
        };
        measured.then_some(CloseCode::Measured)
    }

    /// Refuses closing page `page`, which Previous on its top row held left in a tree whose close runs code, other than by the
    /// test with OK (`by_test`: `TestPage.Close()` or an invoked action). Measured: `TestPage.Close()` on the list and on the host
    /// behind TestPage.Trap, and `OK().Invoke()` on the list and in the ModalPageHandler of the host, each closing with OK
    /// (corpus PR 2038 WD_DayCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_OkInvoke `R10;Q;C;`). The host run by
    /// Page.RunModal has no Cancel (WD_DayCloseHost_RunModal_PartTwentyPrevious_ThenPreviousFromTheTopRowHeld_CancelNotFound).
    /// Not measured: another action, and a close this runtime makes for the test (a handler that leaves the page open).
    pub(super) fn refuse_close_action_after_previous_on_top_row(
        &mut self,
        page: &St,
        action: &str,
        by_test: bool,
    ) -> Result<(), Signal> {
        if !(by_test && action == "OK") && self.close_code_around_previous_on_top_row(page)? == CloseCode::Measured {
            return unsupported(format!(
                "{action} on a page whose close runs code, after Previous on the top row a list held, not by TestPage.Close() or an invoked OK (where the Close read falls among it is not pinned)"
            ));
        }
        Ok(())
    }

    /// Why the end of scope of the open TestPage `page` is refused: Previous on the top row held on it or on its part, in a
    /// tree whose close runs code (`close_code_around_previous_on_top_row` keeps it in `scope_unpinned`). BC closes the page
    /// then, reading the cursor row before the close triggers (corpus PR 2038
    /// WD_DayCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_LeftOpen `R10;Q;C;`, a list a procedure leaves open); this
    /// runtime does not close a TestPage at the end of a procedure.
    pub(crate) fn held_above_close_scope_end(page: &St) -> Option<&'static str> {
        Self::page_and_parts(page)
            .iter()
            .any(|p| p.borrow().window_held_above.is_some_and(|h| h.previous_on_top_row.is_some()))
            .then_some(
                "a list left open after Previous on the top row it held, on a page whose close runs code (its close at the end of the scope is not modeled)",
            )
    }

    /// Refuses a close of `st` that OnQueryClosePage vetoed after Close read the cursor row of a page Previous on its top row held
    /// left (`rows_held_above_read_at_close`): the page stays open, and what a later close reads is not measured.
    pub(in crate::pages) fn refuse_veto_after_previous_on_top_row(&self, st: &St) -> Result<(), Signal> {
        let held = Self::page_and_parts(st).iter().any(|p| {
            p.borrow()
                .window_held_above
                .is_some_and(|h| h.previous_on_top_row.is_some())
        });
        if held {
            return unsupported(
                "a close that OnQueryClosePage refused after Previous on the top row a list held (what a later close reads is not pinned)",
            );
        }
        Ok(())
    }

    /// The page declares OnQueryClosePage or OnClosePage of its own, and no page extension and no event subscriber adds close code.
    fn own_close_triggers_only(&self, p: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, p);
        !page.ext_triggers.iter().any(|(n, _, _)| Self::is_close_trigger(n)) && !self.close_events_subscribed(p)
    }

    /// A page extension declares OnClosePage, and nothing else adds close code: no own close trigger, no OnQueryClosePage of an
    /// extension, no event subscriber.
    fn extension_close_page_only(&self, p: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, p);
        !page.triggers.iter().any(|(n, _)| Self::is_close_trigger(n))
            && page.ext_triggers.iter().all(|(n, _, _)| n != "onqueryclosepage")
            && page.ext_triggers.iter().any(|(n, _, _)| n == "onclosepage")
            && !self.close_events_subscribed(p)
    }

    fn is_close_trigger(name: &str) -> bool {
        matches!(name, "onqueryclosepage" | "onclosepage")
    }

    /// A ListPlus host run by `Page.Run(Page, Row)` behind TestPage.Trap or by `Page.RunModal(Page, Row)` under a ModalPageHandler.
    fn measured_host_route(&self, host: &St) -> bool {
        let h = host.borrow();
        let list_plus = self.engine.object_facts[h.object as usize].page_type == Some(ir::PageType::ListPlus);
        let trapped = h.caught_by_trap && h.trapped_run == Some(PageRunCall::StaticWithRecord) && !h.modal;
        let modal = h.modal && h.modal_run == ModalRun::Static && !h.lookup && !h.typed_handler && !h.caught_by_trap;
        list_plus && h.host.is_none() && (trapped || modal)
    }
}

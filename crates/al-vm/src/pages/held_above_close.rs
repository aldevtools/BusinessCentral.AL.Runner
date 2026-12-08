//! The close code around Previous on the top row a list holds after its open read stepped back (`held_above.rs`): which code
//! the close of the page tree may run while the read Close then makes of the cursor row is served (al-runner issue 10469).
//! Entry points: `close_code_around_previous_on_top_row` (by `previous_on_top_row_held`, `previous_on_the_first_row` and
//! `rows_held_above_read_at_close`), `refuse_veto_after_previous_on_top_row` (by `close_with` where OnQueryClosePage vetoes).
//!
//! Measured (corpus PR 2041, testpage/PnF06FindListMoves.al writer WD, codeunit 73874; assumption
//! list-previous-on-top-held-row-close-code-reads-first): the read of the cursor row comes first, before every close trigger
//! (`R10;Q;C;`, `R10;HQ;HC;`, `R10;XC;`, `R10;PQ;PC;`), for exactly one page of the tree with close code:
//! - the list Previous moved on, opened by the test's OpenView, with its own OnQueryClosePage and OnClosePage;
//! - the ListPlus host of the part Previous moved on, run by Page.Run(Page, Row) behind TestPage.Trap or by Page.RunModal(Page,
//!   Row) under a ModalPageHandler, with its own OnQueryClosePage and OnClosePage, or with a page extension's OnClosePage alone
//!   (which sets the variable behind a host control and calls a codeunit);
//! - the ListPart Previous moved on, by the same two routes, with its own OnQueryClosePage and OnClosePage.
//!
//! Every OnQueryClosePage in those cells lets the page close. Not measured, refused: a subscriber of the close events, a page
//! extension's OnQueryClosePage, a page extension's close trigger on a list or a part, a host with its own close trigger and a
//! page extension's, close code on two pages of the tree or on another part, another route, and a close that OnQueryClosePage
//! vetoes (`refuse_veto_after_previous_on_top_row`): the page stays open after the read, and what a second close reads then is
//! not measured.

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
    pub(super) fn close_code_around_previous_on_top_row(&self, st: &St) -> Result<CloseCode, Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let root = host.clone().unwrap_or_else(|| st.clone());
        let with_code: Vec<St> = Self::page_and_parts(&root)
            .into_iter()
            .filter(|p| self.runs_close_code(p))
            .collect();
        let measured = match (with_code.as_slice(), &host) {
            ([], _) => return Ok(CloseCode::None),
            ([p], None) => Rc::ptr_eq(p, st) && st.borrow().test_open_view() && self.own_close_triggers_only(p),
            ([p], Some(host)) => {
                self.measured_host_route(host)
                    && self.engine.object_facts[st.borrow().object as usize].page_type_lower() == "listpart"
                    && if Rc::ptr_eq(p, host) {
                        self.own_close_triggers_only(p) || self.extension_close_page_only(p)
                    } else {
                        Rc::ptr_eq(p, st) && self.own_close_triggers_only(p)
                    }
            }
            _ => false,
        };
        if !measured {
            return unsupported(
                "Previous() on the top row a list holds after its open read stepped back, on a page whose close runs code in a shape not measured (where the Close read falls among it is not pinned)",
            );
        }
        assume(Assumption::ListPreviousOnTopHeldRowCloseCodeReadsFirst);
        Ok(CloseCode::Measured)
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

    fn close_events_subscribed(&self, p: &St) -> bool {
        let object = p.borrow().object as usize;
        ["onqueryclosepageevent", "onclosepageevent"]
            .iter()
            .any(|e| self.engine().events.is_subscribed(object, e))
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

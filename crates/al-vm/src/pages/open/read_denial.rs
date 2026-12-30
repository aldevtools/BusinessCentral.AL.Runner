//! A read denial in OnAfterGetRecord while a page opens (assumption `page-open-read-denial-closes`). BC gives the two
//! places that catch it two errors (corpus-pr3037:"PERM PageOpen Read Denial", every supported BC version).
//! An `asserterror` in the AL frame that opened the page reads the denial, `DB:ClientReadDenied`
//! (SameFrameVarRunReadsTheDenial, AsserterrorInTheOpeningProcedureReadsTheDenial). One in a frame above it reads
//! `Page <name> has to close.` with `FormAbort:Permission` (ProcedureRunOfOuterPageVarClosesThePage,
//! CodeunitOnRunRunClosesThePage). The open marks the denial ([`Session::page_open_read_denial`]), the `asserterror`
//! decides ([`Session::close_page_of_read_denial`]). Every other catcher, route and page keeps the denial.

use super::*;
use al_builtins::native::{AlError, PageOpenDenial};

impl Session {
    /// The first row's load of an opening page. A measured denial leaves as an error here, marked with the frame that opened
    /// the page, and past `open_row_error`, which knows no text for it. Anything else is returned for that.
    pub(super) fn page_open_read_denial(
        &mut self,
        st: &St,
        (mode, test_open): (PageMode, bool),
        record_handed: bool,
        handler_bound: bool,
        origin: Option<&str>,
        loaded: Result<(), Signal>,
    ) -> Result<Result<(), Signal>, Signal> {
        // Set until the open's first OnAfterGetRecord returns: a denial on a later row is not measured.
        let first_row = std::mem::take(&mut st.borrow_mut().before_first_open_row);
        match loaded {
            Err(Signal::Error(mut e))
                if e.code == "DB:ClientReadDenied"
                    && origin == Some("onaftergetrecord")
                    && first_row
                    && !record_handed
                    && !handler_bound
                    && self.measured_denied_open(st, mode, test_open) =>
            {
                e.page_open_denial = Some(PageOpenDenial {
                    depth: self.call_stack.len(),
                    page: st.borrow().object as usize,
                });
                Err(Signal::Error(e))
            }
            other => Ok(other),
        }
    }

    /// A List or Card over a stored table, with a trigger of its own and nothing that extends or observes it, opened by a
    /// test's OpenView or OpenEdit or by a page run a Trap() takes.
    fn measured_denied_open(&mut self, st: &St, mode: PageMode, test_open: bool) -> bool {
        let route = {
            let s = st.borrow();
            matches!(mode, PageMode::View | PageMode::Edit)
                && !s.modal
                && s.host.is_none()
                && !s.test_opened_new
                && (test_open || s.caught_by_trap)
        };
        let object = st.borrow().object as usize;
        let list_or_card = matches!(
            self.engine.object_facts[object].page_type,
            Some(al_ir::PageType::List | al_ir::PageType::Card)
        );
        // The text of a page with a CaptionML and no Caption is not pinned (`page_close_for_permission`).
        let props = &self.engine.program.objects[object].properties;
        let has = |name: &str| props.iter().any(|(k, _)| k.eq_ignore_ascii_case(name));
        let shown = has("Caption") || !has("CaptionML");
        route
            && list_or_card
            && shown
            && self.has_source(st)
            && !self.page_rec(st).borrow().temporary
            && !self.is_request_page(st)
            && self.declares(st, "onaftergetrecord")
            && self.unextended_unsubscribed(st)
    }

    /// An `asserterror` caught `e`: a page open's read denial from a deeper frame is the page's close error.
    pub(crate) fn close_page_of_read_denial(&mut self, e: &mut AlError) {
        let Some(denial) = e.page_open_denial.take() else {
            return;
        };
        if denial.depth <= self.call_stack.len() {
            return;
        }
        if let Signal::Error(close) = self.page_close_for_permission(denial.page) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenReadDenialCloses);
            e.message = close.message;
            e.code = close.code;
        }
    }
}

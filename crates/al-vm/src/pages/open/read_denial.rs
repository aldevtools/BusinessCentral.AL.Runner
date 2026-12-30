//! A read denial in OnAfterGetRecord while a page opens (assumption `page-open-read-denial-closes`). BC gives the two
//! places that catch it two errors (corpus-pr3037:"PERM PageOpen Read Denial", every supported BC version).
//! An `asserterror` in the AL frame that opened the page reads the denial, `DB:ClientReadDenied`
//! (SameFrameVarRunReadsTheDenial, AsserterrorInTheOpeningProcedureReadsTheDenial). One in a frame above it reads
//! `Page <name> has to close.` with `FormAbort:Permission` (ProcedureRunOfOuterPageVarClosesThePage,
//! CodeunitOnRunRunClosesThePage). The open marks the denial ([`Session::page_open_read_denial`]), the `asserterror`
//! decides ([`Session::close_page_of_read_denial`]). Every other catcher, route and page keeps the denial.

use super::super::page_run_close::PageRunCall;
use super::*;
use al_builtins::native::AlError;
use std::num::NonZeroU16;

/// What [`AlError::page_open_denial`] names: the AL call depth of the frame that opened the page, and the page object.
pub(crate) struct PageOpenDenial {
    depth: usize,
    page: usize,
    /// The denial's text and code where the error carries the refusal of an OpenEdit instead: only the `asserterror` of the
    /// opening frame reads them.
    withheld: Option<(String, String)>,
}

impl Session {
    /// The first row's load of an opening page. A measured denial leaves as an error here, marked with the frame that opened
    /// the page, and past `open_row_error`. Anything else is returned for that. `fed`: the open got a record or a handler, or
    /// another page open started during this load, which may have raised the denial. A mark is withdrawn (depth 0) rather
    /// than left out, so that no outer open claims the error.
    pub(super) fn page_open_read_denial(
        &mut self,
        st: &St,
        (mode, test_open): (PageMode, bool),
        fed: bool,
        origin: Option<&str>,
        loaded: Result<(), Signal>,
    ) -> Result<Result<(), Signal>, Signal> {
        // Set until the open's first OnAfterGetRecord returns: a denial on a later row is not measured.
        let first_row = std::mem::take(&mut st.borrow_mut().before_first_open_row);
        let mut e = match loaded {
            Err(Signal::Error(e)) if e.code == "DB:ClientReadDenied" => e,
            other => return Ok(other),
        };
        // Measured openers are codeunit code only: no page, table or control trigger between the open and the catch.
        let objects = &self.engine.program.objects;
        let codeunits_only = self.frames.iter().all(|&o| objects[o].kind == al_ir::ObjKind::Codeunit);
        let own = codeunits_only
            && e.page_open_denial.is_none()
            && origin == Some("onaftergetrecord")
            && first_row
            && !fed
            && self.measured_denied_open(st, mode, test_open);
        let mut denial = PageOpenDenial {
            depth: 0,
            page: st.borrow().object as usize,
            withheld: None,
        };
        if !own {
            e.page_open_denial = self.note_read_denial(denial);
            return Ok(Err(Signal::Error(e)));
        }
        denial.depth = self.call_stack.len();
        // `open_row_error` refuses an OpenEdit, and every other catcher still gets that.
        if test_open && mode == PageMode::Edit {
            let refusal = al_builtins::native::unpinned_error();
            let code = std::mem::replace(&mut e.code, refusal.code);
            let message = std::mem::replace(&mut e.message, refusal.message);
            denial.withheld = Some((message, code));
        }
        e.page_open_denial = self.note_read_denial(denial);
        Err(Signal::Error(e))
    }

    fn note_read_denial(&mut self, denial: PageOpenDenial) -> Option<NonZeroU16> {
        self.pages.read_denials.push(denial);
        u16::try_from(self.pages.read_denials.len())
            .ok()
            .and_then(NonZeroU16::new)
    }

    /// A List over a stored table, or such a Card, with a trigger of its own and nothing that extends or observes it,
    /// opened by a test's OpenView or OpenEdit or by a plain page run a Trap() takes. A Card is measured only for a page
    /// variable's Run.
    fn measured_denied_open(&mut self, st: &St, mode: PageMode, test_open: bool) -> bool {
        let (route, variable_run) = {
            let s = st.borrow();
            let variable_run = s.trapped_run == Some(PageRunCall::VariableRunOnly);
            let run = s.caught_by_trap && (variable_run || s.trapped_run == Some(PageRunCall::StaticWithoutRecord));
            let route = matches!(mode, PageMode::View | PageMode::Edit)
                && !s.modal
                && s.host.is_none()
                && !s.test_opened_new
                && (test_open || run);
            (route, !test_open && variable_run)
        };
        let object = st.borrow().object as usize;
        let measured_type = match self.engine.object_facts[object].page_type {
            Some(al_ir::PageType::List) => true,
            Some(al_ir::PageType::Card) => variable_run,
            _ => false,
        };
        // The text of a page with a CaptionML and no Caption is not pinned (`page_close_for_permission`).
        let props = &self.engine.program.objects[object].properties;
        let has = |name: &str| props.iter().any(|(k, _)| k.eq_ignore_ascii_case(name));
        let shown = has("Caption") || !has("CaptionML");
        route
            && measured_type
            && shown
            && self.has_source(st)
            && !self.page_rec(st).borrow().temporary
            && !self.is_request_page(st)
            && self.declares(st, "onaftergetrecord")
            && self.unextended_unsubscribed(st)
            && self.declares_only_probed(object, self.page_rec(st).borrow().table as usize)
    }

    /// The page states nothing the probe pages do not: no other property or trigger, and no control but a repeater and
    /// fields of a stored field of Rec that set only ApplicationArea and run no trigger.
    fn declares_only_probed(&self, object: usize, table: usize) -> bool {
        let object = &self.engine.program.objects[object];
        let Some(page) = &object.page else {
            return false;
        };
        let stored = |f: usize| {
            let table = self.engine.tables.get(table).and_then(Option::as_ref);
            table.and_then(|t| t.fields.get(f)).is_some_and(|d| d.stored)
        };
        let among = |name: &str, list: &[&str]| list.iter().any(|l| name.eq_ignore_ascii_case(l));
        object
            .properties
            .iter()
            .all(|(n, _)| among(n, &["pagetype", "sourcetable", "caption", "usagecategory"]))
            && page
                .triggers
                .iter()
                .all(|(n, _)| among(n, &["onaftergetrecord", "onqueryclosepage", "onclosepage"]))
            && page.dropped_parts == 0
            && page.controls.iter().all(|c| {
                let shown = match c.kind {
                    al_ir::ControlKind::Repeater => true,
                    al_ir::ControlKind::Field => matches!(c.binding, al_ir::Binding::Field(f) if stored(f)),
                    _ => false,
                };
                shown && c.triggers.is_empty() && c.props.iter().all(|(n, _)| among(n, &["applicationarea"]))
            })
    }

    /// An `asserterror` caught `e`: a page open's read denial from a deeper frame is the page's close error.
    // Out of line: the caller is the statement executor, whose frame every AL call pays for.
    #[inline(never)]
    pub(crate) fn close_page_of_read_denial(&mut self, e: &mut AlError) {
        let Some(handle) = e.page_open_denial.take() else {
            return;
        };
        let Some(denial) = self.pages.read_denials.get(usize::from(handle.get()) - 1) else {
            return;
        };
        let (depth, page) = (denial.depth, denial.page);
        if depth == 0 {
            return;
        }
        if depth <= self.call_stack.len() {
            if let Some(withheld) = denial.withheld.clone() {
                // Main refuses an OpenEdit here: the answer rests on the probe.
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenReadDenialCloses);
                (e.message, e.code) = withheld;
            }
            return;
        }
        if let Signal::Error(close) = self.page_close_for_permission(page) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenReadDenialCloses);
            e.message = close.message;
            e.code = close.code;
        }
    }
}

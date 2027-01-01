//! A read denial in OnAfterGetRecord while a page opens (assumption `page-open-read-denial-closes`). BC gives the two
//! places that catch it two errors (corpus-pr3037:"PERM PageOpen Read Denial", every supported BC version).
//! An `asserterror` in the AL frame that opened the page reads the denial, `DB:ClientReadDenied`
//! (SameFrameVarRunReadsTheDenial, AsserterrorInTheOpeningProcedureReadsTheDenial). One in a frame above it reads
//! `Page <name> has to close.` with `FormAbort:Permission` (ProcedureRunOfOuterPageVarClosesThePage,
//! CodeunitOnRunRunClosesThePage). A RunModal, its handler declared, gives the denial's text with `ClientPageAbort:FormAbort`:
//! a List variable's in both places (ProcedureRunModalIsAPageAbort, SameFrameRunModalIsAPageAbort), `Page.RunModal` of a List
//! without a record in both (corpus PR 3124, cells ProcedureStaticRunModal and SameFrameStaticRunModal), and a Card variable's above the opening frame
//! (CardProcedureRunModal). The open marks the denial ([`Session::page_open_read_denial`]), the `asserterror`
//! decides ([`Session::close_page_of_read_denial`]). Every other catcher, route and page keeps the denial.

use super::super::page_run_close::PageRunCall;
use super::*;
use al_builtins::native::AlError;
use al_builtins::page_op::PageMethod;

/// A measured read denial on its way out of a page open: the AL call depth of the frame that opened the page, the page
/// object, and the error's text and code as it leaves. Kept on the session, not on `AlError`, whose size every frame of a
/// deep AL call chain pays for. Every catch drops it, so it names only the error in flight.
pub(crate) struct PageOpenDenial {
    depth: usize,
    page: usize,
    error: (String, String),
    /// A RunModal opened it: an `asserterror` reads the denial's text as a page abort, in the opening frame only where
    /// that frame is measured.
    modal: Option<ModalOpen>,
    /// The denial's text and code where the error carries the refusal of an OpenEdit instead: only the `asserterror` of the
    /// opening frame reads them.
    withheld: Option<(String, String)>,
}

/// The frames whose `asserterror` a measured RunModal open answers with a page abort.
#[derive(Clone, Copy)]
enum ModalOpen {
    AnyFrame,
    /// A Card: not measured in the opening frame, which keeps the denial.
    AboveTheOpeningFrame,
}

impl Session {
    /// The first row's load of an opening page. A measured denial leaves as an error here, noted with the frame that opened
    /// the page, and past `open_row_error`. Anything else is returned for that. `fed`: the open got a record, or another page
    /// open started during this load, which may have raised the denial. `handled`: a handler is bound, which the probe has for
    /// RunModal only.
    pub(super) fn page_open_read_denial(
        &mut self,
        st: &St,
        (mode, test_open): (PageMode, bool),
        (fed, handled): (bool, bool),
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
        // A denial an inner open noted is not this page's own.
        self.pages.read_denial = None;
        let (modal, by_variable, by_static) = {
            let s = st.borrow();
            (
                s.modal,
                s.code_calls == [PageMethod::RunModal] && !s.unmeasured_before_run,
                s.static_modal_without_record() && s.static_run_by_id,
            )
        };
        let own = codeunits_only && origin == Some("onaftergetrecord") && first_row && !fed && handled == modal;
        let modal = match modal {
            _ if !own => return Ok(Err(Signal::Error(e))),
            true => match self.measured_denied_modal(st, mode, test_open, (by_variable, by_static)) {
                Some(frames) => Some(frames),
                None => return Ok(Err(Signal::Error(e))),
            },
            false if self.measured_denied_open(st, mode, test_open) => None,
            false => return Ok(Err(Signal::Error(e))),
        };
        let mut withheld = None;
        // `open_row_error` refuses an OpenEdit, and every other catcher still gets that.
        if modal.is_none() && test_open && mode == PageMode::Edit {
            let refusal = al_builtins::native::unpinned_error();
            let code = std::mem::replace(&mut e.code, refusal.code);
            let message = std::mem::replace(&mut e.message, refusal.message);
            withheld = Some((message, code));
        }
        self.pages.read_denial = Some(PageOpenDenial {
            depth: self.call_stack.len(),
            page: st.borrow().object as usize,
            error: (e.message.clone(), e.code.clone()),
            modal,
            withheld,
        });
        Err(Signal::Error(e))
    }

    /// A List over a stored table, or such a Card, with a trigger of its own and nothing that extends or observes it,
    /// opened by a test's OpenView or OpenEdit or by a plain page run a Trap() takes. A Card is measured only for a page
    /// variable's Run.
    fn measured_denied_open(&mut self, st: &St, mode: PageMode, test_open: bool) -> bool {
        let (route, variable_run) = {
            let s = st.borrow();
            // Procedures of the page may have run on the variable before (`code_calls` does not count them): they change
            // not the answer above the opening frame (corpus PR 3124, cells {List,Card}ProcedureAfter*). Every measured body leaves Rec's
            // fields blank: a procedure that sets them is not measured. The opening frame keeps the denial, as before.
            let variable_run = s.trapped_run == Some(PageRunCall::VariableRunOnly) && !s.unmeasured_before_run;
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
        route && measured_type && self.probed_page(st)
    }

    /// A page with no close trigger, opened by RunModal: a List by its variable or by `Page.RunModal` named by number without a record, a
    /// Card by its variable. Only the List variable's is measured with its result used. The declared handler never runs.
    fn measured_denied_modal(
        &mut self,
        st: &St,
        mode: PageMode,
        test_open: bool,
        (by_variable, by_static): (bool, bool),
    ) -> Option<ModalOpen> {
        let used = self.pages.result_used;
        let route = {
            let s = st.borrow();
            matches!(mode, PageMode::View | PageMode::Edit) && !test_open && s.host.is_none()
        };
        let object = st.borrow().object as usize;
        let frames = match self.engine.object_facts[object].page_type {
            Some(al_ir::PageType::List) if by_variable || (by_static && !used) => ModalOpen::AnyFrame,
            Some(al_ir::PageType::Card) if by_variable && !used => ModalOpen::AboveTheOpeningFrame,
            _ => return None,
        };
        (route && !self.declares(st, "onqueryclosepage") && !self.declares(st, "onclosepage") && self.probed_page(st))
            .then_some(frames)
    }

    /// The page over a stored table, its trigger and its declarations are those of the probe pages.
    fn probed_page(&mut self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.has_source(st)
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
        let Some(denial) = self.pages.read_denial.take() else {
            return;
        };
        if denial.error.0 != e.message || denial.error.1 != e.code {
            return;
        }
        if let Some(frames) = denial.modal {
            if matches!(frames, ModalOpen::AnyFrame) || denial.depth > self.call_stack.len() {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenReadDenialCloses);
                e.code = "ClientPageAbort:FormAbort".into();
            }
            return;
        }
        if denial.depth <= self.call_stack.len() {
            if let Some(withheld) = denial.withheld {
                // Main refuses an OpenEdit here: the answer rests on the probe.
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenReadDenialCloses);
                (e.message, e.code) = withheld;
            }
            return;
        }
        if let Signal::Error(close) = self.page_close_for_permission(denial.page) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageOpenReadDenialCloses);
            e.message = close.message;
            e.code = close.code;
        }
    }
}

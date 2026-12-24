//! The close the platform asks of a page its handler left open (`answer_page`), a `TestPage.Close()` in a modal handler,
//! and what a Page variable is after either. Owns `PageState::variable_form`. Entry points: `close_page_left_open` and
//! `closed_in_modal_handler` (by `answer_page`), `raise_registered_form` and `end_variable_run` (by `run_page_var`),
//! `ask_held` (by `Clear` and `Close()`), `take_released_form` (by the next use).
//!
//! Measured in corpus PR 2634 (pages/refused-close-matrix; the cell names below) and 2412
//! (pages/dialog-close-refused/DialogCloseRefused.al). One rule (`EndedRun::leaves`) and one predicate (`EndedRun::measured`)
//! serve every site; what the pinned corpus does not hold runs under the assumption `dialog-close-refused`, and a run outside
//! the predicate keeps main's answer.

use super::state::{ModalRun, veto_error};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_ir::PageType::{self, Card, ConfirmationDialog, List, StandardDialog};

/// The argument of a close trigger asked with `action`.
pub(in crate::pages) fn action_value(action: &str) -> Value {
    let members: std::sync::Arc<[String]> = al_builtins::value::ACTION_MEMBERS
        .iter()
        .map(|m| m.to_string())
        .collect();
    let ordinal = al_builtins::value::ACTION_MEMBERS
        .iter()
        .position(|m| *m == action)
        .unwrap_or(0) as i32;
    Value::Option(ordinal, members)
}

/// What the last run left of a Page variable's form (`PageState::variable_form`; closed.rs: `variable_form: untouched(variable_form)`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum VariableForm {
    /// The form the variable's calls made, or none yet.
    #[default]
    Own,
    /// A RunModal whose close OnQueryClosePage refused: the form stays registered, its variables keep their values.
    Registered,
    /// The form is gone, the variable is as a declared one; the next use of any kind makes a new form.
    Released,
}

/// What a release dropped that a statement can still tell from main, which keeps the form (`PageState::dropped`).
#[derive(Debug, Clone)]
pub enum Dropped {
    /// Only the record SetRecord gave.
    Record(Rc<RefCell<al_builtins::value::RecordState>>),
    /// Only these variables of the page, after a `Run()` over a temporary source, whose Rec is blank in both
    /// (corpus:"PNL Page Var Open Row"/TempPick_Empty_VariableRun_HandlerTypesRow).
    Globals(Vec<usize>),
    /// Anything else.
    Any,
}

/// The runs of a Page variable so far (`PageState::variable_runs`; it outlives the form, `release_page_variable`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct VariableRuns {
    /// RunModal, not Run.
    last_modal: Option<bool>,
    /// Main refuses the run now: a later one (of the other kind than the last, or non-modal again on a page with variables of
    /// its own), or one whose refused close only the rule of this file serves.
    main_refuses: bool,
    /// `TestPage.Close()` in a modal handler ended a run that only the rule of this file serves: so is every run after it.
    closed_in_handler: bool,
    /// A run showed a page setting the runner does not show as Business Central does (`shows_setting`).
    setting: bool,
}

impl VariableRuns {
    /// A RunModal that ended in an error leaves a variable without an earlier run, except after `closed_in_handler`.
    pub(super) fn after_error(self) -> Self {
        if self.closed_in_handler { self } else { Self::default() }
    }
}

/// A run of a page that ended: every fact the rule (`leaves`), its evidence (`measured`) and the pins read.
struct EndedRun {
    page: Option<PageType>,
    /// RunModal, not Run.
    modal: bool,
    /// By a Page variable, not by the page id.
    variable: bool,
    /// The handler called `TestPage.Close()`; otherwise the platform closed the page the handler left open.
    by_handler: bool,
    refused: bool,
    /// An extension's OnQueryClosePage or a subscriber to its event takes part.
    others: bool,
    /// No parts, and no manual binding held (whether the binding ends with the form is not measured).
    plain: bool,
}

const RUN: bool = false;
const MODAL: bool = true;

impl EndedRun {
    /// R3_one_*, R3_next_*: every run form, answer, participant (the page, an extension, a subscriber) and lookup mode of these
    /// four page types is measured, so none of those is read here.
    fn measured(&self) -> bool {
        self.plain && matches!(self.page, Some(StandardDialog | Card | List | ConfirmationDialog))
    }

    /// The rule: a Run ends its form, however it closed; so does a RunModal whose handler closed the page, refused or not.
    /// A RunModal whose close the platform was refused leaves the form registered; one that closed is the variable's own.
    fn leaves(&self) -> VariableForm {
        match (self.modal, self.by_handler, self.refused) {
            (RUN, ..) | (MODAL, true, _) => VariableForm::Released,
            (MODAL, false, true) => VariableForm::Registered,
            (MODAL, false, false) => VariableForm::Own,
        }
    }
}

impl Session {
    fn ended_run(&self, st: &St, by_handler: bool) -> EndedRun {
        let s = st.borrow();
        let modal = s.modal;
        EndedRun {
            page: self.page_type(st).cloned(),
            modal,
            variable: if modal {
                s.modal_run == ModalRun::Variable
            } else {
                s.code_calls
                    .iter()
                    .any(|m| matches!(m, al_builtins::page_op::PageMethod::Run))
            },
            by_handler,
            refused: s.close.refused(),
            others: self.modal_veto_unpinned(st),
            plain: self.without_parts(st) && !self.holds_a_binding(st),
        }
    }

    fn page_type(&self, st: &St) -> Option<&PageType> {
        self.engine.object_facts[st.borrow().object as usize].page_type.as_ref()
    }

    fn without_parts(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .all(|c| c.kind != ir::ControlKind::Part)
    }

    /// The form of `st` is gone: the variable starts again as a declared one, without the record, the view and the lookup mode
    /// it was given (R3_row_*_vr_*, R3_next_*_vk_*), and without its Caption and Editable (R3_prop_*).
    fn release_page_variable(&mut self, st: &St) {
        let changed = self.changed_globals(st);
        let only_rows = self.only_unfiltered_rows(st, &changed);
        let dropped = {
            let s = st.borrow();
            let temporary = self.temporary_source(st);
            let other = s.lookup || s.caption.is_some() || s.editable_preset.is_some() || !temporary && s.set_view;
            let record = s.set_record.clone().filter(|_| !temporary);
            match (other, record, changed.is_empty()) {
                (false, None, true) => None,
                (false, Some(record), _) if only_rows => Some(Dropped::Record(record)),
                (false, None, false) if temporary && s.variable_runs.last_modal == Some(false) => {
                    Some(Dropped::Globals(changed))
                }
                _ => Some(Dropped::Any),
            }
        };
        let mut fresh = PageState::closed(st.borrow().object);
        fresh.variable_form = VariableForm::Released;
        fresh.dropped = dropped;
        fresh.variable_runs = st.borrow().variable_runs;
        *st.borrow_mut() = fresh;
    }

    /// Every slot of `changed` is the page's Rec or xRec, without filters: the row a run stands on, which the next run sets.
    fn only_unfiltered_rows(&self, st: &St, changed: &[usize]) -> bool {
        let Some(inst) = st.borrow().instance.clone() else {
            return true;
        };
        let object = &self.engine.program.objects[st.borrow().object as usize];
        let inst = inst.borrow();
        changed.iter().all(|&slot| {
            [object.rec_slot, object.xrec_slot].contains(&Some(slot))
                && matches!(&inst.globals[slot], Value::Record(r) if r.borrow().filters.is_empty())
        })
    }

    /// The Rec of a page over a temporary source is pinned blank and without rows after a Run (PageVarOpenRow.al:738).
    fn temporary_source(&self, st: &St) -> bool {
        self.page_property_true(st, "SourceTableTemporary")
    }

    /// The variables of the page, and its Rec, that differ from a new instance's: what a release can be seen by.
    fn changed_globals(&mut self, st: &St) -> Vec<usize> {
        let Some(inst) = st.borrow().instance.clone() else {
            return Vec::new();
        };
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let curr_page = page_of(&engine, st).curr_page_slot;
        let new = self.slot_defaults(&engine.program.objects[object].globals);
        let globals = inst.borrow().globals.clone();
        let pinned = self
            .temporary_source(st)
            .then(|| engine.program.objects[object].rec_slot)
            .flatten();
        let mut seen = Vec::new();
        let changed = (globals.iter().zip(&new).enumerate()).filter(|&(slot, (now, new))| {
            slot != curr_page && Some(slot) != pinned && self.differs_from_new(now, new, &mut seen)
        });
        changed.map(|(slot, _)| slot).collect()
    }

    /// `seen`: the codeunit instances already compared (they can hold each other). A SingleInstance codeunit outlives the form.
    fn differs_from_new(
        &mut self,
        now: &Value,
        new: &Value,
        seen: &mut Vec<*const RefCell<al_builtins::value::Instance>>,
    ) -> bool {
        match (now, new) {
            (Value::Record(now), Value::Record(_)) => {
                let blank = self.initial_fields(now.borrow().table as usize);
                let now = now.borrow();
                !now.filters.is_empty() || !Self::same_values(&now.fields, &blank)
            }
            (Value::Codeunit(now), _) => {
                if now.borrow().single || seen.contains(&Rc::as_ptr(now)) {
                    return false;
                }
                seen.push(Rc::as_ptr(now));
                let (object, globals) = (now.borrow().object as usize, now.borrow().globals.clone());
                let new = self.slot_defaults(&self.engine().program.objects[object].globals);
                globals.iter().zip(&new).any(|(a, b)| self.differs_from_new(a, b, seen))
            }
            _ => !now.identical(new),
        }
    }

    /// First line of `run_page_var` (Run and RunModal alike): a registered form raises before any trigger and is released.
    pub(crate) fn raise_registered_form(&mut self, st: &St, modal: bool) -> Result<(), Signal> {
        if st.borrow().variable_form != VariableForm::Registered {
            return Ok(());
        }
        self.begin_variable_run(st, modal, false)?;
        self.release_page_variable(st);
        assume(Assumption::DialogCloseRefused);
        Err(error_code(
            "A page with the identical handle has previously been registered.",
            "InvalidFormHandle",
        ))
    }

    /// End of a Page variable's `Run()` that returned Ok (`run_page_var`, `if variable_run`). No instance: a Trap() took it, or a
    /// Page-typed handler's site released it; both keep main.
    pub(crate) fn end_variable_run(&mut self, st: &St) -> Result<(), Signal> {
        self.empty_temp_rec_after_variable_run(st)?;
        let run = self.ended_run(st, false);
        let ended = !st.borrow().open && st.borrow().instance.is_some();
        if ended && run.measured() && run.leaves() == VariableForm::Released {
            self.release_page_variable(st);
        }
        Ok(())
    }

    /// A statement reads the variable or makes its next form: an answer that differs from the released one's is the assumption's.
    pub(crate) fn note_released_read(&self, st: &St) {
        if st.borrow_mut().dropped.take().is_some() {
            assume(Assumption::DialogCloseRefused);
        }
    }

    /// A `Run()` after a `Run()` that released only the record SetRecord gave, on a page main runs twice (no variables of its
    /// own, corpus:"LT PgVar Tests"/PageVar_RunTwiceOnOneVariable): while that record is the table's only row, the new form
    /// opens on it as main's kept one does, so the run reads nothing that differs. Takes the record; the caller asks
    /// [`Self::is_only_stored_row`] again after the run.
    pub(crate) fn take_same_row_run(
        &mut self,
        st: &St,
        modal: bool,
    ) -> Option<Rc<RefCell<al_builtins::value::RecordState>>> {
        let Some(Dropped::Record(record)) = st.borrow().dropped.clone() else {
            return None;
        };
        let runs = st.borrow().variable_runs;
        let main_runs =
            !modal && runs.last_modal == Some(false) && !runs.closed_in_handler && !self.has_own_globals(st);
        let same = main_runs && self.is_only_stored_row(&record);
        same.then(|| {
            st.borrow_mut().dropped = None;
            record
        })
    }

    pub(crate) fn is_only_stored_row(&mut self, rec: &Rec) -> bool {
        if rec.borrow().company.is_some() {
            return false;
        }
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let Ok(cx) = self.cx_for(rec, &t) else {
            return false;
        };
        let Ok(store) = self.store_for(rec) else {
            return false;
        };
        let key = t.primary_key(&rec.borrow().fields);
        store.count(&cx, &t, &[]).ok() == Some(1) && matches!(store.get(&cx, &t, &key), Ok(Some(_)))
    }

    /// The next Run or RunModal of the form a RunModal left the variable shows the same one, without OnInit
    /// (R3_next_*_{vm,vl}_none_a_vr), on the row it stood on: not on the row SetRecord gave before that RunModal, and SetTableView
    /// since then changes the view only. A SetRecord since then (`row_handed`) wins (R3_stand_*, R3_between_*). With no record
    /// given Rec still holds that row. `false`: not measured, main's row stays.
    pub(super) fn reopen_kept_form(&mut self, st: &St, row_handed: bool) -> bool {
        let Some(given) = st.borrow().set_record.clone().filter(|_| !row_handed) else {
            return self.ended_run(st, false).measured();
        };
        let stood_on_row = st.borrow().cursor == Cursor::Row && !st.borrow().draft;
        if !stood_on_row || !self.kept_row_measured(st) {
            return false;
        }
        let rec = self.page_rec(st);
        if !Self::same_values(&rec.borrow().fields, &given.borrow().fields) {
            assume(Assumption::DialogCloseRefused);
            al_builtins::value::RecordState::copy_buffer(&given, &rec);
        }
        true
    }

    /// A run of the variable starts. `trapped`: a TestPage's Trap() takes it, which no earlier run changes.
    pub(super) fn begin_variable_run(&self, st: &St, modal: bool, trapped: bool) -> Result<(), Signal> {
        let last = st.borrow_mut().variable_runs.last_modal.replace(modal);
        let later = !trapped && last.is_some_and(|last| last != modal || (!modal && self.has_own_globals(st)));
        let mut s = st.borrow_mut();
        s.variable_runs.main_refuses = later || s.variable_runs.closed_in_handler;
        drop(s);
        self.refuse_shown_setting(st)
    }

    /// The page declares variables of its own.
    pub(super) fn has_own_globals(&self, st: &St) -> bool {
        self.engine.program.objects[st.borrow().object as usize]
            .globals
            .iter()
            .any(|g| {
                !["Rec", "xRec", "CurrPage"]
                    .iter()
                    .any(|n| g.name.eq_ignore_ascii_case(n))
            })
    }

    /// The run shows a page setting that differs from Business Central on a variable's first run already (al-runner issue 11481),
    /// so no run main refuses is served with it: `Editable` = false, set by the page or through the variable (R3_set_{D,F,DI,CI}_*), and
    /// the two reads below.
    pub(super) fn shows_setting(&self, st: &St) -> Result<(), Signal> {
        st.borrow_mut().variable_runs.setting = true;
        self.refuse_shown_setting(st)
    }

    fn refuse_shown_setting(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().variable_runs.main_refuses {
            self.refuse_if_setting_shown(st)?;
        }
        Ok(())
    }

    /// At the end of a run main refuses: what it showed stays refused. A setting shown after the run is another run's.
    fn refuse_if_setting_shown(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().variable_runs.setting {
            return unsupported(
                "a later or refused run of a page whose Caption, Editable or LookupMode the runner does not show as measured (al-runner issue 11481)",
            );
        }
        Ok(())
    }

    /// `TestPage.Caption()` of a Card or List that Run shows in lookup mode (`Select - ` stands in front,
    /// R3_set_{C,L}_*_setlookup_getprop_vr), and of a List without a repeater (R3_set_LR_*).
    pub(super) fn caption_setting_read(&self, st: &St) -> Result<(), Signal> {
        let lookup_run = {
            let s = st.borrow();
            s.lookup && !s.modal
        };
        let hit = match self.page_type(st) {
            Some(Card) => lookup_run,
            Some(List) => lookup_run || (self.has_source(st) && !self.is_list(st)),
            _ => false,
        };
        if hit { self.shows_setting(st) } else { Ok(()) }
    }

    /// `Editable()` of a List without a repeater in lookup mode (R3_set_L_*_setlookup_getprop_*).
    pub(super) fn editable_setting_read(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().lookup && self.page_type(st) == Some(&List) && !self.is_list(st) {
            return self.shows_setting(st);
        }
        Ok(())
    }

    /// Whether the row a RunModal of `st` closed on is measured as the next run's: not over a temporary source.
    pub(super) fn kept_row_measured(&self, st: &St) -> bool {
        self.ended_run(st, false).measured() && self.has_source(st) && !self.temporary_source(st)
    }

    /// A Page variable's Run in lookup mode: OK is asked as LookupOK; Cancel, `TestPage.Close()` and the platform's close as
    /// LookupCancel (R3_one_{D,C,L}*_vk_*). A ConfirmationDialog is asked with Cancel, as without lookup mode.
    pub(super) fn run_in_lookup_mode(&self, st: &St) -> bool {
        let hit = self.lookup_run_measured(st);
        if hit && self.runs_close_code(st) {
            assume(Assumption::DialogCloseRefused);
        }
        hit
    }

    /// Such a run of a Card or List has a Cancel action, as in a RunModal (R3_one_{C,L}_vk_cancel_*); without lookup mode it
    /// has none (R3_save_{CR,LR}_vr_editcancel_*).
    pub(super) fn lookup_run_offers_cancel(&self, st: &St) -> bool {
        let hit = self.lookup_run_measured(st);
        if hit {
            assume(Assumption::DialogCloseRefused);
        }
        hit
    }

    fn lookup_run_measured(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.lookup && !s.modal && s.page_run.is_some()
        };
        let run = self.ended_run(st, false);
        shape && run.measured() && matches!(run.page, Some(StandardDialog | Card | List))
    }

    /// Clear(P) and P.Close() of a registered form ask OnQueryClosePage once more, and its subscribers where the page did not
    /// refuse; the answer changes nothing.
    pub(crate) fn ask_held(&mut self, st: &St) -> Result<Value, Signal> {
        if st.borrow().variable_form == VariableForm::Registered {
            // R3_use_*_vm_none_r_then_{clear,close}_vm; a ConfirmationDialog is asked with No.
            if self.runs_close_code(st) {
                assume(Assumption::DialogCloseRefused);
            }
            let action = match self.page_type(st) {
                Some(ConfirmationDialog) => "No",
                Some(StandardDialog) if st.borrow().lookup => "LookupCancel",
                _ => self.unattended_action(st),
            };
            if self.query_close_answer(st, vec![action_value(action)])? != Some(false) {
                self.page_event(st, "onqueryclosepageevent", Some(true), None)?;
            }
        }
        Ok(Value::Null)
    }

    pub(super) fn close_page_left_open(&mut self, st: &St, modal: bool) -> Result<(), Signal> {
        if !st.borrow().open {
            return Ok(());
        }
        // A ConfirmationDialog whose Yes or No was refused in the handler is asked with No (R3_one_F_*_{yes,no}_r); one the
        // handler left alone with Cancel.
        let refused_answer = st.borrow().close.refused()
            && self.page_type(st) == Some(&ConfirmationDialog)
            && self.ended_run(st, false).measured();
        let a = if refused_answer {
            assume(Assumption::DialogCloseRefused);
            "No"
        } else {
            self.unattended_action(st)
        };
        self.close_modal_left_open(st, a)?;
        if !st.borrow().open {
            return Ok(());
        }
        let (own, error) = {
            let s = st.borrow();
            (s.close.vetoed(), s.close.error())
        };
        let run = self.ended_run(st, false);
        // Main serves: modal, refused by the page's own trigger alone, or an error of it.
        let main = modal && (error && !run.refused || own && !run.others);
        if !main {
            if error || !run.refused || !run.measured() {
                return unsupported("a page whose OnQueryClosePage refused the platform's close");
            }
            assume(Assumption::DialogCloseRefused);
            self.refuse_if_setting_shown(st)?;
        }
        if run.refused {
            self.last_error = veto_error();
        }
        self.mark_closed(st);
        let registers = run.variable && run.measured();
        let mut s = st.borrow_mut();
        if modal {
            s.result = Some("None".into());
            if registers {
                s.variable_form = run.leaves();
            }
        }
        Ok(())
    }

    /// A close a false answer refused (`close_with`, its two refusals): the refusal is the last error, over an earlier one
    /// (testpage/TestPageCloseVeto_Tests.al:245 RP_PlainVeto_LastErrorAfterClose, :335 _ReplacesAnEarlierLastError). In the
    /// handler of a run: R3_one_*_{pr,vr,vk,pm,vm,vl}_{close,ok,cancel,yes,no}_r. The platform's own close records it in
    /// `close_page_left_open`.
    pub(super) fn record_refused_close(&mut self, st: &St, test_close: bool, via_action: bool) {
        let run = self.ended_run(st, test_close);
        let in_handler = self.ui_state.page_handler_depth > 0;
        let (page_run, by_code, own) = {
            let s = st.borrow();
            (s.page_run.is_some(), s.modal_run != ModalRun::Other, s.close.vetoed())
        };
        // R3_one_*: OK, Cancel, Yes, No and Close() alike.
        let by_test = test_close || via_action;
        // Main refuses the read of a non-modal run's refused TestPage.Close(): kept where the page shows such a setting.
        let as_main = test_close && own && !run.modal && st.borrow().variable_runs.setting;
        if by_test && in_handler && !as_main && run.measured() && (page_run || run.modal && by_code) {
            // Main passes a test that never reads it: the mark goes with the error to its readers (`AlError::read_hits`).
            let mut e = veto_error();
            e.read_hits = e.read_hits.with(Assumption::DialogCloseRefused);
            self.last_error = e;
        } else if test_close && own && !in_handler {
            self.last_error = veto_error();
        } else if test_close && own && !run.modal {
            self.last_error = al_builtins::native::unpinned_error();
        }
    }

    /// A List without parts that a Page variable runs modal, not in lookup mode. Its `TestPage.Close()` asks with OK
    /// (A_h_L_vm_close, assumption `dialog-close-refused`).
    pub(super) fn variable_modal_list(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.modal && !s.lookup && s.modal_run == ModalRun::Variable
        };
        let run = self.ended_run(st, true);
        let list = shape && run.plain && run.page == Some(List);
        // Only the page's close code sees the action.
        if list && self.runs_close_code(st) {
            assume(Assumption::DialogCloseRefused);
        }
        list
    }

    /// `answer_page`: TestPage.Close() in the handler of a modal run, refused (`vetoed`) or allowed: RunModal raises
    /// (PageModalQueryCloseVeto.al:167, :236; "LT CB Handler Tests"/ModalHandler_CallsClose_RunModalOutcome).
    pub(super) fn closed_in_modal_handler(&mut self, st: &St, vetoed: bool) -> Result<Value, Signal> {
        let run = EndedRun {
            modal: MODAL,
            refused: vetoed,
            ..self.ended_run(st, true)
        };
        let of = st.borrow().modal_run;
        // Pinned (no mark): the page's own refusal, and an allowed close of these page types and runs.
        let pinned = if vetoed {
            !run.others
        } else {
            match (&run.page, of) {
                (Some(StandardDialog), ModalRun::Static) | (Some(Card), ModalRun::Variable) => true,
                // corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerClose_NoError ListStaticRunModal_HandlerClose_NoError
                (Some(Card | List), ModalRun::Static) if self.without_parts(st) && !run.others => true,
                _ => self.empty_open_test_close_measured(st)?,
            }
        };
        if !pinned {
            // `Other` (a relation lookup from a place no pin names) keeps the refusal it had (issue 7479).
            if of == ModalRun::Other || !run.measured() {
                if vetoed {
                    self.refuse_unpinned_modal_veto(st)?;
                }
                return unsupported(
                    "a TestPage.Close() in a ModalPageHandler of a page type or run other than a static RunModal of a StandardDialog or a Page variable's RunModal of a Card (not pinned)",
                );
            }
            assume(Assumption::DialogCloseRefused);
            {
                let mut s = st.borrow_mut();
                s.variable_runs.closed_in_handler = true;
                s.variable_runs.main_refuses = true;
            }
            self.refuse_shown_setting(st)?;
        }
        st.borrow_mut().modal = false;
        // RunModal raises, so the form goes with `clear_failed_page_var`.
        if !vetoed {
            self.blank_rec_after_close_in_handler(st);
        }
        let id = crate::object_ids::declared_id(self.engine.program.objects[st.borrow().object as usize].id)?;
        Err(error_code(
            format!("The RunModal procedure could not close the page {id} as it has already been closed."),
            "TestCodeUnit",
        ))
    }
}

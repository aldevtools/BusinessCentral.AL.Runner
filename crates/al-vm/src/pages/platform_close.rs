//! The close the platform asks of a page its handler left open (`answer_page`), a `TestPage.Close()` in a modal handler,
//! and what a Page variable is after either. Owns `PageState::variable_form`. Entry points: `close_page_left_open` and
//! `closed_in_modal_handler` (by `answer_page`), `raise_registered_form` and `end_variable_run` (by `run_page_var`),
//! `ask_held` (by `Clear` and `Close()`), `take_released_form` (by `page_instance`, which makes the next form).
//!
//! Measured in corpus PR 2655 (pages/refused-close-matrix; the cell names below), 2701 (pages/page-variable-runs) and 2412
//! (pages/dialog-close-refused/DialogCloseRefused.al). One rule (`EndedRun::leaves`) and one predicate (`EndedRun::measured`)
//! serve every site; what the pinned corpus does not hold runs under the assumption `dialog-close-refused`, and a run outside
//! the predicate keeps main's answer.

use super::state::{ModalRun, veto_error};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_ir::PageType::{
    self, Card, ConfirmationDialog, Document, List, ListPlus, NavigatePage, StandardDialog, Worksheet,
};

/// The argument of a close trigger asked with `action`.
pub(in crate::pages) fn action_value(action: &str) -> Value {
    use al_builtins::{sysenum::CLOSE_ACTION_MEMBERS, value::ACTION_MEMBERS};
    let named: &[&str] = match action {
        "Preview" | "Print" => &CLOSE_ACTION_MEMBERS,
        _ => &ACTION_MEMBERS,
    };
    let members: std::sync::Arc<[String]> = named.iter().map(|m| m.to_string()).collect();
    let ordinal = named.iter().position(|m| *m == action).unwrap_or(0) as i32;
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
    /// The form is gone, the variable is as a declared one; the next use of any kind makes a new form (`construct_page`).
    Released(Evidence),
}

/// What a test that uses a released variable again rests on.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Evidence {
    /// The pins of [`Session::release_evidence`].
    Pinned,
    /// Those pins for the new form; that it does not stand on the row SetRecord gave the released one is the assumption's
    /// (R3_row_*_vr_*): a read of its Rec flags.
    RowAssumed,
    /// The assumption `dialog-close-refused`.
    Assumed,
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
    /// The handler of a non-modal Run raised. Business Central still asks OnQueryClosePage there (BC 28.5, probe cells
    /// ERR_C_r_var_err_*, corpus PR 2701), the runner does not, so what the page holds afterwards is not known.
    pub(crate) handler_raised: bool,
    /// The run now starting is a Run that shows the form a RunModal left the variable.
    pub(crate) run_shows_kept_form: bool,
    /// `PageState::set_record` is the row a LookupOK closed on, not a record SetRecord handed.
    pub(crate) record_of_lookup_ok: bool,
    /// A TestPage's Trap() took the Card of the last run, and neither SetRecord nor SetTableView was called since.
    pub(crate) taken_by_trap: bool,
}

/// The refusal of a Page variable's run of the other kind than the one before.
pub(crate) const OTHER_KIND_RUN: &str =
    "a Page variable run modal after a non-modal run, or the other way round (whether OnInit runs again is not pinned)";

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
    refused: bool,
    /// An extension's OnQueryClosePage or a subscriber to its event takes part.
    others: bool,
    /// No parts.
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

    /// An allowed `TestPage.Close()` in the handler: these page types raise as a Card does, with and without parts, by a
    /// variable or by id (BC 28.5, cells {Document,ListPlus,Worksheet,NavigatePage,Part*}_{L,P,S}_Close_N_E, corpus PR 2705).
    /// The pinned corpus holds a Worksheet with a ListPart (corpus:"LT WB Modal Close Tests"/ExplicitTestPageCloseRaisesAlreadyClosedError).
    fn handler_close_measured(&self) -> bool {
        !self.refused
            && !self.others
            && matches!(
                self.page,
                Some(Card | List | Document | ListPlus | Worksheet | NavigatePage)
            )
    }

    /// The rule for a RunModal the platform closed: a refused close leaves the form registered, else it is the variable's own.
    /// Every other end takes the form from the variable: a Run (`end_variable_run`) and a RunModal whose handler closed the
    /// page, which raises (`clear_failed_page_var`).
    fn leaves(&self) -> VariableForm {
        if self.refused {
            VariableForm::Registered
        } else {
            VariableForm::Own
        }
    }
}

impl Session {
    fn ended_run(&self, st: &St) -> EndedRun {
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
            refused: s.close.refused(),
            others: self.modal_veto_unpinned(st),
            plain: self.without_parts(st),
        }
    }

    pub(crate) fn page_type(&self, st: &St) -> Option<&PageType> {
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
    fn release_page_variable(&mut self, st: &St, evidence: Evidence) {
        let mut fresh = PageState::closed(st.borrow().object);
        fresh.variable_form = VariableForm::Released(evidence);
        fresh.variable_runs = st.borrow().variable_runs;
        *st.borrow_mut() = fresh;
    }

    /// What is pinned of a form that is gone after a `Run()` for a next use [`Session::note_unpinned_next_use`] lets
    /// through: a Card or List whose close was
    /// allowed, not in lookup mode, without a Caption, Editable or view of the variable, without an extension, whose own
    /// variables are of the types below: corpus:"W2 Init Tests"/PageVariable_RunThenGetter and
    /// PageVariable_RunTwice (Integer), corpus:"PNL Page Var Open Row"/TempPick_Empty_VariableRun_HandlerTypesRow (Text, a
    /// SingleInstance codeunit), corpus:"LT CapRead Tests"/P182b_Static_BeforeRunAfterRun (Text, no source), and with
    /// SetRecord corpus:"LT PgVar Tests"/PageVar_RunTwiceOnOneVariable, which logs the triggers and not the row.
    fn release_evidence(&self, st: &St, run: &EndedRun) -> Evidence {
        let s = st.borrow();
        let object = &self.engine.program.objects[s.object as usize];
        // `variable_preset`: the run consumed its preset and the close dropped it, and `Editable(x)` was still called.
        let given = s.lookup || s.caption.is_some() || s.variable_preset.is_some() || s.set_view;
        let own = [
            object.rec_slot,
            object.xrec_slot,
            Some(page_of(&self.engine, st).curr_page_slot),
        ];
        let pinned_types = (object.globals.iter().enumerate()).all(|(slot, g)| match &g.ty {
            _ if own.contains(&Some(slot)) => true,
            RtType::Integer | RtType::Text(_) => true,
            RtType::Codeunit(c) => self.engine.object_facts[*c as usize].single_instance,
            _ => false,
        });
        let pinned = run.modal == RUN
            && run.variable
            && !run.refused
            && !run.others
            && run.plain
            && matches!(run.page, Some(Card | List))
            && !given
            && page_of(&self.engine, st).extensions.is_empty()
            && pinned_types;
        match (pinned, s.set_record.is_some() || s.row_assumed) {
            (true, false) => Evidence::Pinned,
            (true, true) => Evidence::RowAssumed,
            (false, _) => Evidence::Assumed,
        }
    }

    /// First line of `run_page_var` (Run and RunModal alike): a registered form raises before any trigger and is released.
    pub(crate) fn raise_registered_form(&mut self, st: &St, modal: bool) -> Result<(), Signal> {
        if st.borrow().variable_form != VariableForm::Registered {
            return Ok(());
        }
        self.begin_variable_run(st, modal, false)?;
        self.release_page_variable(st, Evidence::Assumed);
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
        // A Page-typed handler's site leaves no record.
        let taken = st.borrow().instance.is_none() && st.borrow().set_record.is_some() && self.is_card(st);
        st.borrow_mut().variable_runs.taken_by_trap = taken;
        let run = self.ended_run(st);
        let ended = !st.borrow().open && st.borrow().instance.is_some();
        if ended && run.measured() {
            let evidence = self.release_evidence(st, &run);
            self.release_page_variable(st, evidence);
        }
        Ok(())
    }

    /// A run of the variable whose last page a Trap() took: the page is a new one, with neither the record nor the view the
    /// variable gave the last one (cells {S,ST}_{T,LT}_*_*, second run, of corpus PR 2701). A SetRecord in between finds no
    /// view either. What any other call on the variable finds there is not measured and keeps main's answer.
    pub(crate) fn drop_what_the_trap_took(&self, st: &St) {
        let mut s = st.borrow_mut();
        if std::mem::take(&mut s.variable_runs.taken_by_trap) {
            assume(Assumption::CardOpensOnHandedRecord);
            s.set_record = None;
            s.set_view = false;
        }
    }

    /// `page_instance` makes the next form of the variable: any use of a released variable comes here first.
    pub(crate) fn take_released_form(&self, st: &St) -> Option<Evidence> {
        let VariableForm::Released(evidence) = std::mem::take(&mut st.borrow_mut().variable_form) else {
            return None;
        };
        if evidence == Evidence::Assumed {
            assume(Assumption::DialogCloseRefused);
        }
        Some(evidence)
    }

    /// SetRecord hands the new form a row (`given`), or the form starts on one that is the assumption's.
    pub(crate) fn assume_released_row(&self, st: &St, given: bool) {
        if given {
            self.mark_released_row(st, false);
        }
        st.borrow_mut().row_assumed = !given;
        self.mark_released_row(st, true);
    }

    /// Where the row of the new form is the assumption's: a read of Rec flags the test from now on (`on`), or no longer.
    /// Off only while the runner opens the page (`open_page_as_inner`), so that its own fetch is no read; the AL code that
    /// runs meanwhile switches it on (`with_released_row`).
    pub(crate) fn mark_released_row(&self, st: &St, on: bool) {
        if !st.borrow().row_assumed {
            return;
        }
        for r in self.page_records(st) {
            r.borrow_mut().buffer_assumption = on.then_some(Assumption::DialogCloseRefused.into());
        }
    }

    /// AL code that sees the page's Rec runs: a trigger or procedure (`page_call`) or a subscriber (`raise_page_event`).
    pub(crate) fn with_released_row<T>(&mut self, st: &St, code: impl FnOnce(&mut Self) -> T) -> T {
        let marked = |s: &Self| (s.page_records(st).first()).is_some_and(|r| r.borrow().buffer_assumption.is_some());
        let before = marked(self);
        self.mark_released_row(st, true);
        let result = code(self);
        self.mark_released_row(st, before);
        result
    }

    /// The next Run or RunModal of the form a RunModal left the variable shows the same one, without OnInit
    /// (R3_next_*_{vm,vl}_none_a_vr), on the row it stood on: not on the row SetRecord gave before that RunModal, and SetTableView
    /// since then changes the view only. A SetRecord since then (`row_handed`) wins (R3_stand_*, R3_between_*). With no record
    /// given Rec still holds that row. `false`: not measured, main's row stays.
    pub(super) fn reopen_kept_form(&mut self, st: &St, row_handed: bool) -> bool {
        let Some(given) = st.borrow().set_record.clone().filter(|_| !row_handed) else {
            return self.ended_run(st).measured();
        };
        let stood_on_row = st.borrow().cursor == Cursor::Row && !st.borrow().draft;
        if !stood_on_row || !self.kept_row_measured(st) {
            return false;
        }
        let rec = self.page_rec(st);
        if !Self::same_values(&rec.borrow().fields, &given.borrow().fields) {
            assume(Assumption::DialogCloseRefused);
            let as_read = al_builtins::marks::Transfer::PageGetRecord;
            al_builtins::value::RecordState::copy_buffer(&given, &rec, as_read);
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

    /// Whether the row a RunModal of `st` closed on is measured as the next run's: over a stored source and a temporary one
    /// (`SourceTableTemporary` or the table's `TableType`) alike (P8_{S,ST,TT}_*).
    pub(super) fn kept_row_measured(&self, st: &St) -> bool {
        self.ended_run(st).measured() && self.has_source(st)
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
        let run = self.ended_run(st);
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
            && self.ended_run(st).measured();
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
        let run = self.ended_run(st);
        // Main serves: modal, refused by the page's own trigger alone, or an error of it.
        let main = modal && (error && !run.refused || own && !run.others);
        // A page a subscriber kept open over its deleted row asks again when its handler ends, and answers the same
        // (corpus-pr3152:"EVT GoneClose Tests").
        let kept = modal && run.refused && !error && !own && self.keeps_refused_forced_close(st);
        if !main && kept {
            assume(Assumption::ForcedCloseEvents);
        } else if !main {
            if error || !run.refused || !run.measured() {
                return unsupported("a page whose OnQueryClosePage refused the platform's close");
            }
            assume(Assumption::DialogCloseRefused);
            self.refuse_if_setting_shown(st)?;
        }
        if run.refused {
            self.replace_last_error(veto_error());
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
        let run = self.ended_run(st);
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
            self.replace_last_error(e);
        } else if test_close && !in_handler && (own || !run.modal && self.keeps_refused_forced_close(st)) {
            // The second arm: a subscriber keeps the page a deleted row would close (`forced_close_events.rs`).
            self.replace_last_error(veto_error());
        } else if test_close && own && !run.modal {
            self.replace_last_error(al_builtins::native::unpinned_error());
        } else if via_action && own && self.request_ext_triggers(st.borrow().object as usize) {
            // The OK or Cancel of a request page with triggers of an extension, also when the platform's Cancel then closes the
            // page (corpus PR 2391 `N1_Query_*False*`, `N2_Query_*False*`). Another request page keeps the last error it had
            // (`left_open_veto` sets it at the second veto).
            assume(Assumption::RpextRequestPageSteps);
            self.replace_last_error(veto_error());
        } else if via_action && own && self.is_request_page(st) && self.has_source(st) {
            // The OK or Cancel of a request page with a source table, also when the platform's Cancel then closes the page
            // (corpus PR 3247, `RQS Last Error Tests`: false, then true). The mark goes with the error to its readers.
            let mut e = veto_error();
            e.read_hits = e.read_hits.with(Assumption::RequestPageSourceTable);
            self.replace_last_error(e);
        }
    }

    /// A List without parts that a Page variable runs modal, not in lookup mode. Its `TestPage.Close()` asks with OK
    /// (A_h_L_vm_close, assumption `dialog-close-refused`).
    pub(super) fn variable_modal_list(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.modal && !s.lookup && s.modal_run == ModalRun::Variable
        };
        let run = self.ended_run(st);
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
            ..self.ended_run(st)
        };
        let of = st.borrow().modal_run;
        // Pinned (no mark): the page's own refusal, and an allowed close of these page types and runs.
        let pinned = if vetoed {
            !run.others
        } else {
            match (&run.page, of) {
                // A page a refused forced close kept open (cells P_M*_V of standalone probes R6 and R8 of its entry).
                (_, ModalRun::Static | ModalRun::Variable) if self.keeps_refused_forced_close(st) => true,
                (Some(StandardDialog), ModalRun::Static) | (Some(Card), ModalRun::Variable) => true,
                // corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerClose_NoError ListStaticRunModal_HandlerClose_NoError
                (Some(Card | List), ModalRun::Static) if run.plain && !run.others => true,
                _ => self.empty_open_test_close_measured(st)?,
            }
        };
        if !pinned {
            // `Other` (a relation lookup from a place no pin names) keeps the refusal it had (issue 7479).
            if of == ModalRun::Other || !(run.measured() || run.handler_close_measured()) {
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

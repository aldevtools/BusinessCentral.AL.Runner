//! A page over an empty view: whether it lands on a blank record, how often, and the state it is in afterwards (al-runner issue
//! 6924, corpus branch p1218-blank-row-r5, tests/al-language/pages/newrecord-blank-row/r5, assumption `blank-record-landing`).
//! This module owns `PageState::no_row` and the landing rules R1-R3 of the design (handoffs/redesign-10950-1218.md); the open
//! (`open/landing.rs`) and the test filter (`filter.rs`) reach it through `page_first_row_from` and hold no rule of their own.
//!
//! - R1, who lands: a top-level page over a source, not a tree, not a lookup, opened with Edit (or View on a Worksheet), lands only when
//!   it is editable as a whole (no page `Editable = false`, no `CurrPage.Editable(false)`). Otherwise no trigger runs
//!   (`NoRow::NotLanded`). InsertAllowed, SourceTableTemporary, the repeater's Editable and rows outside the view do not change that.
//! - R2, one landing: OnFindRecord, a re-initialized record, OnNewRecord (page, subscriber, extension) and OnAfterGetCurrRecord, then the
//!   page shows a blank record (`NoRow::Blank`), on every page type.
//! - R3, a new row: a list-like page (List, Worksheet, ListPlus with a repeater) whose repeater is editable and whose InsertAllowed is not
//!   false runs the landing a second time, without a second OnFindRecord, and stands on the new row. A repeater with Editable false
//!   (literal or variable) or InsertAllowed = false stays blank after one run.
//!
//! - R13/R14, the error an OnNewRecord raises while landing: held (`Held`) or the page's abort (`land_blank_record`, `landing_abort`).
//! - R4, First on the blank record (`first_in_blank_list`, `first_on_blank_card`); the other calls on a held record
//!   (`call_on_held_record`) answer as measured or refuse.
use super::open::{Landing, RepeaterLine};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::page_op::PageMethod;

/// What a page shows over a view with no row, and what ran to get there.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum NoRow {
    /// A row or the new-row line is shown, or the page never opened over an empty view.
    #[default]
    None,
    /// The view is empty and no landing ran (the page is not editable as a whole, R1).
    NotLanded,
    /// A landing ran and the page shows a blank record: the fields read blank and are not editable.
    Blank,
    /// `Blank`, and OnNewRecord raised: the error is the last error and the page takes no insert.
    Held,
}

impl NoRow {
    /// The page shows a blank record, `Blank` or `Held`.
    pub fn shows_blank(self) -> bool {
        matches!(self, NoRow::Blank | NoRow::Held)
    }
}

/// What an error of the landing's own OnNewRecord does.
enum Raised {
    /// R13: the error is the last error and the open succeeds.
    Held,
    /// R14: the page is gone.
    Abort,
}

/// How often the landing runs over an empty view.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Plan {
    /// R1: no landing.
    Skip,
    /// R2: one run, the page shows a blank record.
    Once,
    /// R3: two runs, the page stands on the new row.
    Twice,
}

impl Session {
    /// The landing of a page over an empty view, when this module owns the page (`Ok(true)`: it ran or was skipped, and the caller
    /// has nothing left to do but read the expressions). `Ok(false)`: a part, a lookup, a tree, a page without source, another page
    /// type or mode, a repeater whose Editable is an expression, the failed-step line of `failed_step_blank.rs`: main's branches follow.
    pub(super) fn land_over_empty_view(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(plan) = self.blank_record_plan(st)? else {
            return Ok(false);
        };
        if plan == Plan::Skip {
            st.borrow_mut().no_row = NoRow::NotLanded;
            return Ok(true);
        }
        let held = self.land_blank_record(st)?;
        if plan == Plan::Once || held {
            Self::show_blank_record(st, held);
        } else {
            self.second_new_line_landing(st)?;
        }
        self.note_landing(st, plan);
        Ok(true)
    }

    /// One landing of the blank record: OnFindRecord's record re-initialized, OnNewRecord and its followers. `true`: OnNewRecord
    /// raised an error that is held (R13): it is the last error (code `Dialog:TargetInvocation`), the landing ends there (no
    /// subscriber, no extension trigger, no OnAfterGetCurrRecord) and the open succeeds (T_W_5.al:367, T_W_Ext.al:364
    /// `Edit_err_s0_F_F`). A TestField aborts the page (R14, `landing_abort`). Every other error keeps main's refusal.
    pub(in crate::pages) fn land_blank_record(&mut self, st: &St) -> Result<bool, Signal> {
        self.pages.failed_trigger = None;
        match self.land_on_new_line_staged(st, false) {
            Ok(Landing::Done) => Ok(false),
            Ok(Landing::NewRecordFailed(e)) => match self.raise_of_page_new_record(st, &e) {
                Some(Raised::Held) => {
                    let mut e = *e;
                    e.code = "Dialog:TargetInvocation".into();
                    self.hold_error(e)?;
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordErrorHeld);
                    Ok(true)
                }
                Some(Raised::Abort) => Err(self.landing_abort(st, *e)),
                None => Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false),
            },
            Ok(Landing::NewRecordEventFailed(e) | Landing::StampFailed(e)) => {
                Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false)
            }
            Err(e) => Self::refuse_empty_view_landing_error(Err(e)).map(|()| false),
        }
    }

    /// TestPage.OpenNew: the draft's OnNewRecord. An error with the code Dialog or TestField from the page's own trigger ends the
    /// page (R14, T_C_0.al:482 `AeNew_err_s0` and the `AeNew_tf`, `AeNew_empty` cells of every page type but a Worksheet, whose
    /// OpenNew main already refuses): `Page New - <page name> has to close.`, the code `FormAbort:` and the error's own code, no
    /// close trigger. A page with a Caption keeps main's error (the text is measured without one).
    pub(in crate::pages) fn open_new_draft(&mut self, st: &St) -> Result<(), Signal> {
        self.pages.failed_trigger = None;
        match self.start_draft(st, false) {
            // A temporary source keeps main's raw error text (corpus:"Confirm No Handler Tests"/
            // Confirm_BoundHandler_PageTrigger_ReplyBeatsDefaultTrue); the abort cells measure stored sources only.
            Err(Signal::Error(e))
                if self.raise_of_page_new_record(st, &e).is_some()
                    && !self.page_property_true(st, "SourceTableTemporary") =>
            {
                let object = st.borrow().object as usize;
                if self.has_caption(object) {
                    return Err(Signal::Error(e));
                }
                let name = self.engine.program.objects.heads()[object].name.clone();
                self.mark_closed(st);
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordAbort);
                Err(Signal::Error(Box::new(al_builtins::native::AlError {
                    message: format!("Page New - {name} has to close."),
                    code: format!("FormAbort:{}", e.code),
                    ..Default::default()
                })))
            }
            other => other,
        }
    }

    /// The page shows the blank record of its landing: no row under the cursor, no draft, held when OnNewRecord raised.
    fn show_blank_record(st: &St, held: bool) {
        let mut s = st.borrow_mut();
        s.cursor = Cursor::None;
        s.draft = false;
        s.no_row = if held { NoRow::Held } else { NoRow::Blank };
    }

    /// The page object declares a Caption or CaptionML property (the abort texts are measured without one).
    fn has_caption(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"))
    }

    /// What error `e` of the landing's OnNewRecord is, by the facts the cells measure: the page's own trigger raised it (not a
    /// page extension's trigger: the frame ends at the page's body), the page has no part control and no OnFindRecord on a RunModal (not served), and the code is `Dialog` (`Error(text)`, `Error('')`,
    /// `Error(ErrorInfo)`, T_W_5.al:367/574/617/660/685) or `TestField` (T_W_5.al:536). A row the trigger inserted before the raise
    /// stays (probe cells M3, pages `W_Ins` and `C_Ins`): neither the held error nor the abort undoes it.
    fn raise_of_page_new_record(&self, st: &St, e: &al_builtins::native::AlError) -> Option<Raised> {
        let object = st.borrow().object as usize;
        let own = self
            .pages
            .failed_trigger
            .as_ref()
            .is_some_and(|(o, n)| *o as usize == object && n == "onnewrecord");
        // RunModal reads OnFindRecord twice before the landing (T_W_Find.al:455 `Init;Open;Find;Find;New`); main reads it once.
        let modal_find = st.borrow().modal && self.declares(st, "onfindrecord");
        let engine = self.engine();
        let part_free = st.borrow().parts.is_empty()
            && !page_of(&engine, st)
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::Part);
        if !(own && part_free) || modal_find {
            return None;
        }
        match e.code.as_str() {
            "Dialog" => Some(Raised::Held),
            "TestField" => Some(Raised::Abort),
            _ => None,
        }
    }

    /// R14: the TestField of the landing's OnNewRecord ends the page (no close trigger runs), worded by the route that opened it:
    /// the test's OpenEdit (and OpenView on a Worksheet) raises `Page <name> has to close.` with the code `FormAbort:TestField`
    /// (T_W_5.al:536, :710), RunModal raises the TestField error itself with the code `ClientPageAbort:FormAbort` (T_W_5.al:869).
    /// A page with a Caption and every other route are not measured and refuse.
    fn landing_abort(&mut self, st: &St, e: al_builtins::native::AlError) -> Signal {
        let (modal, page_run, test_page) = {
            let s = st.borrow();
            (
                s.modal,
                s.page_run.is_some(),
                s.opened_by_test && !s.lookup && s.host.is_none(),
            )
        };
        let object = st.borrow().object as usize;
        let has_caption = self.has_caption(object);
        let abort = if modal && !page_run {
            let mut abort = e;
            abort.code = "ClientPageAbort:FormAbort".into();
            Signal::Error(Box::new(abort))
        } else if test_page && !modal && !has_caption {
            match self.page_close_for_permission(object) {
                Signal::Error(mut abort) => {
                    abort.code = "FormAbort:TestField".into();
                    Signal::Error(abort)
                }
                other => other,
            }
        } else {
            return Signal::unsupported(
                "a TestField in OnNewRecord at the landing of a page that is neither the test's own page without a Caption nor a RunModal (the text and code of the abort are not measured)",
            );
        };
        self.mark_closed(st);
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordAbort);
        abort
    }

    /// The second run of a list's landing: xRec is blank again at the second OnNewRecord
    /// (corpus:"LT PnG Refresh"/QL_Jnl_SheetFG2_OpenOnNoRow `P.NEW(T1/B1/0 x=//0 below=Yes);P.AGCR(T1/B1/0 x=T1/B1/0)` twice).
    pub(super) fn second_new_line_landing(&mut self, st: &St) -> Result<(), Signal> {
        let table = self.page_rec(st).borrow().table as usize;
        let blank = self.initial_fields(table);
        self.set_xrec_fields(st, blank.to_vec());
        self.land_on_new_line_over_empty_view(st)?;
        let stamped = !Self::same_values(&self.page_rec(st).borrow().fields, &blank);
        st.borrow_mut().split_starts_low = stamped;
        Ok(())
    }

    /// After an error of OnNewRecord was held (`NoRow::Held`), the cells measure First, Next, Close, New, a SetValue and the read of a
    /// Rec field's Value and Editable (corpus branch p1218-blank-row-r5 T_C_5.al:367 `o.id`, `o.name`, `o.edId`): the blank record reads
    /// blank and not editable. New raises the insert-denied error (`new_record`), SetValue raises `The row does not exist on the
    /// TestPage.` Any other call of the test on the page is refused; `call` is the test's call (`note_test_call`), `target` the control
    /// it went to.
    pub(in crate::pages) fn call_on_held_record(
        &self,
        st: &St,
        call: Option<TestCall>,
        target: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        if st.borrow().no_row != NoRow::Held {
            return Ok(());
        }
        let rec_field = match target {
            Some(ControlTarget::Control(i)) => self.control_field(st, *i).is_some(),
            _ => false,
        };
        match call {
            None | Some(TestCall::Page(PageMethod::First | PageMethod::Next | PageMethod::Close | PageMethod::New)) => {
                Ok(())
            }
            Some(TestCall::Read | TestCall::Other(PageMethod::Editable)) if rec_field => Ok(()),
            Some(TestCall::Write(_)) => Err(crate::pages::row_not_found()),
            Some(_) => unsupported(
                "a call on a page after the error of its OnNewRecord was held at the open (only First, Next, Close, New, SetValue and the read of a record field are measured; what the blank record holds afterwards is not)",
            ),
        }
    }

    /// A page without a repeater of the type Card, Document or ListPlus: it shows one record.
    fn card_like(&self, st: &St) -> bool {
        matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Card | al_ir::PageType::Document | al_ir::PageType::ListPlus)
        ) && !self.is_list(st)
    }

    /// The page stands on the blank record of its landing, with no row under the cursor: the state R4 and R6 read.
    fn on_blank_record(&self, st: &St) -> bool {
        let s = st.borrow();
        s.mode == PageMode::Edit && s.host.is_none() && !s.lookup && s.no_row.shows_blank() && s.cursor == Cursor::None
    }

    /// R4, list-like: First() on the blank record of a list answers No and reads nothing, not even OnFindRecord, and a row the
    /// test inserted since is not found (T_L_Find.al `Edit_eimsg_s0_F`: `<F>;<close>`, T_L_5.al `Edit_err_s0_INS_F_F`; probe PR 2392).
    pub(in crate::pages) fn first_in_blank_list(&self, st: &St) -> bool {
        self.on_blank_record(st) && self.is_list(st)
    }

    /// R4, card-like: First() found no row on the blank record of a Card, Document or ListPlus without repeater: the landing runs
    /// again (OnFindRecord's record re-initialized, OnNewRecord and OnAfterGetCurrRecord, an error of OnNewRecord is held as at
    /// the open, R13) and the answer is No (corpus PR 2359 Card_OpenEdit `OnOpenPage;OnNewRecord;open;OnNewRecord;first=No`;
    /// T_C_0.al:343 `Edit_ok_s0_F_F_F`, T_C_5.al:367 `Edit_err_s0_F_F_F`, T_C_Find.al `Edit_eimsg_s0_F`, probe PR 2392). A row in view
    /// is found first (T_C_0.al:1388 `Edit_ok_s0_INS_F_F`). `None`: not this state.
    pub(in crate::pages) fn first_on_blank_card(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        if !(self.on_blank_record(st) && self.card_like(st)) {
            return Ok(None);
        }
        let held = self.land_blank_record(st)?;
        Self::show_blank_record(st, held);
        // The second landing of a Card's open is itself unpinned in the shapes beyond Card_OpenEdit (main answers No without running
        // OnNewRecord again), so every run through it is flagged, quiet or raising.
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordErrorHeld);
        Ok(Some(false))
    }

    /// R1-R3 for `st`, from the facts the rules read: top level, source, no tree, no lookup, the mode, the page type, the page's own
    /// editability, the repeater's Editable and InsertAllowed.
    fn blank_record_plan(&mut self, st: &St) -> Result<Option<Plan>, Signal> {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.clone();
        let (mode, top_level, lookup, new_line, failed_step) = {
            let s = st.borrow();
            (s.mode, s.host.is_none(), s.lookup, s.new_line, s.failed_step.is_some())
        };
        let worksheet = page_type == Some(al_ir::PageType::Worksheet);
        let mode_lands = mode == PageMode::Edit || (mode == PageMode::View && worksheet);
        if !top_level || lookup || !mode_lands || !self.has_source(st) || self.tree_indentation(st).is_some() {
            return Ok(None);
        }
        let has_repeater = self.is_list(st);
        let card_like = self.card_like(st);
        let list_like = has_repeater
            && matches!(
                page_type,
                Some(al_ir::PageType::List | al_ir::PageType::Worksheet | al_ir::PageType::ListPlus)
            );
        if !(card_like || list_like) || (new_line && failed_step) {
            return Ok(None);
        }
        if !self.editable_as_a_whole(st) {
            return Ok(Some(Plan::Skip));
        }
        if card_like {
            return Ok(Some(Plan::Once));
        }
        let insert_allowed = !flag_denied(&self.engine(), object, "InsertAllowed")?;
        // The probe pages declare no DelayedInsert: a page with it keeps main's answer (ws_trigger_order.rs
        // `NewDelayed_View_Empty_KeepsMain`), which runs one landing only for an Edit-mode Worksheet without InsertAllowed
        // (corpus:"LT Y50 NL Tests"/G520_NoNewLine_EmptyView_ToBatchWithRows).
        if self.page_property_true(st, "DelayedInsert") {
            let once =
                worksheet && mode == PageMode::Edit && !insert_allowed && self.repeater_line(st)? == RepeaterLine::Free;
            return Ok(once.then_some(Plan::Once));
        }
        Ok(match self.repeater_line(st)? {
            RepeaterLine::Unknown => None,
            RepeaterLine::Denied => Some(Plan::Once),
            RepeaterLine::Free if !insert_allowed => Some(Plan::Once),
            // A list that offers no new-row line for another reason (a handed record filtered to a value the blank row does not
            // hold) keeps main's answer.
            RepeaterLine::Free if new_line || mode == PageMode::View => Some(Plan::Twice),
            RepeaterLine::Free => None,
        })
    }

    /// Rule F: a landing is flagged when it dispatches a body the corpus pins in no shape of its own. The shapes main ran before
    /// this module (a Card-like page once, a List or Worksheet with an editable repeater twice, a List with a repeater that says
    /// Editable false once, a Worksheet without InsertAllowed once) pass without an id; a landing that dispatches no body sets the
    /// state silently.
    fn note_landing(&self, st: &St, plan: Plan) {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.clone();
        let pinned_shape = match plan {
            Plan::Skip => true,
            Plan::Once => match page_type {
                Some(al_ir::PageType::Card | al_ir::PageType::Document | al_ir::PageType::List) => true,
                Some(al_ir::PageType::ListPlus) => !self.is_list(st),
                Some(al_ir::PageType::Worksheet) => {
                    flag_denied(&self.engine(), object, "InsertAllowed").unwrap_or(false)
                }
                _ => false,
            },
            Plan::Twice => st.borrow().mode == PageMode::Edit,
        };
        if !pinned_shape && self.landing_dispatches_a_body(st) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlankRecordLanding);
        }
    }

    /// The landing runs code a test can see: a trigger of the page or of an extension, or a subscriber of its events.
    fn landing_dispatches_a_body(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        ["onnewrecord", "onaftergetcurrrecord", "onfindrecord"]
            .iter()
            .any(|t| page.triggers.iter().any(|(n, _)| n == t) || page.ext_triggers.iter().any(|(n, ..)| n == t))
            || engine.events.is_subscribed(object, "onnewrecordevent")
            || engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
    }
}

//! Whether the trigger of a control (OnDrillDown, OnAssistEdit, OnLookup) changed the row the page shows, and what the page does
//! with the changed row when the test moves, calls GoToKey or closes (corpus-pr3164:"LT CR Control Row Tests").
//!
//! The one owner of that question. Entry points: `row_before_trigger`, `hold_changed_row`, `move_on_changed_row`,
//! `go_to_key_on_changed_row`, `close_on_changed_row`, `changed_row_step`.

use super::state::client_arrival::LastRow;
use super::*;
use crate::globaltriggers::GlobalOp;
use al_builtins::assumptions::{Assumption, HitBits, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

mod frozen_page;

/// The page trigger that a save of the row runs.
const MODIFY: &str = "onmodifyrecord";

/// The page's row as a control trigger found it.
pub(super) struct RowBefore {
    fields: Vec<Value>,
    /// Per field the count of content edits of its Blob: the snapshot shares the Blob with Rec, and a Modify in the trigger
    /// takes the written mark away again.
    blob_edits: Vec<Option<u32>>,
    /// The page's count of CurrPage.SaveRecord calls.
    saves_asked: u32,
    /// The watch of the trigger this one runs in.
    outer: TriggerRow,
}

/// Watches the page's Rec while a control trigger runs.
#[derive(Default)]
pub(crate) struct TriggerRow {
    rec: Option<std::rc::Weak<RefCell<RecordState>>>,
    modified: bool,
}

impl TriggerRow {
    /// `rec` stored its row with a Modify.
    pub(crate) fn note_modify(&mut self, rec: &Rec) {
        if self.rec.as_ref().is_some_and(|r| r.as_ptr() == Rc::as_ptr(rec)) {
            self.modified = true;
        }
    }
}

/// What the page does with the changed row when it leaves it or closes on it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Rule {
    /// ModifyAllowed = true: it saves the row again (P01_DD_Modify_Next, P01_DD_Assign_Close).
    Saves,
    /// ModifyAllowed and InsertAllowed = false: a move drops the change, Close on the row records SaveAbort (Q09_Modify_Close).
    RecordsAtClose,
    /// ModifyAllowed = false alone: a move is refused, Close raises (Q06_Modify_Next_Close, Q06_Modify_Close).
    Refuses,
    /// The trigger left nothing to save (CurrPage.SaveRecord, Rec.Delete): First on the first row of a list still shows the
    /// row, every other step is main's (I_L01_SR_First, I_L01_MR_First, I_L01_AssignDelete_First).
    Shows,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Phase {
    /// The page stands on the changed row.
    Shown,
    /// The page's save of the row is under way.
    Saving,
    /// The page moved off the row of a [`Rule::RecordsAtClose`] page.
    Left,
    /// A move off the row was refused.
    MoveRefused,
    /// The test typed over the row of a [`Rule::RecordsAtClose`] page: Close drops the typed value and records SaveAbort
    /// (cells LX_Held_SV, CX_Held_SV, TX_Assign_SV, CX_Assign_SV).
    TypedOver,
}

/// The changed row the page holds after a control trigger.
#[derive(Debug, Clone)]
pub struct ChangedRow {
    fields: Vec<Value>,
    blob_edits: Vec<Option<u32>>,
    /// The stored row as the trigger ended: once other code changed it, main's read of the row stands.
    stored: Option<Vec<Value>>,
    rule: Rule,
    phase: Phase,
    /// An OnDrillDown left a change unstored on a list whose ModifyAllowed is false: a step nobody measured is refused.
    refuses_other_steps: bool,
    /// The trigger stored the row itself.
    is_stored: bool,
    /// On the frozen page (`frozen_page.rs`): the running trigger saved the row through CurrPage.
    page_saved: bool,
    /// On the frozen page: a CurrPage.Update waits for its read of the row.
    update_asked: bool,
    /// On the frozen page: the test turned the order to descending.
    turned: bool,
}

fn blob_edits(fields: &[Value]) -> Vec<Option<u32>> {
    fields
        .iter()
        .map(|v| match v {
            Value::Blob(b) => Some(b.borrow().content_edits),
            _ => None,
        })
        .collect()
}

/// The methods that only read the page.
fn reads_row(m: PageMethod) -> bool {
    use PageMethod::*;
    matches!(m, Value | Caption | AssertEquals | Visible | Editable | Enabled)
        // corpus-pr3177:"LT CRM Tests"/LR_Rd_GF, LR_Rd_VC, LR_Rd_GE, LR_Rd_FVC and the same on the other pages.
        || matches!(m, GetFilter | ValidationErrorCount | GetValidationError)
        || matches!(m, AsBoolean | AsDate | AsDateTime | AsDecimal | AsInteger | AsTime)
}

/// The moves, GoToKey, Close, the control triggers and the reads.
fn keeps_changed_row(m: PageMethod) -> bool {
    use PageMethod::*;
    reads_row(m)
        || matches!(
            m,
            First | Last | Next | Previous | GoToKey | Close | DrillDown | AssistEdit | Lookup
        )
        // `TestPage.Filter` alone does nothing: the call on it decides.
        || m == Filter
}

fn same_beside_blobs(a: &[Value], b: &[Value]) -> bool {
    a.len() == b.len()
        && a.iter().zip(b).all(|(x, y)| {
            matches!((x, y), (Value::Blob(_), Value::Blob(_)))
                || Session::same_values(std::slice::from_ref(x), std::slice::from_ref(y))
        })
}

impl Session {
    /// The row a control trigger is about to see; `None` on a page that stands on no stored row.
    pub(super) fn row_before_trigger(&mut self, st: &St) -> Option<RowBefore> {
        let on_row = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft
        };
        if !on_row || !self.has_source(st) {
            return None;
        }
        let rec = self.page_rec(st);
        let fields = rec.borrow().fields.to_vec();
        let watch = TriggerRow {
            rec: Some(Rc::downgrade(&rec)),
            modified: false,
        };
        Some(RowBefore {
            blob_edits: blob_edits(&fields),
            fields,
            saves_asked: st.borrow().saves_asked,
            outer: std::mem::replace(&mut self.pages.trigger_row, watch),
        })
    }

    /// Whether the trigger changed the row: a field differs, or the content of a Blob was written or loaded
    /// (corpus-pr3164:"LT CR Control Row Tests"/P07_Content_DD_Nothing_First, P07_BlobChanged_Modify_First).
    pub(super) fn trigger_changed_row(&self, st: &St, before: &RowBefore) -> bool {
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        !Self::same_but_unwritten_blobs(&rec.fields, &before.fields) || blob_edits(&rec.fields) != before.blob_edits
    }

    /// The page holds the row the trigger of `m` changed; true when it holds one
    /// (corpus-pr3164:"LT CR Control Row Tests"/P01_DD_Modify_First, P01_AE_Modify_First, P01_LU_Modify_First).
    pub(super) fn hold_changed_row(&mut self, st: &St, before: &mut RowBefore, m: PageMethod) -> Result<bool, Signal> {
        let watch = std::mem::replace(&mut self.pages.trigger_row, std::mem::take(&mut before.outer));
        if Self::holds_refused_row(st) {
            return self.trigger_ended_on_frozen_page(st, watch.modified, m);
        }
        let page_saved = st.borrow().saves_asked != before.saves_asked;
        let changed = self.trigger_changed_row(st, before);
        if !page_saved && !changed {
            return Ok(self.shown_changed_row(st)?.is_some());
        }
        let next = match changed {
            true => self.row_after_trigger(st, before, watch.modified, page_saved, m)?,
            false => None,
        };
        if next.is_none() {
            self.let_go_of_changed_row(st)?;
        }
        let held = next.is_some();
        st.borrow_mut().changed_row = next;
        Ok(held)
    }

    /// The row a trigger left, on a page of the cells: assigned with its stored row as it was, or stored by one Modify of Rec
    /// itself (`own_modify`). A list that saves its temporary rows holds the row whoever stored it (I_L01_OtherAssign_Next,
    /// I_L01_OtherGet_Next), and shows it after `page_saved` or a Delete ([`Rule::Shows`]).
    fn row_after_trigger(
        &mut self,
        st: &St,
        before: &RowBefore,
        own_modify: bool,
        page_saved: bool,
        m: PageMethod,
    ) -> Result<Option<ChangedRow>, Signal> {
        let Some(rule) = self.changed_row_rule(st)? else {
            return Ok(None);
        };
        let rec = self.page_rec(st);
        let fields = rec.borrow().fields.to_vec();
        let table = self.table(&rec)?;
        if !Self::same_key(&table.primary_key(&before.fields), &table.primary_key(&fields)) {
            return Ok(None);
        }
        let stored = self.stored_row(&rec)?;
        let is_stored = (stored.as_ref()).is_some_and(|row| Self::same_but_unwritten_blobs(&fields, row));
        let as_read = (stored.as_ref()).is_some_and(|row| same_beside_blobs(&before.fields, row));
        let any_writer = rule == Rule::Saves && rec.borrow().temporary && self.is_list_page(st);
        let rule = if any_writer && (page_saved && is_stored || !page_saved && stored.is_none()) {
            Rule::Shows
        } else if !page_saved && stored.is_some() && (any_writer || own_modify && is_stored || !own_modify && as_read) {
            rule
        } else {
            return Ok(None);
        };
        let denied = matches!(rule, Rule::RecordsAtClose | Rule::Refuses);
        // A List that records at Close and whose OnAfterGetRecord has code: the cells have a stored row of a temporary table
        // (corpus-pr3253:"LT FZU Tests"/X_cM_N). Of an assigned row and of a database row BC runs the trigger at another time
        // than the page does here (X_cA_N, Y_cM_N): main's path.
        if rule == Rule::RecordsAtClose
            && self.is_list_page(st)
            && !self.get_record_runs_no_code(st)
            && !(is_stored && rec.borrow().temporary)
        {
            return Ok(None);
        }
        Ok(Some(ChangedRow {
            blob_edits: blob_edits(&fields),
            fields,
            stored,
            rule,
            phase: Phase::Shown,
            refuses_other_steps: m == PageMethod::DrillDown && denied && !is_stored && self.is_list(st),
            is_stored,
            page_saved: false,
            update_asked: false,
            turned: false,
        }))
    }

    /// Whether a read of the page's own rows shows the held row too: the rows of the page took the stored change
    /// (`row_stored_as_shown`), and the page only records at Close (Y61ModifyDeniedSave.al:164
    /// G617a_Temp_NotEditable_DrillDownModify_ThenFirst `first shown` = `A/9`). The step then needs no assumption.
    fn rows_show_held(&self, st: &St, held: &ChangedRow) -> Result<bool, Signal> {
        let key = self.row_key(&self.page_rec(st))?;
        let s = st.borrow();
        Ok(held.is_stored
            && held.rule == Rule::RecordsAtClose
            && (s.window.iter())
                .find(|w| Self::same_key(&w.key, &key))
                .is_some_and(|w| Self::same_values(&w.shown, &held.fields)))
    }

    /// Whether the page's second save of a row the trigger stored runs no AL code: it then writes the same values again, and
    /// closing without it gives the same result.
    fn second_save_runs_no_code(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let names = ["onbeforemodify", "onmodify", "onaftermodify"];
        if self.declares_record_trigger(st, &names)
            || names.iter().any(|n| !self.ext_triggers(&table, n).is_empty())
            || self.ext_declares(st, &[MODIFY])
        {
            return Ok(false);
        }
        let temporary = rec.borrow().temporary;
        Ok(!self.listened(&table, "onbeforemodifyevent", None)?
            && !self.listened(&table, "onaftermodifyevent", None)?
            && (temporary || !self.global_enabled(&table, GlobalOp::Modify)?))
    }

    /// Whether the page has a row where `how` goes: among the rows it has read, else in its view.
    fn row_that_way(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let up = matches!(how, PageMethod::First | PageMethod::Previous);
        let read = {
            let s = st.borrow();
            let at = s.window.iter().position(|w| Self::same_key(&w.key, &key));
            at.is_some_and(|at| if up { at > 0 } else { at + 1 < s.window.len() })
        };
        Ok(read
            || match up {
                true => self.has_row_before(&rec)?,
                false => self.has_row_after(&rec)?,
            })
    }

    /// The pages of the cells: a List or Card the test opened, whose own row triggers are OnAfterGetRecord and, where the
    /// cells have it, OnModifyRecord, without a subscriber to its triggers, and no refresh asked. Every other page keeps
    /// main's answer.
    fn changed_row_rule(&self, st: &St) -> Result<Option<Rule>, Signal> {
        let object = st.borrow().object as usize;
        const EVENTS: [&str; 5] = [
            "onaftergetrecordevent",
            "onaftergetcurrrecordevent",
            "onmodifyrecordevent",
            "onqueryclosepageevent",
            "onclosepageevent",
        ];
        if !Self::settled_on_test_page(st) || EVENTS.iter().any(|e| self.engine.events.is_subscribed(object, e)) {
            return Ok(None);
        }
        let list = match self.page_type(st) {
            Some(al_ir::PageType::List) => true,
            Some(al_ir::PageType::Card) => false,
            _ => return Ok(None),
        };
        let engine = self.engine();
        let editable = match effective_prop(&engine, object, "Editable")? {
            None => true,
            Some(v) if v.eq_ignore_ascii_case("true") => true,
            Some(v) if v.eq_ignore_ascii_case("false") => false,
            Some(_) => return Ok(None),
        };
        // A page without modify asks InsertAllowed alone what to do, whatever Editable and DeleteAllowed say: lists LEmXD and NmXD,
        // cards CEmXD and CNmXD record; lists LEmIX and NmIX, cards CEmIX and CNmIX refuse.
        let rule = if !flag_denied(&engine, object, "ModifyAllowed")? {
            Rule::Saves
        } else if !flag_denied(&engine, object, "InsertAllowed")? {
            Rule::Refuses
        } else {
            Rule::RecordsAtClose
        };
        // Opened for edit (B0E, B2E) and a List with a part (B6): cells of pages that refuse the save only. A Card with a part:
        // corpus-pr3198:"LT CRN Tests"/PSN_Edge_Prev, PXN_Edge_Next.
        let plain = st.borrow().mode == PageMode::View
            && (st.borrow().parts.is_empty() && st.borrow().hidden_parts.is_empty()
                || !list && self.has_one_unlinked_list_part(st));
        let placed = if rule == Rule::Refuses {
            self.freeze_measured(st)
        } else {
            plain
        };
        let measured = placed && self.triggers_measured(st, rule, list, editable);
        Ok(measured.then_some(rule))
    }

    /// The page as the test opened it, with nothing pending of its own; a refused move drops what is typed after it.
    fn settled_on_test_page(st: &St) -> bool {
        let refused = Self::holds_refused_row(st);
        let s = st.borrow();
        s.opened_by_test
            && !s.modal
            && !s.caught_by_trap
            && matches!(s.mode, PageMode::View | PageMode::Edit)
            && s.host.is_none()
            && (refused || !s.dirty && !s.save_aborted)
            && !s.stale
            && !s.refresh.asked()
            && matches!(s.open_editable, state::OpenEditable::Unset)
            && !s.editable_set_after_open
    }

    /// Whether an action stored the row of a temporary table with a Blob as the page shows it, on a List with Editable = false
    /// and no OnModifyRecord code: the page then has nothing to save (cells H7_B3_XM_Close, H7_B3_XM_Next). The caller asks
    /// only for a page that allows modify.
    pub(super) fn action_stored_blob_row(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let measured = st.borrow().running_action.is_some()
            && rec.borrow().temporary
            && rec.borrow().fields.iter().any(|v| matches!(v, Value::Blob(_)))
            && self.is_list_page(st)
            && flag_denied(&self.engine(), object, "Editable")?
            && !self.declares(st, MODIFY)
            && !self.ext_declares(st, &[MODIFY])
            && !self.engine.events.is_subscribed(object, "onmodifyrecordevent")
            // With no AL code in the second save the result is the same without this rule.
            && !self.second_save_runs_no_code(st)?;
        if !measured || !self.row_stored_as_shown(st, rec, true)? {
            return Ok(false);
        }
        assume(Assumption::PageKeepsRowOfControlTrigger);
        Ok(true)
    }

    /// Whether the cells have the triggers of the page and of its extensions.
    fn triggers_measured(&self, st: &St, rule: Rule, list: bool, editable: bool) -> bool {
        const WALKS: [&str; 2] = ["onfindrecord", "onnextrecord"];
        if WALKS.iter().any(|t| self.declares(st, t)) || self.ext_declares(st, &WALKS) {
            return false;
        }
        // OnQueryClosePage changes no answer of a Card, nor of a List that refuses the save
        // (corpus-pr3198:"LT CRN Tests"/CS_Last_NextEnd, CX_Last_NextEnd, LR_GR3_Close).
        // OnAfterGetCurrRecord: cards GSN, GRN and GXN.
        if list
            && (self.declares(st, "onaftergetcurrrecord")
                || rule != Rule::Refuses && self.declares(st, "onqueryclosepage"))
        {
            return false;
        }
        let read_only_list = list && !editable;
        // Extension triggers L02, L03, L05, L06, C02, C03, C05 and C06.
        if rule == Rule::Saves {
            return !self.declares(st, MODIFY);
        }
        // OnAfterGetCurrRecord of an extension: cards ERN and EXN.
        if self.ext_declares(st, &["onqueryclosepage", "onclosepage"])
            || list && self.ext_declares(st, &["onaftergetcurrrecord"])
        {
            return false;
        }
        // OnModifyRecord of the page: Q15 records, H7_B5 refuses. Of an extension: H2_L10 refuses. Either one on a Card that
        // refuses, without parts, over temporary rows, with OpenView: corpus-pr3224:"LT FZP Tests"/PageModifyRecord_SaveRecord_Next.
        let card = || {
            !list
                && rule == Rule::Refuses
                && st.borrow().mode == PageMode::View
                && st.borrow().parts.is_empty()
                && st.borrow().hidden_parts.is_empty()
                && self.page_rec(st).borrow().temporary
        };
        match (self.declares(st, MODIFY), self.ext_declares(st, &[MODIFY])) {
            (false, false) => true,
            (true, false) => read_only_list || card(),
            (false, true) => rule == Rule::Refuses && (read_only_list || card()),
            (true, true) => false,
        }
    }

    /// Whether the control trigger of `m` runs on the row a GoToKey just read: a page of the cells whose OnAfterGetRecord is
    /// empty, so that a second read of the row BC may do shows nothing (cells EL_K2_*, H5_L07_View_Close, H5_L09_DeniedFilter_Next).
    /// With code in the trigger BC runs it again first (GS_K2_DD_Next): not built.
    pub(super) fn runs_after_go_to_key(&mut self, st: &St, m: PageMethod) -> Result<bool, Signal> {
        if !matches!(m, PageMethod::DrillDown | PageMethod::AssistEdit | PageMethod::Lookup)
            || self.changed_row_rule(st)?.is_none()
        {
            return Ok(false);
        }
        let empty = self.get_record_runs_no_code(st);
        let rec = self.page_rec(st);
        let as_read = self
            .stored_row(&rec)?
            .is_some_and(|row| Self::same_but_unwritten_blobs(&rec.borrow().fields, &row));
        if empty && as_read {
            assume(Assumption::PageKeepsRowOfControlTrigger);
        }
        Ok(empty && as_read)
    }

    /// Whether no extension of the page has an OnAfterGetRecord and the page's own, if any, has no code statement.
    fn get_record_runs_no_code(&self, st: &St) -> bool {
        const GET: &str = "onaftergetrecord";
        if self.ext_declares(st, &[GET]) {
            return false;
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        (page_of(&engine, st).triggers.iter())
            .filter(|(n, _)| n == GET)
            .all(|(_, r)| pinned_shape::code_stmts(&engine.program, object, *r).is_empty())
    }

    /// The changed row while the page still stands on it and nothing but the trigger changed it, on the page or in the table.
    fn shown_changed_row(&mut self, st: &St) -> Result<Option<ChangedRow>, Signal> {
        let held = st.borrow().changed_row.clone();
        let Some(held) = held.filter(|h| h.phase == Phase::Shown) else {
            return Ok(None);
        };
        let rec = self.page_rec(st);
        let untouched = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty && !s.stale && !s.refresh.asked()
        } && same_beside_blobs(&rec.borrow().fields, &held.fields)
            && blob_edits(&rec.borrow().fields) == held.blob_edits;
        if untouched {
            let now = self.stored_row(&rec)?;
            let as_left = match (&now, &held.stored) {
                (Some(now), Some(then)) => Self::same_but_unwritten_blobs(now, then),
                (now, then) => now.is_none() && then.is_none(),
            };
            if as_left {
                return Ok(Some(held));
            }
        }
        self.let_go_of_changed_row(st)?;
        Ok(None)
    }

    /// A step the cells do not have: the page goes on as it does without a held row.
    fn let_go_of_changed_row(&mut self, st: &St) -> Result<(), Signal> {
        let held = st.borrow_mut().changed_row.take();
        if held.is_some_and(|h| h.phase == Phase::Shown && h.refuses_other_steps) {
            return unsupported(modify_denied::DRILL_DOWN_UNSAVED);
        }
        Ok(())
    }

    /// Every method of a TestPage or its controls passes here: only moves, GoToKey, Close, a control trigger and reads leave the
    /// changed row held. `Some`: the page refused the step, which does not run.
    pub(super) fn changed_row_step(
        &mut self,
        recv: Option<&Value>,
        op: PageOp,
        args: &[Value],
    ) -> Result<Option<Value>, Signal> {
        let (st, declared) = match recv {
            Some(Value::TestPage(st)) if op.recv() == PageRecv::TestPage => (st_of(st).clone(), false),
            Some(Value::TestControl(c)) => {
                let c = control_of(c);
                (c.page.clone(), matches!(c.target, state::ControlTarget::Control(_)))
            }
            _ => return Ok(None),
        };
        // Last asks how the page came to its row; a move that finds one notes it after it ran, a Next from the changed row that finds none leaves it
        // (corpus-pr3198:"LT CRN Tests"/CRN_Last_NextEnd, CSN_OpenLast_Next).
        let next_from_held = op.method() == PageMethod::Next && st.borrow().changed_row.is_some();
        if !reads_row(op.method())
            && !next_from_held
            && !matches!(
                op.method(),
                PageMethod::Last
                    | PageMethod::Filter
                    | PageMethod::DrillDown
                    | PageMethod::AssistEdit
                    | PageMethod::Lookup
            )
        {
            st.borrow_mut().client_arrival.last_row = LastRow::Other;
        }
        self.step_after_frozen_list_read(&st, op, declared)?;
        if Self::holds_refused_row(&st) {
            return self.step_on_frozen_page(&st, op, recv, args);
        }
        // An action of the page (its code does not run) and SetFilter (the filter is not set): cells H6_L09_Held_Action, CR_Held_X,
        // CR_Held_FILX.
        let action = op == PageOp::TestActionInvoke && declared;
        if (action || op == PageOp::TestFilterSetFilter) && self.skips_on_changed_row(&st, action)? {
            assume(Assumption::PageKeepsRowOfControlTrigger);
            return Ok(Some(Value::Null));
        }
        if op.method() == PageMethod::SetValue && declared {
            let records = |h: &ChangedRow| h.rule == Rule::RecordsAtClose;
            if self.shown_changed_row(&st)?.as_ref().is_some_and(records) {
                Self::set_changed_row_phase(&st, Phase::TypedOver);
            }
        }
        let held = (st.borrow().changed_row.as_ref()).map(|h| (h.phase, h.refuses_other_steps));
        match held {
            // Typing again, reads and Close stay with the typed row; any other step is main's.
            Some((Phase::TypedOver, _)) => {
                if !reads_row(op.method()) && !matches!(op.method(), PageMethod::SetValue | PageMethod::Close) {
                    st.borrow_mut().changed_row = None;
                }
            }
            Some((Phase::Shown, _)) if !keeps_changed_row(op.method()) => self.let_go_of_changed_row(&st)?,
            // The cells end with reads and Close after the move that dropped an unstored change
            // (corpus-pr3164:"LT CR Control Row Tests"/Q09_Assign_Next_Close).
            Some((Phase::Left, true))
                if !matches!(op.method(), PageMethod::Close | PageMethod::GoToKey) && !reads_row(op.method()) =>
            {
                return unsupported(modify_denied::DRILL_DOWN_UNSAVED);
            }
            _ => {}
        }
        Ok(None)
    }

    /// The frozen page: it refused a move off its changed row. A second change of the row, a filter, a sort or a
    /// CurrPage.SaveRecord does not end this (corpus-pr3224:"LT CRN Tests"/LR_DM_Close, LR_DU_Close, CR_AU_Close,
    /// LR_ASC_Next); the read an Update asks for (`frozen_page.rs`) and the next open of the page do
    /// ([`Self::forget_changed_row`]).
    pub(super) fn holds_refused_row(st: &St) -> bool {
        matches!(&st.borrow().changed_row, Some(h) if h.phase == Phase::MoveRefused)
    }

    /// What a step answers on a page that holds its row after a refused move: the row stays, nothing is read, stored or run
    /// (corpus-pr3198:"LT CRN Tests"/CRN_GR3_Next, CRN_GK1_Next, CRN_FF2_Next, CRN_FN3_Next, CRN_VIEW_Next, CRN_ACT_Next,
    /// CRN_FL23_Next, GRN_Ref_Ok, GRN_Ref_New, GRN_Ref_Key). `None`: the step runs on the held row (reads, SetValue, Expand,
    /// Cancel, the control triggers, Close; Edit, and View of a List, where BC crashes).
    fn step_on_refused_row(
        &mut self,
        st: &St,
        op: PageOp,
        recv: Option<&Value>,
        args: &[Value],
    ) -> Result<Option<Value>, Signal> {
        use PageMethod::{
            Ascending, FindFirstField, FindNextField, FindPreviousField, First, GoToKey, GoToRecord, Invoke, Last, New,
            Next, Previous, SetCurrentKey, SetFilter,
        };
        use state::ControlTarget;
        let target = match recv {
            Some(Value::TestControl(c)) => Some(control_of(c).target.clone()),
            _ => None,
        };
        let answer = match (target, op.method()) {
            (None, m @ (First | Last | Next | Previous)) => self.refused_move_answer(st, m)?,
            (None, GoToKey) => self.held_row_found(self.is_held_key(st, args)?)?,
            (None, GoToRecord) => {
                let Some(Value::Record(r)) = args.first() else {
                    return Ok(None);
                };
                let key = self.table(r)?.primary_key(&r.borrow().fields);
                crate::records::handed_back::note_read(r);
                self.held_row_found(self.is_held_key(st, &key)?)?
            }
            (None, FindFirstField) => match self.shown_row_matches(st, args)? {
                Some(found) => self.held_row_found(found)?,
                None => return Ok(None),
            },
            // Without an error when the result is not used (CRN_FN3U_Mid_Close, CRN_FP1U_Mid_Close).
            (None, FindNextField | FindPreviousField) => Value::Boolean(false),
            (None, New)
            | (Some(ControlTarget::Filter), SetFilter | SetCurrentKey)
            | (Some(ControlTarget::Control(_)), Invoke) => Value::Null,
            // Only the property changes, and it is what the call answers: nothing is read and the page does not move.
            (Some(ControlTarget::Filter), Ascending) if args.len() == 1 => {
                let up = ops::truthy(&args[0])?;
                self.page_rec(st).borrow_mut().ascending = up;
                if let Some(h) = st.borrow_mut().changed_row.as_mut() {
                    h.turned = !up;
                }
                Value::Boolean(up)
            }
            (Some(ControlTarget::BuiltIn(name)), Invoke) => match name.as_str() {
                "OK" => Value::Null,
                "View" if !self.is_list_page(st) => Value::Null,
                // BC crashes here; main refuses the step after a change that the drill-down did not store.
                "Edit" | "View" if (st.borrow().changed_row.as_ref()).is_some_and(|h| h.refuses_other_steps) => {
                    return unsupported(modify_denied::DRILL_DOWN_UNSAVED);
                }
                _ => return Ok(None),
            },
            _ => return Ok(None),
        };
        assume(Assumption::PageKeepsRowOfControlTrigger);
        Ok(Some(answer))
    }

    fn is_held_key(&self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        Ok(Self::same_key(&self.row_key(&self.page_rec(st))?, key))
    }

    /// The answer of a search that looks at the held row alone; a miss whose answer is not used raises, as
    /// `save_abort_swallowed` has it (H6_L09_Refused_KeyOther, LR_Mid_K2, CR_Mid_K2, CR_Mid_K3).
    fn held_row_found(&self, found: bool) -> Result<Value, Signal> {
        match found || self.pages.result_used {
            true => Ok(Value::Boolean(found)),
            false => Err(error_code("The row does not exist on the TestPage.", "TestRowNotFound")),
        }
    }

    /// Whether First or Last finds no other row on a Card that holds a changed row: its one ListPart without a link then reads
    /// nothing (corpus-pr3198:"LT CRN Tests"/PSN_Edge_First, PRN_Edge_LastNN, PXN_Edge_First).
    pub(super) fn held_row_keeps_part(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        if !matches!(how, PageMethod::First | PageMethod::Last)
            || st.borrow().changed_row.is_none()
            || self.is_list_page(st)
            || !self.has_one_unlinked_list_part(st)
        {
            return Ok(false);
        }
        let kept = self.shown_changed_row(st)?.is_some()
            && !(how == PageMethod::Last && Self::route_not_measured(st, &self.page_rec(st)))
            && !self.row_that_way(st, how)?;
        if kept {
            assume(Assumption::PageKeepsRowOfControlTrigger);
        }
        Ok(kept)
    }

    /// Whether no cell has the way the page came to its last row: a call other than a move, or the open of a page over a
    /// database table.
    fn route_not_measured(st: &St, rec: &Rec) -> bool {
        match st.borrow().client_arrival.last_row {
            LastRow::Other => true,
            LastRow::ByOpen => !rec.borrow().temporary,
            LastRow::ByLast | LastRow::ByStep => false,
        }
    }

    /// The part of the cells: one visible ListPart without SubPageLink.
    fn has_one_unlinked_list_part(&self, st: &St) -> bool {
        let s = st.borrow();
        matches!(s.parts.as_slice(), [(idx, part)] if s.hidden_parts.is_empty() && self.unlinked_list_part(st, *idx, part))
    }

    /// The save an action (`action`) or SetFilter asks for on a page that holds a changed row; true: the page skips the step.
    /// A page that saves stores the row first (cells LS_Held_X, LS_Held_FIL, CS_Held_X, CS_Held_FILX). A page that records at
    /// Close records at the action and skips it, its Close then records nothing (LX_Held_X, CX_Held_NOP); SetFilter runs there
    /// (LX_Held_FILX). A row the trigger only assigned does the same (TS_Assign_X, CS_Assign_FILX, TX_Assign_X, CX_Assign_X);
    /// SetFilter drops it on a page that records (TX_Assign_FILX, CX_Assign_FIL).
    fn skips_on_changed_row(&mut self, st: &St, action: bool) -> Result<bool, Signal> {
        let Some(held) = self.shown_changed_row(st)? else {
            return Ok(false);
        };
        match held.rule {
            Rule::Refuses => {
                self.refuse_move(st)?;
                return Ok(true);
            }
            Rule::RecordsAtClose if action => {
                self.hold_error(save_abort())?;
                st.borrow_mut().changed_row = None;
                return Ok(true);
            }
            Rule::RecordsAtClose if held.refuses_other_steps => {
                assume(Assumption::PageKeepsRowOfControlTrigger);
                st.borrow_mut().changed_row = None;
            }
            Rule::Saves if !held.is_stored || !self.second_save_runs_no_code(st)? => {
                assume(Assumption::PageKeepsRowOfControlTrigger);
                Self::save_changed_row_now(st);
                self.save_row(st)?;
            }
            Rule::Saves | Rule::RecordsAtClose | Rule::Shows => {}
        }
        Ok(false)
    }

    /// What a move answers on a page that refuses to save its changed row, at the refusal and after it: Last Yes, but No on a card
    /// that Last() brought to the row (corpus-pr3198:"LT CRN Tests"/CRN_Last_NextEnd, BRN_Last_NextEnd); First Yes on a card
    /// (CR_Mid_First) and on the first row of a list, else No (LR_Mid_First, LNmID_M_MidRefused_First); Next and Previous No.
    fn refused_move_answer(&self, st: &St, how: PageMethod) -> Result<Value, Signal> {
        Ok(Value::Boolean(match how {
            PageMethod::Last => self.is_list_page(st) || st.borrow().client_arrival.last_row != LastRow::ByLast,
            PageMethod::First => !self.is_list_page(st) || self.on_first_list_row(st)?,
            _ => false,
        }))
    }

    /// Whether a read of a row runs no AL code of the page or of an extension.
    fn reads_run_no_code(&self, st: &St) -> bool {
        const READS: [&str; 2] = ["onaftergetrecord", "onaftergetcurrrecord"];
        !READS.iter().any(|t| self.declares(st, t)) && !self.ext_declares(st, &READS)
    }

    /// Whether the page is a List that stands on its first row.
    fn on_first_list_row(&self, st: &St) -> Result<bool, Signal> {
        let key = self.row_key(&self.page_rec(st))?;
        let s = st.borrow();
        Ok(self.is_list_page(st)
            && s.window.from_start
            && s.window.first().is_some_and(|w| Self::same_key(&w.key, &key)))
    }

    fn set_changed_row_phase(st: &St, phase: Phase) {
        if let Some(h) = st.borrow_mut().changed_row.as_mut() {
            h.phase = phase;
        }
    }

    /// The step that follows saves the changed row: the table's OnModify runs again after a Rec.Modify of the trigger, and a
    /// value that was only assigned is stored (corpus-pr3164:"LT CR Control Row Tests"/P01_DD_Modify_Next, P01_DD_Assign_Next).
    fn save_changed_row_now(st: &St) {
        Self::set_changed_row_phase(st, Phase::Saving);
        st.borrow_mut().dirty = true;
    }

    /// Whether the save under way is the one of a changed row: it runs although the row is stored as shown.
    pub(super) fn takes_changed_row_save(&self, st: &St) -> bool {
        let mut s = st.borrow_mut();
        let saving = matches!(&s.changed_row, Some(h) if h.phase == Phase::Saving);
        if saving {
            s.changed_row = None;
        }
        saving
    }

    /// First, Last, Next and Previous on the changed row; `None`: the move goes on.
    /// First on the first row of a list stays, reads nothing and saves nothing (P01_DD_Modify_First, P02_NoGetRec_DD_Assign_First).
    pub(super) fn move_on_changed_row(&mut self, st: &St, how: PageMethod) -> Result<Option<Value>, Signal> {
        let Some(held) = self.shown_changed_row(st)? else {
            return Ok(None);
        };
        if how == PageMethod::First && self.on_first_list_row(st)? {
            if self.rows_show_held(st, &held)? {
                return Ok(None);
            }
            // A read of the row the trigger stored shows what the page holds.
            let stored_as_held = (held.stored.as_ref()).is_some_and(|row| Self::same_values(row, &held.fields));
            if !(stored_as_held && self.reads_run_no_code(st)) {
                assume(Assumption::PageKeepsRowOfControlTrigger);
            }
            return Ok(Some(Value::Boolean(true)));
        }
        if held.rule == Rule::Shows {
            st.borrow_mut().changed_row = None;
            return Ok(None);
        }
        // A move that finds no row that way asks for no save: the page stays and keeps the row, stored or only assigned, and
        // Close decides. Lists: cells LS_Edge_*, LX_Edge_*, LR_Edge_Prev, TS_Assign_*, TX_Assign_*, over a database table DS_*,
        // DR_*, DX_*. A card: Next and Previous where it records at Close (CX_Edge_Next, BX_Edge_Prev), and Last on the row that
        // Last() reached (corpus-pr3177:"LT CRM Tests"/CS_Edge_Last_LL, CR_Edge_Last_LL, CX_Edge_Last_LL). Its other moves go on as
        // if they left the row.
        let list = self.is_list_page(st);
        let stays = !self.row_that_way(st, how)?;
        let last_row = st.borrow().client_arrival.last_row;
        if stays && !list && how == PageMethod::Last && Self::route_not_measured(st, &self.page_rec(st)) {
            self.let_go_of_changed_row(st)?;
            return Ok(None);
        }
        let asks_no_save = list
            || match how {
                PageMethod::Last => last_row == LastRow::ByLast,
                PageMethod::First => false,
                _ => held.rule == Rule::RecordsAtClose,
            };
        if asks_no_save && stays {
            // No row is read, not even with code in OnAfterGetRecord (GS_Last, FS_Last). Last answers Yes on a list and No on a
            // card. A Next or Previous of a page opened with OpenView reads nothing without the held row either, and the Next of
            // a card then does not run OnAfterGetRecord.
            const CURRENT: &str = "onaftergetcurrrecord";
            let same_without = match how {
                PageMethod::Next if !list => !self.declares(st, CURRENT) && !self.ext_declares(st, &[CURRENT]),
                PageMethod::Next | PageMethod::Previous => self.reads_run_no_code(st),
                _ => false,
            };
            if !(same_without && st.borrow().mode == PageMode::View) {
                assume(Assumption::PageKeepsRowOfControlTrigger);
            }
            return Ok(Some(Value::Boolean(list && how == PageMethod::Last)));
        }
        if !list && held.rule == Rule::Saves && held.is_stored && self.second_save_runs_no_code(st)? {
            // A card reads the stored row at every move: nothing differs without the held row.
            st.borrow_mut().changed_row = None;
            return Ok(None);
        }
        // Without the held row a RecordsAtClose page moves on just the same, unless it refuses the drill-down.
        if held.rule != Rule::RecordsAtClose || held.refuses_other_steps {
            assume(Assumption::PageKeepsRowOfControlTrigger);
        }
        match held.rule {
            Rule::Saves => Self::save_changed_row_now(st),
            Rule::RecordsAtClose => Self::set_changed_row_phase(st, Phase::Left),
            Rule::Shows => {}
            Rule::Refuses => {
                self.refuse_move(st)?;
                return self.refused_move_answer(st, how).map(Some);
            }
        }
        Ok(None)
    }

    /// GoToKey while the page holds a changed row: the key of the row itself finds it without a read on the first row of a list
    /// (P01_DD_Assign_First, Q06_Modify_GoToKey_Close) and saves it first on another row (P01_DD_Modify_GoToKeySame). A card
    /// saves it before any key (H4_C01_M_Mid_KeyOther, H4_C01_M_Edge_KeyMissing).
    pub(super) fn go_to_key_on_changed_row(&mut self, st: &St, key: &mut [Value]) -> Result<Value, Signal> {
        self.refuse_key_after_dropped_value(st, key)?;
        let Some(held) = self.shown_changed_row(st)? else {
            let answer = self.page_go_to_key_captions(st, key)?;
            self.show_dropped_value(st);
            return Ok(answer);
        };
        let list = self.is_list_page(st);
        let own = Self::same_key(&self.row_key(&self.page_rec(st))?, key);
        let first = self.on_first_list_row(st)?;
        let shows = held.rule == Rule::Shows || self.rows_show_held(st, &held)?;
        if own && first && !shows {
            assume(Assumption::PageKeepsRowOfControlTrigger);
            return Ok(Value::Boolean(true));
        }
        // H6_L09_Held_KeyOther.
        if held.rule == Rule::Refuses {
            assume(Assumption::PageKeepsRowOfControlTrigger);
            self.refuse_move(st)?;
            return self.held_row_found(own);
        }
        if !list && held.is_stored && self.second_save_runs_no_code(st)? {
            st.borrow_mut().changed_row = None;
        } else if held.rule == Rule::Saves && (own || !list) {
            assume(Assumption::PageKeepsRowOfControlTrigger);
            Self::save_changed_row_now(st);
        } else if !(own && first && held.rule != Rule::Shows) {
            // Otherwise (`rows_show_held`) the row's own key answers from the rows of the page and the row stays held.
            self.let_go_of_changed_row(st)?;
        }
        self.page_go_to_key_captions(st, key)
    }

    /// After a move that dropped an assigned value only the key of its own row is measured (NmXX_S_NextBack).
    fn refuse_key_after_dropped_value(&self, st: &St, key: &[Value]) -> Result<(), Signal> {
        let left = st.borrow().changed_row.clone();
        let Some(left) = left.filter(|h| h.phase == Phase::Left && h.refuses_other_steps) else {
            return Ok(());
        };
        let table = self.table(&self.page_rec(st))?;
        match Self::same_key(&table.primary_key(&left.fields), key) {
            true => Ok(()),
            false => unsupported(modify_denied::DRILL_DOWN_UNSAVED),
        }
    }

    /// Back on its row a list shows the assigned value the move dropped (NmXX_S_NextBack: shown `changed`, stored `new1`).
    fn show_dropped_value(&self, st: &St) {
        let left = st.borrow().changed_row.clone();
        if let Some(left) = left.filter(|h| h.phase == Phase::Left && h.refuses_other_steps) {
            assume(Assumption::PageKeepsRowOfControlTrigger);
            self.page_rec(st).borrow_mut().fields = left.fields.into();
        }
    }

    /// The page refuses the save a move asks for: SaveAbort is the last error and the page stays.
    fn refuse_move(&mut self, st: &St) -> Result<(), Signal> {
        self.hold_error(save_abort())?;
        Self::set_changed_row_phase(st, Phase::MoveRefused);
        st.borrow_mut().save_aborted = true;
        Ok(())
    }

    /// The page closed: nothing of the changed row carries over to its next open (H1_B2_Refused_Next, NmXX_M_Reopen).
    pub(super) fn forget_changed_row(st: &St) {
        let mut s = st.borrow_mut();
        if s.changed_row.take().is_some_and(|h| h.phase == Phase::MoveRefused) {
            s.save_aborted = false;
            s.dirty = false;
        }
    }

    /// TestPage.Close while the page holds a changed row (see [`Rule`]).
    pub(super) fn close_on_changed_row(&mut self, st: &St) -> Result<Value, Signal> {
        if Self::holds_refused_row(st) {
            // A value typed after the refusal is dropped without an error (H6_L09_Refused_SetValue, CR_Refused_SV).
            assume(Assumption::PageKeepsRowOfControlTrigger);
            st.borrow_mut().dirty = false;
        }
        let typed_over = matches!(&st.borrow().changed_row, Some(h) if h.phase == Phase::TypedOver);
        if typed_over {
            assume(Assumption::PageKeepsRowOfControlTrigger);
            let mut s = st.borrow_mut();
            s.changed_row = None;
            s.dirty = false;
        }
        let records = match self.shown_changed_row(st)? {
            None if typed_over => true,
            Some(held) if held.rule == Rule::Saves && held.is_stored && self.second_save_runs_no_code(st)? => {
                st.borrow_mut().changed_row = None;
                false
            }
            Some(held) if held.rule == Rule::Shows => {
                st.borrow_mut().changed_row = None;
                false
            }
            // The page closes as it does without the held row; only the recorded error differs, and it carries the assumption.
            Some(held) if held.rule == Rule::RecordsAtClose => true,
            Some(held) => {
                assume(Assumption::PageKeepsRowOfControlTrigger);
                if held.rule == Rule::Refuses {
                    return Err(error_code("Page cannot be saved.", "TestWrapped"));
                }
                Self::save_changed_row_now(st);
                false
            }
            None => self.back_on_left_row(st)?,
        };
        let r = self.page_close(st)?;
        if records {
            self.hold_error(save_abort())?;
        }
        Ok(r)
    }

    /// Whether the page came back to the changed row it had left: its Close records the error again
    /// (corpus-pr3164:"LT CR Control Row Tests"/P07_Blob_DD_Modify_Next; an assigned value NmXX_S_NextBack). A card records
    /// nothing (CNmXX_M_NextBack).
    fn back_on_left_row(&mut self, st: &St) -> Result<bool, Signal> {
        let left = st.borrow().changed_row.clone().filter(|h| h.phase == Phase::Left);
        let Some(left) = left else { return Ok(false) };
        let on_row = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let now = rec.borrow().fields.to_vec();
        if !on_row || !Self::same_key(&table.primary_key(&now), &table.primary_key(&left.fields)) {
            return Ok(false);
        }
        Ok(self.is_list_page(st) && same_beside_blobs(&now, &left.fields))
    }

    /// The page's own OnClosePage at a close; after a refused move off a changed row it does not run, nor does OnQueryClosePage
    /// (corpus-pr3164:"LT CR Control Row Tests"/Q06_Modify_Next_Close, corpus-pr3198:"LT CRN Tests"/CR_NONE_Close).
    pub(super) fn own_close_trigger(&mut self, st: &St) -> Result<Option<Value>, Signal> {
        if Self::holds_refused_row(st) {
            return Ok(None);
        }
        self.page_trigger(st, "onclosepage", vec![])
    }
}

/// The error a page records without raising it. A test that reads the last error marks the assumption, no other test does.
fn save_abort() -> al_builtins::native::AlError {
    al_builtins::native::AlError {
        message: "Page cannot be saved.".into(),
        code: "SaveAbort".into(),
        read_hits: HitBits::EMPTY.with(Assumption::PageKeepsRowOfControlTrigger),
        ..Default::default()
    }
}

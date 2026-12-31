//! Whether the trigger of a control (OnDrillDown, OnAssistEdit, OnLookup) changed the row the page shows, and what the page does
//! with the changed row when the test moves, calls GoToKey or closes (corpus-pr3164:"LT CR Control Row Tests").
//!
//! The one owner of that question. Entry points: `row_before_trigger`, `hold_changed_row`, `move_on_changed_row`,
//! `go_to_key_on_changed_row`, `close_on_changed_row`, `changed_row_step`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// The page's row as a control trigger found it.
pub(super) struct RowBefore {
    fields: Vec<Value>,
    /// Per field the count of content edits of its Blob: the snapshot shares the Blob with Rec, and a Modify in the trigger
    /// takes the written mark away again.
    blob_edits: Vec<Option<u32>>,
}

/// What the page does with the changed row when it leaves it or closes on it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Rule {
    /// ModifyAllowed = true: it saves the row again (P01_DD_Modify_Next, P01_DD_Assign_Close).
    Saves,
    /// ModifyAllowed = false, Editable = false: a move drops the change, Close on the row records SaveAbort (Q09_Modify_Close).
    RecordsAtClose,
    /// ModifyAllowed = false on an editable page: a move is refused, Close raises (Q06_Modify_Next_Close, Q06_Modify_Close).
    Refuses,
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

/// The moves, GoToKey, Close, the control triggers and the reads.
fn keeps_changed_row(m: PageMethod) -> bool {
    use PageMethod::*;
    matches!(
        m,
        First | Last | Next | Previous | GoToKey | Close | DrillDown | AssistEdit | Lookup | Value | Caption
    ) || matches!(
        m,
        AsBoolean | AsDate | AsDateTime | AsDecimal | AsInteger | AsTime | AssertEquals | Visible | Editable | Enabled
    )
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
    pub(super) fn row_before_trigger(&self, st: &St) -> Option<RowBefore> {
        let on_row = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft
        };
        if !on_row || !self.has_source(st) {
            return None;
        }
        let fields = self.page_rec(st).borrow().fields.to_vec();
        Some(RowBefore {
            blob_edits: blob_edits(&fields),
            fields,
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
    pub(super) fn hold_changed_row(&mut self, st: &St, before: &RowBefore, m: PageMethod) -> Result<bool, Signal> {
        if !self.trigger_changed_row(st, before) {
            return Ok(self.shown_changed_row(st)?.is_some());
        }
        st.borrow_mut().changed_row = None;
        let Some(rule) = self.changed_row_rule(st)? else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let fields = rec.borrow().fields.to_vec();
        let table = self.table(&rec)?;
        if !Self::same_key(&table.primary_key(&before.fields), &table.primary_key(&fields)) {
            return Ok(false);
        }
        let stored = self.stored_row(&rec)?;
        if stored.is_none() {
            return Ok(false);
        }
        let is_stored = stored
            .as_ref()
            .is_some_and(|row| Self::same_but_unwritten_blobs(&fields, row));
        st.borrow_mut().changed_row = Some(ChangedRow {
            blob_edits: blob_edits(&fields),
            fields,
            stored,
            rule,
            phase: Phase::Shown,
            refuses_other_steps: m == PageMethod::DrillDown && rule != Rule::Saves && !is_stored,
        });
        Ok(true)
    }

    /// The pages of the cells: a List or Card the test opened with OpenView, without parts, whose only row trigger is
    /// OnAfterGetRecord, without OnQueryClosePage and without a subscriber to its triggers, and no refresh asked.
    /// Every other page keeps main's answer.
    fn changed_row_rule(&self, st: &St) -> Result<Option<Rule>, Signal> {
        let opened = {
            let s = st.borrow();
            s.opened_by_test
                && !s.modal
                && !s.caught_by_trap
                && s.mode == PageMode::View
                && s.host.is_none()
                && s.parts.is_empty()
                && s.hidden_parts.is_empty()
                && !s.dirty
                && !s.stale
                && !s.save_aborted
                && !s.refresh.asked()
                && matches!(s.open_editable, state::OpenEditable::Unset)
                && !s.editable_set_after_open
        };
        let object = st.borrow().object as usize;
        const EVENTS: [&str; 5] = [
            "onaftergetrecordevent",
            "onaftergetcurrrecordevent",
            "onmodifyrecordevent",
            "onqueryclosepageevent",
            "onclosepageevent",
        ];
        const TRIGGERS: [&str; 4] = [
            "onaftergetcurrrecord",
            "onfindrecord",
            "onnextrecord",
            "onqueryclosepage",
        ];
        if !opened
            || TRIGGERS.iter().any(|t| self.declares(st, t))
            || EVENTS.iter().any(|e| self.engine.events.is_subscribed(object, e))
        {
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
        let denied = flag_denied(&engine, object, "ModifyAllowed")?;
        let own_modify = self.declares(st, "onmodifyrecord");
        let blob = {
            let rec = self.page_rec(st);
            let rec = rec.borrow();
            rec.fields.iter().any(|v| matches!(v, Value::Blob(_)))
        };
        Ok(match (denied, editable, list, own_modify) {
            (false, true, _, false) => Some(Rule::Saves),
            // P08_Blob_Allowed_DD_Modify_First: measured over a table with a Blob only.
            (false, false, true, false) if blob => Some(Rule::Saves),
            (true, false, true, _) => Some(Rule::RecordsAtClose),
            (true, true, true, false) => Some(Rule::Refuses),
            _ => None,
        })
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
            if let (Some(now), Some(then)) = (&now, &held.stored)
                && Self::same_but_unwritten_blobs(now, then)
            {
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
    /// changed row held.
    pub(super) fn changed_row_step(&mut self, recv: Option<&Value>, op: PageOp) -> Result<(), Signal> {
        let st = match recv {
            Some(Value::TestPage(st)) if op.recv() == PageRecv::TestPage => st_of(st).clone(),
            Some(Value::TestControl(c)) => control_of(c).page.clone(),
            _ => return Ok(()),
        };
        if keeps_changed_row(op.method()) || !matches!(&st.borrow().changed_row, Some(h) if h.phase == Phase::Shown) {
            return Ok(());
        }
        self.let_go_of_changed_row(&st)
    }

    /// Whether the page is a List that stands on its first row.
    fn on_first_list_row(&self, st: &St) -> Result<bool, Signal> {
        let key = self.row_key(&self.page_rec(st))?;
        let s = st.borrow();
        Ok(self.page_type(st) == Some(&al_ir::PageType::List)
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
        assume(Assumption::PageKeepsRowOfControlTrigger);
        if how == PageMethod::First && self.on_first_list_row(st)? {
            return Ok(Some(Value::Boolean(true)));
        }
        match held.rule {
            Rule::Saves => Self::save_changed_row_now(st),
            Rule::RecordsAtClose => Self::set_changed_row_phase(st, Phase::Left),
            // Q06_Modify_Next_Close and Q06_Modify_FirstFromRow2_Close answer No, Q06_Modify_Last_Close answers Yes.
            Rule::Refuses => {
                self.hold_error(save_abort())?;
                Self::set_changed_row_phase(st, Phase::MoveRefused);
                st.borrow_mut().save_aborted = true;
                return Ok(Some(Value::Boolean(how == PageMethod::Last)));
            }
        }
        Ok(None)
    }

    /// GoToKey while the page holds a changed row: the key of the row itself finds it without a read on the first row of a list
    /// (P01_DD_Assign_First, Q06_Modify_GoToKey_Close), and saves it first on another row (P01_DD_Modify_GoToKeySame).
    pub(super) fn go_to_key_on_changed_row(&mut self, st: &St, key: &mut [Value]) -> Result<Value, Signal> {
        let refused = matches!(&st.borrow().changed_row, Some(h) if h.phase == Phase::MoveRefused);
        let held = self.shown_changed_row(st)?;
        if refused || held.is_some() {
            let own = Self::same_key(&self.row_key(&self.page_rec(st))?, key);
            let first = self.on_first_list_row(st)?;
            if own && (refused || first) {
                assume(Assumption::PageKeepsRowOfControlTrigger);
                return Ok(Value::Boolean(true));
            }
            match held {
                Some(h) if own && h.rule == Rule::Saves && self.page_type(st) == Some(&al_ir::PageType::List) => {
                    assume(Assumption::PageKeepsRowOfControlTrigger);
                    Self::save_changed_row_now(st);
                }
                Some(_) => self.let_go_of_changed_row(st)?,
                None => {}
            }
        }
        self.page_go_to_key_captions(st, key)
    }

    /// TestPage.Close while the page holds a changed row (see [`Rule`]).
    pub(super) fn close_on_changed_row(&mut self, st: &St) -> Result<Value, Signal> {
        let records = match self.shown_changed_row(st)? {
            Some(held) => {
                assume(Assumption::PageKeepsRowOfControlTrigger);
                match held.rule {
                    Rule::Saves => Self::save_changed_row_now(st),
                    Rule::RecordsAtClose => {}
                    Rule::Refuses => return Err(error_code("Page cannot be saved.", "TestWrapped")),
                }
                held.rule == Rule::RecordsAtClose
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
    /// (corpus-pr3164:"LT CR Control Row Tests"/P07_Blob_DD_Modify_Next). After a dropped value nobody measured it.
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
        if left.refuses_other_steps {
            return unsupported(modify_denied::DRILL_DOWN_UNSAVED);
        }
        let same = same_beside_blobs(&now, &left.fields);
        if same {
            assume(Assumption::PageKeepsRowOfControlTrigger);
        }
        Ok(same)
    }

    /// The page's own OnClosePage at a close; after a refused move off a changed row it does not run
    /// (corpus-pr3164:"LT CR Control Row Tests"/Q06_Modify_Next_Close, Q06_Modify_Last_Close).
    pub(super) fn own_close_trigger(&mut self, st: &St) -> Result<Option<Value>, Signal> {
        if matches!(&st.borrow().changed_row, Some(h) if h.phase == Phase::MoveRefused) {
            return Ok(None);
        }
        self.page_trigger(st, "onclosepage", vec![])
    }
}

fn save_abort() -> al_builtins::native::AlError {
    al_builtins::native::AlError {
        message: "Page cannot be saved.".into(),
        code: "SaveAbort".into(),
        ..Default::default()
    }
}

//! A row that page code changes on a page whose ModifyAllowed is false, other than through the client's own save
//! (corpus:"LT Y61 Modify Denied Save").
//!
//! A drill-down whose code changed the row on a list whose ModifyAllowed is false. Entry points:
//! `navigate_settled`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The refusal of a step that would meet the unsaved change of a drill-down.
pub(super) const DRILL_DOWN_UNSAVED: &str = "a drill-down that changed the row without storing it on a list whose ModifyAllowed is false (the save BC tries later is not built)";

impl Session {
    /// `TestField.DrillDown`, `AssistEdit` and `Lookup` ([`Self::control_navigate`]); after a DrillDown, on a list whose ModifyAllowed is false, what the drill-down's code did to the current row:
    /// - it stored the row itself (`Rec.Modify` in code): a later First shows the stored row and Next moves on
    ///   (Y61ModifyDeniedSave.al:164 G617a_Temp_NotEditable_DrillDownModify_ThenFirst `first shown` = `A/9`, `next shown` =
    ///   `B/1`, a non-editable list over a temporary table);
    /// - it changed the row without storing it: refused.
    ///
    /// What the pages of the cells do with the changed row at the next step is in `control_trigger_row.rs`.
    pub(super) fn navigate_settled(&mut self, st: &St, idx: usize, m: PageMethod) -> Result<Value, Signal> {
        let mut before = self.row_before_trigger(st);
        let r = self.control_navigate(st, idx, m)?;
        let held = match &mut before {
            Some(before) => self.hold_changed_row(st, before, m)?,
            None => false,
        };
        if m != PageMethod::DrillDown {
            return Ok(r);
        }
        let shape = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft && s.host.is_none()
        };
        if !shape
            || !self.is_list(st)
            || !self.has_source(st)
            || !flag_denied(&self.engine(), st.borrow().object as usize, "ModifyAllowed")?
        {
            return Ok(r);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let Some(at) = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return Ok(r);
        };
        if Self::same_values(&st.borrow().window[at].stored, &rec.borrow().fields)
            || self.row_stored_as_shown(st, &rec, false)?
        {
            return Ok(r);
        }
        if held {
            // Only the held row keeps the page from the refusal below, so no later step has to mark it.
            assume(Assumption::PageKeepsRowOfControlTrigger);
            return Ok(r);
        }
        // Only a Blob keeps the comparison above from answering: the trigger changed nothing and the stored row is the one read.
        let read = st.borrow().window[at].stored.clone();
        if before.is_some_and(|b| !self.trigger_changed_row(st, &b))
            && Self::same_but_unwritten_blobs(&rec.borrow().fields, &read)
            && self
                .stored_row(&rec)?
                .is_some_and(|stored| Self::same_but_unwritten_blobs(&stored, &read))
        {
            assume(Assumption::PageKeepsRowOfControlTrigger);
            return Ok(r);
        }
        unsupported(DRILL_DOWN_UNSAVED)
    }

    /// Whether the page's row is stored with exactly the values Rec holds (page code wrote it with Rec.Modify): then the client has
    /// nothing to save, and the row it holds becomes that one. `by_action`: an action stored it, and a Blob no stream wrote since is
    /// no difference (corpus-pr3164:"LT CR Control Row Tests"/P07_Blob_Action_Modify_First).
    pub(super) fn row_stored_as_shown(&mut self, st: &St, rec: &Rec, by_action: bool) -> Result<bool, Signal> {
        let fields = rec.borrow().fields.clone();
        let stored = self.stored_row(rec)?;
        if !stored.as_ref().is_some_and(|s| Self::same_values(s, &fields)) {
            if !(by_action && stored.is_some_and(|s| Self::same_but_unwritten_blobs(&fields, &s))) {
                return Ok(false);
            }
            assume(Assumption::PageKeepsRowOfControlTrigger);
        }
        st.borrow_mut().dirty = false;
        self.window_shows_row(st, rec)?;
        self.set_xrec_fields(st, fields.into_vec());
        Ok(true)
    }

    /// The row the page read for Rec becomes the values Rec holds.
    pub(super) fn window_shows_row(&self, st: &St, rec: &Rec) -> Result<(), Signal> {
        let key = self.row_key(rec)?;
        let mut s = st.borrow_mut();
        if let Some(row) = s.window.iter_mut().find(|w| Self::same_key(&w.key, &key)) {
            row.stored = rec.borrow().fields.to_vec();
            row.shown = row.stored.clone();
        }
        Ok(())
    }

    /// After a save the page refused with SaveAbort the page stays on its row: a Next answers No without a move or an error
    /// (corpus:"LT Y80 Modify Denied Tests" Y80_MD_List_Set_Next_Next); the other moves are not pinned from there.
    pub(super) fn move_after_refused_save(&mut self, st: &St, how: PageMethod) -> Result<Option<Value>, Signal> {
        // The first stop of every page move also answers a move on a list standing on its blank line (`gone_blank_line_move`).
        if let Some(answer) = self.gone_blank_line_move(st, how)? {
            return Ok(Some(Value::Boolean(answer)));
        }
        if !st.borrow().save_aborted {
            return Ok(None);
        }
        match how {
            PageMethod::Next => Ok(Some(Value::Boolean(false))),
            _ => unsupported(format!(
                "{how}() after a save the page refused with SaveAbort (not pinned)"
            )),
        }
    }
}

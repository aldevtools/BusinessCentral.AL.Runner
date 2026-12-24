//! A step of the test on a ConfirmationDialog saves nothing: a move, New(), a Find, GoToKey and a filter leave the row as it is
//! stored, and the edit is gone. Entry point: `save_left_row`, the save of the row every such step leaves.
//! `TestPage.Close()` saves nothing either (`saves_nothing_at_close`); Yes and No save the row (corpus PR 2507
//! YES_Dlg_N_C_OK_NONE_E, NO_Dlg_N_C_OK_NONE_E). Measured, not yet pinned: corpus PR 2633, BC 28.5.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The edit of a ConfirmationDialog that a step dropped: what the row and the controls showed.
#[derive(Debug)]
pub(super) struct DroppedEdit {
    fields: Vec<Value>,
    held: HeldEntries,
}

impl Session {
    pub(super) fn is_confirmation_dialog(&self, st: &St) -> bool {
        self.engine().object_facts[st.borrow().object as usize].page_type_lower() == "confirmationdialog"
    }

    /// Saves the row a step of the test leaves. A ConfirmationDialog shows its stored row again instead; the edit is returned for
    /// a Next or Previous that finds no row (`keep_dropped_edit`).
    pub(super) fn save_left_row(&mut self, st: &St) -> Result<Option<DroppedEdit>, Signal> {
        let edited = {
            let s = st.borrow();
            s.dirty && s.cursor == Cursor::Row && !s.draft
        };
        if !edited || !self.has_source(st) || !self.is_confirmation_dialog(st) {
            return self.save_row(st).map(|()| None);
        }
        assume(Assumption::OverlongEntryHeldForSave);
        let stored = self.page_xrec_fields(st);
        let rec = self.page_rec(st);
        let fields = std::mem::replace(&mut rec.borrow_mut().fields, stored.into()).into_vec();
        let mut s = st.borrow_mut();
        s.dirty = false;
        Ok(Some(DroppedEdit {
            fields,
            held: std::mem::take(&mut s.held_entries),
        }))
    }

    /// Next on the last row and Previous on the first answer No and keep the edit (corpus-pr2633: K_Last_Next, K_First_Prev).
    pub(super) fn keep_dropped_edit(&mut self, st: &St, edit: DroppedEdit) {
        self.page_rec(st).borrow_mut().fields = edit.fields.into();
        let mut s = st.borrow_mut();
        s.dirty = true;
        s.held_entries = edit.held;
    }
}

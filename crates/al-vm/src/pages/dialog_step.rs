//! A step of the test on a ConfirmationDialog saves nothing: a move, New(), a Find, GoToKey, a filter, a key and an order leave
//! the row as it is stored and insert no new row, and the edit is gone. Entry point: `save_left_row`, the save of the row every
//! such step leaves. `TestPage.Close()` saves nothing either (`saves_nothing_at_close`); Yes and No save the row (corpus PR 2507
//! YES_Dlg_N_C_OK_NONE_E, NO_Dlg_N_C_OK_NONE_E). Measured, not yet pinned: corpus-pr2633:"LT OVH Conf Tests", BC 28.5.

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

    /// Saves the row a step of the test leaves. A ConfirmationDialog shows its stored row again instead, or an untouched new line
    /// (V_New_Next, K_New_New); the edit is returned for a Next or Previous that finds no row (`keep_dropped_edit`).
    pub(super) fn save_left_row(&mut self, st: &St) -> Result<Option<DroppedEdit>, Signal> {
        if !self.dialog_drops_edit(st) {
            return self.save_row(st).map(|()| None);
        }
        assume(Assumption::OverlongEntryHeldForSave);
        let rec = self.page_rec(st);
        let fields = rec.borrow().fields.to_vec();
        if !st.borrow().draft {
            rec.borrow_mut().fields = self.page_xrec_fields(st).into();
        }
        let mut s = st.borrow_mut();
        s.dirty = false;
        Ok(Some(DroppedEdit {
            fields,
            held: std::mem::take(&mut s.held_entries),
        }))
    }

    /// Whether page `st` is a ConfirmationDialog whose row a save would write: a started new row, a changed value or a held entry.
    /// An entry equal to the stored value leaves nothing to drop: no page saves it (`save_row_outcome`).
    fn dialog_drops_edit(&self, st: &St) -> bool {
        let (edited, writes) = {
            let s = st.borrow();
            (
                s.dirty && s.cursor == Cursor::Row,
                s.draft || !s.held_entries.is_untouched(),
            )
        };
        edited
            && self.has_source(st)
            && self.is_confirmation_dialog(st)
            && (writes || !Self::same_values(&self.page_rec(st).borrow().fields, &self.page_xrec_fields(st)))
    }

    /// Next on the last row, Previous on the first and Previous on a new row answer No and keep the edit
    /// (corpus-pr2633:"LT OVH Conf Tests"/K_Last_Next, K_First_Prev, V_New_Prev).
    pub(super) fn keep_dropped_edit(&mut self, st: &St, edit: DroppedEdit) {
        self.page_rec(st).borrow_mut().fields = edit.fields.into();
        let mut s = st.borrow_mut();
        s.dirty = true;
        s.held_entries = edit.held;
    }
}

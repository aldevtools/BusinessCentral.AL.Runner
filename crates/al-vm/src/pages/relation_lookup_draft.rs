//! A TableRelation lookup from the new row of a List (assumption relation-lookup-close-list: corpus PR 2059,
//! CemLookupTests.al `ListFieldNewRow_*`; corpus PR 2114, CemLookupBarePageTests.al `ListFieldBareNewRow_*`; the rows of
//! `relation_lookup_cells.rs` with `draft`). The control's key was typed with SetValue and the row is not stored: a confirmed
//! pick goes into the draft row and stores nothing, so the stored rows stay as they were and the field shows the value
//! (`value=N1 ... (1 rows)`); the page stores the row when the List closes, with the value
//! (`I-listy  N1; Q-listy OK; C-listy;`). A Cancel in the handler stores the row, blank, before the lookup returns
//! (`value= | I-listy  ; | Y1=start Y9= (2 rows)`). Returns and Close() leave the draft as it was.
//! Owner of: the entry fact of a new row (`relation_new_row_typed`), the write into the draft (`relation_pick_into_draft`) and the
//! store at Cancel (`relation_cancel_stores_draft`). The close action, the write-back of an existing row and the errors are
//! `relation_lookup_close.rs`.

use super::relation_lookup_close::RelationClose;
use super::*;

impl Session {
    /// Whether `st`, the List the lookup starts from, stands on a new row whose key was typed and that is not stored, with no
    /// stored row of that key: the state every cell with `draft` measured (`List.New(); List."Code".SetValue('Y9');
    /// List.Ref.Lookup()`). A new row of another state (key untyped, key of a stored row, on another page) keeps the earlier path.
    pub(super) fn relation_new_row_typed(&mut self, st: &St) -> Result<bool, Signal> {
        let new_row = {
            let s = st.borrow();
            s.draft && !s.draft_stored && s.dirty && s.cursor == Cursor::NewLine && s.host.is_none()
        };
        if !new_row || !self.key_typed_since_draft_start(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        Ok(self.stored_row(&rec)?.is_none())
    }

    /// The confirmed `value` into the draft row of control `idx`, with no validation, no insert and no trigger (the control has
    /// none: `relation_origin`). `false` when the value is of another type than the control's field: the caller writes it as
    /// before (the cells have Code fields of one length).
    pub(super) fn relation_pick_into_draft(&mut self, st: &St, idx: usize, source: &RtType, value: Value) -> bool {
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return false;
        };
        if self.control_field(st, idx).is_none_or(|f| f.ty != *source) {
            return false;
        }
        self.page_rec(st).borrow_mut().fields[pos] = value;
        true
    }

    /// A Cancel the handler invoked on the lookup page of a new row stores the row before the lookup returns, with the field blank
    /// (corpus-pr2114:"CEM Lookup Bare Tests" `ListFieldBareNewRow_Lookup_Rows3HandlerCancel_NoError` `value= | I-listy  ; | Y1=start Y9= (2 rows)`).
    pub(super) fn relation_cancel_stores_draft(&mut self, st: &St, related: &St) -> Result<(), Signal> {
        let cancelled = {
            let r = related.borrow();
            r.relation_close == Some(RelationClose::Cancel) && r.relation_cell.is_some_and(|c| c.draft)
        };
        if cancelled && Self::pinned_origin(related).is_some() {
            self.save_row(st)?;
        }
        Ok(())
    }
}

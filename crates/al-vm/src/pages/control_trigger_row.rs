//! Whether the trigger of a control (OnDrillDown, OnAssistEdit, OnLookup) changed the row the page shows, and the row the page
//! holds from then on (corpus-pr3164:"LT CR Control Row Tests").
//!
//! The one owner of that question. Entry points: `row_before_trigger`, `trigger_changed_row`, `hold_changed_row`,
//! `first_on_changed_row`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The page's row as a control trigger found it.
pub(super) struct RowBefore {
    fields: Vec<Value>,
    /// Per field the count of content edits of its Blob: the snapshot shares the Blob with Rec, and a Modify in the trigger
    /// takes the written mark away again.
    blob_edits: Vec<Option<u32>>,
}

/// The changed row the page holds after a control trigger.
#[derive(Debug, Clone)]
pub struct ChangedRow {
    fields: Vec<Value>,
    /// The writes counted as the trigger ended: after another write main's read of the row stands.
    writes: (i64, u64),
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

    /// The page holds the row the trigger changed, so its rows show the change
    /// (corpus-pr3164:"LT CR Control Row Tests"/P01_DD_Modify_First, P01_AE_Modify_First, P01_LU_Modify_First).
    pub(super) fn hold_changed_row(&mut self, st: &St, before: &RowBefore) -> Result<(), Signal> {
        st.borrow_mut().changed_row = None;
        if !self.trigger_changed_row(st, before) || !self.changed_row_measured(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let fields = rec.borrow().fields.to_vec();
        if !Self::same_key(&table.primary_key(&before.fields), &table.primary_key(&fields)) {
            return Ok(());
        }
        let writes = self.write_mark();
        st.borrow_mut().changed_row = Some(ChangedRow { fields, writes });
        Ok(())
    }

    /// The pages of the cells: a List the test opened with OpenView, without parts, whose only row trigger is OnAfterGetRecord,
    /// without a subscriber to it, and no refresh asked. Every other page keeps the row it read.
    fn changed_row_measured(&self, st: &St) -> bool {
        let opened = {
            let s = st.borrow();
            s.opened_by_test
                && !s.modal
                && !s.caught_by_trap
                && s.mode == PageMode::View
                && s.host.is_none()
                && s.parts.is_empty()
                && !s.dirty
                && !s.stale
                && !s.refresh.asked()
        };
        let object = st.borrow().object as usize;
        opened
            && self.page_type(st) == Some(&al_ir::PageType::List)
            && self.declares(st, "onaftergetrecord")
            && !["onaftergetcurrrecord", "onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares(st, t))
            && !["onaftergetrecordevent", "onaftergetcurrrecordevent"]
                .iter()
                .any(|e| self.engine.events.is_subscribed(object, e))
    }

    /// First on the row a control trigger changed, the first row of the list: the page stays on it, reads nothing and shows the
    /// change (corpus-pr3164:"LT CR Control Row Tests"/P01_DD_Modify_First, P03_VarGetRec_DD_Modify_First, P04_Db_DD_Modify_First).
    /// Without OnAfterGetRecord the page reads the row again and shows a stored change that way.
    pub(super) fn first_on_changed_row(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        if how != PageMethod::First {
            return Ok(false);
        }
        let Some(held) = st.borrow().changed_row.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let untouched = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty && !s.stale && s.window.from_start
        } && self.write_mark() == held.writes
            && Self::same_but_unwritten_blobs(&rec.borrow().fields, &held.fields);
        if !untouched {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let on_first = st.borrow().window.first().is_some_and(|w| Self::same_key(&w.key, &key));
        if on_first {
            assume(Assumption::PageKeepsRowOfControlTrigger);
        }
        Ok(on_first)
    }
}

//! Which writers of a record's filters a cell reads back through `TestFilter.GetFilter`, for the page's filter reading
//! (`pages/filter_reading.rs`). Corpus PR 2058 at c322d074 writes them with SetRange and SetFilter (HandedFilterSources.al:213-:270),
//! a FieldRef whose RecordRef goes back with SetTable (:438-:453) and CopyFilters (:1592), on Boolean, Option, Enum and Integer
//! fields. SetView, Copy, SetRecFilter, SetSelectionFilter and CopyFilter have no such cell, on a Record or a RecordRef, on any
//! type (corpus:"LT K12 Page Run Filters"/Y7412_Run0_FilterGroup_View_Copies reads the rows a view and a copy show, not the
//! filter's text): a page that got one of their filters reads it as main does. The exception is the record handed to
//! `Page.Run`/`RunModal`: its filters on Boolean and Integer fields lose the note at the open (the writers measured:
//! corpus-pr2568:"LT SQX Handed Writer Tests", "LT SQY Trap Tests", corpus pull request 2568; `pages/oninit_view.rs`).
//! Entry points: `note_filter_writer` (Record and RecordRef methods), `note_selection_writer` (SetSelectionFilter); the
//! note itself is `FilterSet::note_unread_writer`.

use super::Rec;
use crate::Session;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;

impl Session {
    /// `method` ran on `rec`, a record variable or the record of a RecordRef: notes the filters it wrote without a cell.
    pub(crate) fn note_filter_writer(&self, method: RecordOp, rec: &Rec, args: &[Value]) {
        match method {
            RecordOp::Copy => rec.borrow_mut().filters.note_unread_writer(|_| true),
            // The view replaces the filters of the current group; the other groups stay.
            RecordOp::SetView => {
                let mut r = rec.borrow_mut();
                let group = r.filter_group;
                r.filters.note_unread_writer(|f| f.group == group);
            }
            RecordOp::SetRecFilter => {
                let Ok(table) = self.table(rec) else { return };
                let mut r = rec.borrow_mut();
                let (group, fields) = (r.filter_group, crate::recmeta::rec_filter_fields(&table, r.key));
                r.filters
                    .note_unread_writer(|f| f.group == group && fields.contains(&f.field));
            }
            RecordOp::CopyFilter => {
                if let [_, Value::Record(target), Value::Integer(to)] = args {
                    let mut t = target.borrow_mut();
                    let group = t.filter_group;
                    t.filters
                        .note_unread_writer(|f| f.field == *to as usize && f.group == group);
                }
            }
            _ => {}
        }
    }

    /// `Page.SetSelectionFilter(Rec)` ran: every filter `rec` holds now is the selection's.
    pub(crate) fn note_selection_writer(rec: &Rec) {
        rec.borrow_mut().filters.note_unread_writer(|_| true);
    }
}

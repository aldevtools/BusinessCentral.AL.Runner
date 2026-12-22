//! Which writers of a record's filters a cell reads back through `TestFilter.GetFilter`, for the page's filter reading
//! (`pages/filter_reading.rs`). Corpus PR 2058 at c322d074 writes them with SetRange and SetFilter (HandedFilterSources.al:213-:270),
//! a FieldRef whose RecordRef goes back with SetTable (:438-:453) and CopyFilters (:1592), on Boolean, Option, Enum and Integer
//! fields. SetView and Copy are measured on a Boolean field only (corpus:"LT K12 Page Run Filters"/Y7412_Run0_FilterGroup_View_Copies).
//! SetRecFilter, SetSelectionFilter and CopyFilter have no cell, on any type: which filter they leave for the TestPage to read
//! is not known, so a page that got one reads it as main does. Entry points: `note_filter_writer` (Record and RecordRef
//! methods), `note_selection_writer` (SetSelectionFilter); the note itself is `FilterSet::note_unread_writer`.

use super::Rec;
use crate::Session;
use al_builtins::filter::FieldFilter;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};

impl Session {
    /// `method` ran on `rec`, a record variable or the record of a RecordRef: notes the filters it wrote without a cell.
    pub(crate) fn note_filter_writer(&self, method: RecordOp, rec: &Rec, args: &[Value]) {
        match method {
            RecordOp::SetView | RecordOp::Copy => {
                let Ok(table) = self.table(rec) else { return };
                let boolean = |f: &FieldFilter| matches!(table.fields[f.field].ty, RtType::Boolean);
                rec.borrow_mut().filters.note_unread_writer(|f| !boolean(f));
            }
            RecordOp::SetRecFilter => {
                let Ok(table) = self.table(rec) else { return };
                let mut r = rec.borrow_mut();
                let (group, current) = (r.filter_group, table.keys.get(r.key));
                // The fields SetRecFilter filters: the primary key's and the current key's (recmeta.rs).
                let written = |f: &FieldFilter| {
                    f.group == group
                        && (table.keys[0].contains(&f.field) || current.is_some_and(|k| k.contains(&f.field)))
                };
                r.filters.note_unread_writer(written);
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

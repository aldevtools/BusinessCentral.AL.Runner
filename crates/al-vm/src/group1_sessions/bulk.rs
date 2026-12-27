//! The rows a `DeleteAll` or `ModifyAll` goes through one by one while a database event of `Global Triggers` runs for each
//! row, and the view the RecordRef of that event shows (corpus-pr2953:"LT G1M Event Set Tests",
//! tests/al-language/datatypes/record/filtergroup/G1mDatabaseEventSet.al; assumption
//! `group-one-filter-forms-other-variable`).
//!
//! - Every next row is read with the set the table has at that moment: a set that a subscriber replaces or takes back
//!   decides the rows after the current one (`SetReplaced_*`, `SetTakenBack*`, `*_ReadsSetPerRow`).
//! - The RecordRef shows the view of the statement's variable: its filters of every group, its marks, and for `DeleteAll` its
//!   key (`OwnGroupsKeyMarks_DeleteAll`, `DeleteAll_RecordRefOnWritersKey`), for `ModifyAll` the first key
//!   (`OwnGroupsMarks_ModifyAll`, `ModifyAll_RecordRefOnFirstKey`). A write of another variable inside the event shows its own
//!   view (`NestedDelete_DeleteAll`, `NestedDeleteOwnFilter_DeleteAll`; al-runner issue 12201).
//!
//! Two more rules of the same events, for the write of one row:
//! - The RecordRef of `Delete` and `Rename`, a copy, shows a group 2 filter that a subscriber gives the writing variable, the
//!   setter of the set (`Group2AddedOnHolder_ModifyDelete`, `Group2AddedOnHolder_Rename`); `Insert` and `Modify` hand over the
//!   variable itself.
//! - A renamed row keeps its mark (`Rename_MarkedRowKeepsItsMark`).
//!
//! Not measured, so the statement goes on with the rows of its start and the event shows the row's record as it is: a
//! temporary variable, a global table trigger of the mask, and a set of two or more filters, also one that a subscriber
//! makes during the statement.
//! Entry points: `Session::bulk_rows`, `next_bulk_row`, `in_bulk_row`, `delete_event_ref`, `in_bulk_view`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::LibraryValue;

/// The rows of one statement still to run ([`Session::bulk_rows`]).
pub(crate) struct BulkRows {
    op: GlobalOp,
    rows: std::vec::IntoIter<Vec<Value>>,
    /// The statement's variable as it was at the start, with the table's set of now; `None` in a shape not measured.
    view: Option<Rec>,
    /// The table's set when `rows` was read ([`Entry::signature`]).
    signature: String,
    /// The current row's position in the order of the view.
    at: Option<Vec<Value>>,
}

/// The row whose write runs, and the view its event shows.
pub(crate) struct EventRow {
    row: Rec,
    view: Rec,
}

/// The copy that the RecordRef of a `Delete` or `Rename` event holds, the variable that writes, and the group 2 filters
/// ([`signature_of`]) both had when they were last the same. Weak: `GetTable` counts the handles of a record.
pub(crate) struct HandedRef {
    copy: Weak<RefCell<RecordState>>,
    writer: Weak<RefCell<RecordState>>,
    group2: RefCell<String>,
}

impl HandedRef {
    /// `handed`, the RecordRef value of the event of the `Delete` or `Rename` of `rec`.
    pub(crate) fn new(rec: &Rec, handed: &Value) -> HandedRef {
        let copy = match handed {
            Value::Library(_, lib) => match &*lib.borrow() {
                LibraryValue::RecordRef(copy) => Rc::downgrade(copy),
                _ => Weak::new(),
            },
            _ => Weak::new(),
        };
        HandedRef {
            copy,
            writer: Rc::downgrade(rec),
            group2: RefCell::new(signature_of(&rec.borrow().filters, 2)),
        }
    }
}

impl BulkRows {
    /// The filters each row's record of a `ModifyAll` on `rec` holds.
    pub(crate) fn filters(&self, rec: &Rec) -> al_builtins::filter_set::FilterSet {
        self.view.as_ref().unwrap_or(rec).borrow().filters.clone()
    }
}

/// Puts `filters`, the set of the table, in place of the group 1 filters of `r`.
pub(super) fn put_group1(r: &mut RecordState, filters: impl IntoIterator<Item = FieldFilter>) {
    r.filters.retain(|f| f.group != 1);
    r.filters.extend(filters);
}

/// Makes `row` show `view` in the order of `key`. A read of the shown view then counts as assumed where it is not what the
/// row's record held.
fn show_view(row: &mut RecordState, view: &RecordState, key: usize) {
    let same = crate::records::same_filters(&row.filters, &view.filters)
        && row.key == key
        && row.ascending == view.ascending
        && row.field_descending == view.field_descending
        && (row.marks.len(), row.marked_only) == (view.marks.len(), view.marked_only);
    row.filters = view.filters.clone();
    row.key = key;
    row.adhoc = view.adhoc.clone().filter(|_| key == view.key);
    row.ascending = view.ascending;
    row.field_descending = view.field_descending;
    row.marks = view.marks.clone();
    row.marked_only = view.marked_only;
    if !same {
        row.view_assumptions
            .insert(Assumption::GroupOneFilterFormsOtherVariable);
    }
}

/// A RecordRef or FieldRef member that reads the view [`show_view`] gave `rec` counts as assumed. A member that runs as a
/// record method (`Count`, `FindSet`) is noted there (`Session::by_value_view_marks`).
pub(crate) fn note_shown_view_read(member: &str, rec: &Rec) {
    let reads = matches!(
        member,
        "GetFilters"
            | "HasFilter"
            | "GetView"
            | "CurrentKey"
            | "CurrentKeyIndex"
            | "Ascending"
            | "Mark"
            | "MarkedOnly"
            | "GetFilter"
            | "GetRangeMin"
            | "GetRangeMax"
    );
    const SHOWN: Assumption = Assumption::GroupOneFilterFormsOtherVariable;
    if reads && rec.borrow().view_assumptions.contains(&SHOWN) {
        assume(SHOWN);
    }
}

impl Session {
    /// `rows`, the rows a statement of `op` on `rec` found, to run one by one. The rows of a `ModifyAll` come in ascending order
    /// and run in the order of `rec`; the caller of a `DeleteAll` did this already (`delete_all_in_scan_order`).
    pub(crate) fn bulk_rows(&self, t: &TableDef, rec: &Rec, op: GlobalOp, mut rows: Vec<Vec<Value>>) -> BulkRows {
        let measured = self.database_event_alone(t, rec, op) && self.event_set_measured(t.object);
        if measured && op == GlobalOp::Modify && !rec.borrow().ascending && rows.len() >= 2 {
            assume(Assumption::GroupOneFilterFormsOtherVariable);
            rows.reverse();
        }
        BulkRows {
            op,
            rows: rows.into_iter(),
            view: measured.then(|| Rc::new(RefCell::new(rec.borrow().clone()))),
            signature: self.set_signature(t.object).to_string(),
            at: None,
        }
    }

    /// The next row of `b`. Once a subscriber changed the table's set, the rows after the current one are read again. A
    /// `ModifyAll` passes over a row that an earlier row's event deleted (`NestedDelete_ModifyAll`); the caller of a
    /// `DeleteAll` does this itself.
    pub(crate) fn next_bulk_row(&mut self, t: &TableDef, b: &mut BulkRows) -> Result<Option<Vec<Value>>, Signal> {
        if b.view.is_some() && self.set_signature(t.object) != b.signature {
            if self.event_set_measured(t.object) {
                self.read_bulk_rows_again(t, b)?;
            } else {
                b.view = None;
            }
        }
        loop {
            let next = b.rows.next();
            let (Some(view), Some(row)) = (b.view.clone(), &next) else {
                return Ok(next);
            };
            b.at = Some(al_data::position(t, view.borrow().key, row));
            let cx = self.cx_for(&view, t)?;
            if b.op == GlobalOp::Delete || self.row_stored(&view, t, &cx, row)? {
                return Ok(next);
            }
            assume(Assumption::GroupOneFilterFormsOtherVariable);
        }
    }

    fn read_bulk_rows_again(&mut self, t: &TableDef, b: &mut BulkRows) -> Result<(), Signal> {
        let Some(view) = b.view.clone() else {
            return Ok(());
        };
        assume(Assumption::GroupOneFilterFormsOtherVariable);
        let entry = self.global_group1.filters.by_table.get(&t.object);
        put_group1(
            &mut view.borrow_mut(),
            entry.into_iter().flat_map(|e| e.filters.iter().cloned()),
        );
        b.signature = self.set_signature(t.object).to_string();
        let ascending = view.borrow().ascending;
        b.rows = self.rows_in_order(&view, t, ascending, true, b.at.take())?.into_iter();
        Ok(())
    }

    /// Runs `write`, the write of `row` of `b`.
    pub(crate) fn in_bulk_row<T>(&mut self, b: &BulkRows, row: &Rec, write: impl FnOnce(&mut Self) -> T) -> T {
        let this = b.view.as_ref().map(|view| EventRow {
            row: row.clone(),
            view: view.clone(),
        });
        let outer = std::mem::replace(&mut self.bulk_row, this);
        let r = write(self);
        self.bulk_row = outer;
        r
    }

    /// The view that the event of the write of `rec` shows, where `rec` is the row of the statement that runs.
    fn bulk_view_of(&self, rec: &Rec) -> Option<Rec> {
        let b = self.bulk_row.as_ref()?;
        Rc::ptr_eq(&b.row, rec).then(|| b.view.clone())
    }

    /// The RecordRef of `OnDatabaseDelete`: a copy of `rec`, for a row of `DeleteAll` with the statement's view.
    pub(crate) fn delete_event_ref(&self, rec: &Rec) -> Value {
        let Some(view) = self.bulk_view_of(rec) else {
            return crate::refs::record_ref_value(rec);
        };
        let mut row = rec.borrow().clone();
        let view = view.borrow();
        show_view(&mut row, &view, view.key);
        crate::refs::record_ref_value(&Rc::new(RefCell::new(row)))
    }

    /// Raises `OnDatabaseModify` for `rec`, whose RecordRef is `rec` itself: a row of `ModifyAll` shows the statement's view on
    /// the first key while `raise` runs.
    pub(crate) fn in_bulk_view<T>(&mut self, rec: &Rec, raise: impl FnOnce(&mut Self) -> T) -> T {
        let Some(view) = self.bulk_view_of(rec) else {
            return raise(self);
        };
        let held = {
            let mut r = rec.borrow_mut();
            let marks = std::mem::take(&mut r.marks);
            let held = (r.key, r.adhoc.take(), marks, r.marked_only, r.view_assumptions.clone());
            show_view(&mut r, &view.borrow(), 0);
            held
        };
        let result = raise(self);
        let mut r = rec.borrow_mut();
        (r.key, r.adhoc, r.marks, r.marked_only, r.view_assumptions) = held;
        drop(r);
        result
    }

    /// Runs `raise`, the event that got the RecordRef `handed`.
    pub(crate) fn with_handed_ref<T>(&mut self, handed: HandedRef, raise: impl FnOnce(&mut Self) -> T) -> T {
        let outer = self.handed_ref.replace(handed);
        let r = raise(self);
        self.handed_ref = outer;
        r
    }

    /// Gives `rec`, the record of an event's RecordRef, the group 2 filters its writer got since the event began.
    pub(super) fn show_group2_of_writer(&self, rec: &Rec) {
        let Some(h) = &self.handed_ref else {
            return;
        };
        let Some(writer) = h.writer.upgrade().filter(|_| h.copy.as_ptr() == Rc::as_ptr(rec)) else {
            return;
        };
        let now = signature_of(&writer.borrow().filters, 2);
        let unchanged = now == *h.group2.borrow();
        if unchanged || signature_of(&rec.borrow().filters, 2) != *h.group2.borrow() {
            return;
        }
        let mut r = rec.borrow_mut();
        r.view_assumptions.insert(Assumption::GroupOneFilterFormsOtherVariable);
        r.filters.retain(|f| f.group != 2);
        r.filters
            .extend(writer.borrow().filters.iter().filter(|f| f.group == 2).cloned());
        *h.group2.borrow_mut() = now;
    }

    /// The row of `rec` with the primary key `old` was renamed: with its database event on, the mark on the row stays.
    /// A read that finds the mark counts as assumed ([`Session::note_renamed_mark`]).
    pub(crate) fn mark_follows_rename(&self, t: &TableDef, rec: &Rec, old: &[Value]) -> Result<(), Signal> {
        if rec.borrow().marks.is_empty() || !self.database_event_alone(t, rec, GlobalOp::Rename) {
            return Ok(());
        }
        let mut r = rec.borrow_mut();
        let new = t.primary_key(&r.fields);
        for i in 0..r.marks.len() {
            if ops::compare_keys(&r.marks[i], old)? && !ops::compare_keys(&new, old)? {
                r.marks[i] = new.clone();
                self.renamed_marks.borrow_mut().push((t.object, new.clone()));
            }
        }
        Ok(())
    }

    /// A read found the mark of the row `key` of `table`: assumed where the row kept it over a Rename.
    pub(crate) fn note_renamed_mark(&self, table: u32, key: &[Value]) -> Result<(), Signal> {
        for (renamed, k) in self.renamed_marks.borrow().iter() {
            if *renamed == table && ops::compare_keys(k, key)? {
                assume(Assumption::GroupOneFilterFormsOtherVariable);
                break;
            }
        }
        Ok(())
    }

    /// The database event of `op` runs for a write of `rec`, a database record, with no global table trigger of the mask.
    fn database_event_alone(&self, t: &TableDef, rec: &Rec, op: GlobalOp) -> bool {
        !rec.borrow().temporary && self.global_asked_on(t, op) && !self.global_table_trigger_on(t, op)
    }

    /// The set of `table` is of a size the cells have: no filter, or one.
    pub(super) fn event_set_measured(&self, table: u32) -> bool {
        self.global_group1
            .filters
            .by_table
            .get(&table)
            .is_none_or(|e| e.filters.len() <= 1)
    }

    fn set_signature(&self, table: u32) -> &str {
        self.global_group1
            .filters
            .by_table
            .get(&table)
            .map_or("", |e| &e.signature)
    }
}

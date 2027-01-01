//! The rows a `DeleteAll` or `ModifyAll` goes through one by one while a database event of `Global Triggers` runs for each
//! row, and the view the RecordRef of that event shows (corpus-pr2953:"LT G1M Event Set Tests",
//! tests/al-language/datatypes/record/filtergroup/G1mDatabaseEventSet.al; assumption
//! `group-one-filter-forms-other-variable`).
//!
//! - Every next row is read with the set the table has at that moment, whatever a subscriber did to it: it appeared, got
//!   another filter, was replaced or taken back (`SetReplaced_*`, `SetTakenBack*`, `*_ReadsSetPerRow`;
//!   corpus-pr2953:"LT G1N Multi Filter Tests"). A filter it adds in a form outside [`Session::event_form_measured`] refuses a
//!   statement over the set of another variable; any other statement keeps the rows it found. There a FlowFilter given to the
//!   set in such an event is refused at the call.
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
//! temporary variable and a global table trigger of the mask.
//! Entry points: `Session::bulk_rows`, `next_bulk_row`, `in_bulk_row`, `delete_event_ref`, `in_bulk_view`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::LibraryValue;

/// The rows of one statement still to run ([`Session::bulk_rows`]).
pub(crate) struct BulkRows {
    op: GlobalOp,
    rows: std::vec::IntoIter<Vec<Value>>,
    /// The statement's variable as it was at the start, with the table's set `rows` was read with; `None` in a shape not
    /// measured.
    view: Option<Rec>,
    /// The write of the first row asks for the database trigger setup of the table (`bulk_setup_ask.rs`): whether `view` stays is
    /// known after it.
    undecided: bool,
    /// The current row's position in the order of the view.
    at: Option<Vec<Value>>,
    /// The statement's variable reads the set another variable holds ([`Session::with_group1`]).
    over_other_set: bool,
}

/// What the session keeps for the database events of a write over a filter group 1 set.
#[derive(Default)]
pub(crate) struct EventWrites {
    /// The row of a `DeleteAll` or `ModifyAll` whose write runs, while a database event shows the statement's view.
    row: Option<EventRow>,
    /// The table of each such row, at any depth, whose statement is over the set of another variable.
    other_set_tables: Vec<u32>,
    /// The RecordRef of the `Delete` or `Rename` event that runs.
    handed_ref: Option<HandedRef>,
    /// Table and new primary key of each marked row that kept its mark over a Rename.
    renamed_marks: RefCell<Vec<(u32, Vec<Value>)>>,
}

impl EventWrites {
    /// No statement or event of one runs, and no mark followed a Rename.
    pub(crate) fn is_fresh(&self) -> bool {
        self.row.is_none()
            && self.other_set_tables.is_empty()
            && self.handed_ref.is_none()
            && self.renamed_marks.borrow().is_empty()
    }
}

/// The row whose write runs, and the view its event shows.
struct EventRow {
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
        let measured = self.database_event_alone(t, rec, op);
        if measured && op == GlobalOp::Modify && !rec.borrow().ascending && rows.len() >= 2 {
            assume(Assumption::GroupOneFilterFormsOtherVariable);
            rows.reverse();
        }
        // Two or more rows in descending order go in the order found: which order they have is not known yet.
        let undecided = op == GlobalOp::Modify
            && !rec.borrow().temporary
            && !self.global_setup_noted(t)
            && (rec.borrow().ascending || rows.len() < 2);
        BulkRows {
            op,
            rows: rows.into_iter(),
            view: (measured || undecided).then(|| Rc::new(RefCell::new(rec.borrow().working_copy()))),
            undecided,
            at: None,
            over_other_set: self.reads_other_set(rec),
        }
    }

    /// A call of `rec` runs that reads or writes with the set another variable holds ([`Session::with_group1`]).
    pub(crate) fn reads_other_set(&self, rec: &Rec) -> bool {
        (self.global_group1.sharing.as_ref()).is_some_and(|w| w.as_ptr() == Rc::as_ptr(rec))
    }

    /// The next row of `b`, in the set the table has now. A `ModifyAll` passes over a row that an earlier row's event deleted
    /// (`NestedDelete_ModifyAll`); the caller of a `DeleteAll` does this itself.
    pub(crate) fn next_bulk_row(&mut self, t: &TableDef, b: &mut BulkRows) -> Result<Option<Vec<Value>>, Signal> {
        if b.undecided && self.global_setup_noted(t) {
            b.undecided = false;
            b.view = b.view.take().filter(|view| self.database_event_alone(t, view, b.op));
        }
        let Some(view) = b.view.clone() else {
            return Ok(b.rows.next());
        };
        if b.undecided {
            let row = b.rows.next();
            b.at = (row.as_ref()).map(|row| al_data::position(t, view.borrow().key, row));
            return Ok(row);
        }
        if self.takes_set_of_now(t, &view, b.over_other_set)? {
            assume(Assumption::GroupOneFilterFormsOtherVariable);
            let ascending = view.borrow().ascending;
            b.rows = self.rows_in_order(&view, t, ascending, true, b.at.take())?.into_iter();
        }
        for row in b.rows.by_ref() {
            b.at = Some(al_data::position(t, view.borrow().key, &row));
            let cx = self.cx_for(&view, t)?;
            if b.op == GlobalOp::Delete || self.row_stored(&view, t, &cx, &row)? {
                return Ok(Some(row));
            }
            assume(Assumption::GroupOneFilterFormsOtherVariable);
        }
        Ok(None)
    }

    /// Puts the set `t` has now in `view`, where it is another one and each filter it adds is of a form the cells have
    /// ([`Session::event_form_measured`]). In another form a statement over the set of another variable (`over_other_set`),
    /// which has no answer without this rule, is refused; any other statement keeps the rows it found.
    fn takes_set_of_now(&self, t: &TableDef, view: &Rec, over_other_set: bool) -> Result<bool, Signal> {
        let entry = self.global_group1.filters.by_table.get(&t.object);
        let now = entry.map_or(&[][..], |e| &e.filters);
        let mut view = view.borrow_mut();
        let held = |f: &FieldFilter| signature_of(std::slice::from_ref(f), 1);
        if entry.map_or("", |e| &e.signature) == signature_of(&view.filters, 1) {
            return Ok(false);
        }
        let taken = now
            .iter()
            .all(|f| view.filters.iter().any(|old| held(old) == held(f)) || self.event_form_measured(t, f));
        if taken {
            put_group1(&mut view, now.iter().cloned());
        } else if over_other_set {
            return unsupported(format!(
                "a DeleteAll or ModifyAll on {} whose filter group 1 (the global group), set by another record, changes in a \
                 database event to a filter of a form that is not measured",
                t.name
            ));
        }
        Ok(taken)
    }

    /// Runs `write`, the write of `row` of `b`.
    pub(crate) fn in_bulk_row<T>(&mut self, b: &BulkRows, row: &Rec, write: impl FnOnce(&mut Self) -> T) -> T {
        let this = b.view.as_ref().map(|view| EventRow {
            row: row.clone(),
            view: view.clone(),
        });
        let outer = std::mem::replace(&mut self.event_writes.row, this);
        let tables = self.event_writes.other_set_tables.len();
        if b.over_other_set && b.view.is_some() {
            self.event_writes.other_set_tables.push(row.borrow().table);
        }
        let r = write(self);
        self.event_writes.other_set_tables.truncate(tables);
        self.event_writes.row = outer;
        r
    }

    /// Refuses a `SetRange` or `SetFilter` in filter group 1 on a FlowFilter of `table` while a row of a statement over the set
    /// of another variable is written and the session knows that a database event of the statement is on. BC gives the
    /// FlowFields of that event the new filter at once (cells B3_FlowFlt_* of
    /// standalone-lg4-round-3-cells-3aca46f5acd6.json, FT_* of standalone-lg6-round-5-cells-e6f6acbc480b.json), the
    /// runtime does not. A table trigger of the first row can come before the answer: [`Session::flow_filter_gained`].
    pub(super) fn refuse_flow_filter_in_bulk_row(&self, rec: &Rec, table: u32, args: &[Value]) -> Result<(), Signal> {
        let field = match args.first() {
            Some(Value::Integer(p)) => usize::try_from(*p).ok(),
            _ => None,
        };
        let event_on = || {
            self.table(rec)
                .is_ok_and(|t| [GlobalOp::Modify, GlobalOp::Delete].iter().any(|&op| self.global_asked_on(&t, op)))
        };
        if self.event_writes.other_set_tables.contains(&table)
            && field.is_some_and(|f| self.is_flow_filter(table, f))
            && event_on()
        {
            return unsupported(
                "a filter in filter group 1 (the global group) on a FlowFilter in a database event of a DeleteAll or \
                 ModifyAll over the set of another record",
            );
        }
        Ok(())
    }

    /// The statement that asked for the setup of `table` itself has the database event of `op` on, and the set of `table` has
    /// a FlowFilter that is not in `before`, the set at the start: a table trigger of the first row gave it before the ask.
    pub(super) fn flow_filter_gained(&self, rec: &Rec, table: u32, op: GlobalOp, before: &[FieldFilter]) -> bool {
        let now = self.global_group1.filters.by_table.get(&table);
        matches!(op, GlobalOp::Modify | GlobalOp::Delete)
            && self.table(rec).is_ok_and(|t| self.global_asked_on(&t, op))
            && now.is_some_and(|e| {
                (e.filters.iter())
                    .any(|f| self.is_flow_filter(table, f.field) && !before.iter().any(|b| b.field == f.field))
            })
    }

    /// The view that the event of the write of `rec` shows, where `rec` is the row of the statement that runs.
    fn bulk_view_of(&self, rec: &Rec) -> Option<Rec> {
        let b = self.event_writes.row.as_ref()?;
        Rc::ptr_eq(&b.row, rec).then(|| b.view.clone())
    }

    /// The RecordRef of `OnDatabaseDelete`: a copy of `rec`, for a row of `DeleteAll` with the statement's view.
    pub(crate) fn delete_event_ref(&self, rec: &Rec) -> Value {
        let Some(view) = self.bulk_view_of(rec) else {
            return crate::refs::record_ref_value(rec);
        };
        let mut row = rec.borrow().working_copy();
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
        let outer = self.event_writes.handed_ref.replace(handed);
        let r = raise(self);
        self.event_writes.handed_ref = outer;
        r
    }

    /// Gives `rec`, the record of an event's RecordRef, the group 2 filters its writer got since the event began.
    pub(super) fn show_group2_of_writer(&self, rec: &Rec) {
        let Some(h) = &self.event_writes.handed_ref else {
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
                self.event_writes
                    .renamed_marks
                    .borrow_mut()
                    .push((t.object, new.clone()));
            }
        }
        Ok(())
    }

    /// A read found the mark of the row `key` of `table`: assumed where the row kept it over a Rename.
    pub(crate) fn note_renamed_mark(&self, table: u32, key: &[Value]) -> Result<(), Signal> {
        for (renamed, k) in self.event_writes.renamed_marks.borrow().iter() {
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
}

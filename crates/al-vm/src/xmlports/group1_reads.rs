//! The rows an export reads from a table whose filter group 1 another variable changes while the export runs: BC holds one set per
//! session and table, and every single read asks it (assumption `group-one-filter-forms-other-variable`, corpus PR 2583). The rule
//! for the record itself is `Session::group1_view_now`. A trigger that also changes the record or the rows keeps the answer the
//! export gives without this module, for the rest of the pass.

use super::*;
use crate::group1_sessions::{RowReader, group1_signature, signature_of};
use std::collections::BTreeMap;

/// What the rows of a text export's table element were read with, to tell a step in another set of group 1 from one after a
/// trigger that changed the record or the table.
pub(super) struct ReadWith {
    view: View,
    stamp: Option<u64>,
}

/// The record as the triggers of a row left it, right before the step to the next row.
pub(super) struct Left {
    set: String,
    /// The triggers left the row, the view apart from group 1 and the table's rows alone.
    untouched: bool,
}

/// What a record reads its rows with, apart from filter group 1.
#[derive(PartialEq)]
struct View {
    key: usize,
    adhoc: Option<(usize, Vec<usize>)>,
    ascending: bool,
    field_descending: u32,
    marked_only: bool,
    company: Option<String>,
    filters: BTreeMap<i32, String>,
}

/// The view of `r` apart from filter group 1, to compare.
fn view_without_group1(r: &al_builtins::value::RecordState) -> View {
    let groups = r.filters.iter().map(|f| f.group).filter(|&g| g != 1);
    View {
        key: r.key,
        adhoc: r.adhoc.clone(),
        ascending: r.ascending,
        field_descending: r.field_descending,
        marked_only: r.marked_only,
        company: r.company.clone(),
        filters: groups.map(|g| (g, signature_of(&r.filters, g))).collect(),
    }
}

/// The rows an Xml export writes of an Unbounded table element, as long as the triggers change at most the group 1 set.
pub(super) struct RowsInSet {
    /// `None` once a trigger changed the record or the rows, and for a table whose rows have no change stamp.
    read: Option<ReadWith>,
    /// The primary key of the row the record holds, as it was read.
    pub(super) at: Option<Rc<[Value]>>,
}

/// After a pass the record holds no filter that only the reads of the pass took from the set.
pub(super) fn drop_set_filters(rec: &Rec) {
    let mut r = rec.borrow_mut();
    let from_set = r.filters.group1_from_set.take();
    if from_set.is_some_and(|set| *set == *group1_signature(&r)) {
        r.filters.retain(|f| f.group != 1);
    }
}

impl Session {
    /// Before a read of the rows of a table element: its record gets the group 1 set of its table as it is now
    /// ([`Session::group1_view_now`]), and the filters it reads with are the answer.
    pub(super) fn xp_group1_now(&self, rec: &Rec) -> Result<String, Signal> {
        self.group1_view_now(rec, RowReader::ItemOrElement)?;
        Ok(group1_signature(&rec.borrow()))
    }

    pub(super) fn xp_read_with(&self, rec: &Rec) -> ReadWith {
        let r = rec.borrow();
        ReadWith {
            view: view_without_group1(&r),
            stamp: self.table_stamp(r.table),
        }
    }

    /// The state of `rec` before the step; `at`: the primary key of the row as it was read. Nothing while no table has a set.
    pub(super) fn xp_left(&self, rec: &Rec, read: &ReadWith, at: Option<&[Value]>) -> Result<Option<Left>, Signal> {
        if !self.global_group1.has_tables() {
            return Ok(None);
        }
        let t = self.table(rec)?;
        let r = rec.borrow();
        let key = &t.keys[0];
        let on_row = at.is_some_and(|at| {
            at.len() == key.len() && key.iter().zip(at).all(|(&f, then)| r.fields[f].identical(then))
        });
        Ok(Some(Left {
            set: group1_signature(&r),
            untouched: on_row
                && !xport_view::view_differs(&r)
                && view_without_group1(&r) == read.view
                && self.table_stamp(r.table) == read.stamp,
        }))
    }

    pub(super) fn xp_rows_in_set(&self, rec: &Rec) -> RowsInSet {
        let read = self.xp_read_with(rec);
        RowsInSet {
            read: read.stamp.is_some().then_some(read),
            at: None,
        }
    }

    /// Before the next row of a pass: the rows after the one `rec` holds, where the triggers of that row changed the group 1 set
    /// and nothing else the pass reads.
    pub(super) fn xp_rows_in_new_set(
        &mut self,
        rec: &Rec,
        rows: &mut RowsInSet,
    ) -> Result<Option<Vec<Vec<Value>>>, Signal> {
        let (Some(at), Some(read)) = (rows.at.take(), &rows.read) else {
            return Ok(None);
        };
        let Some(left) = self.xp_left(rec, read, Some(&at))? else {
            return Ok(None);
        };
        if !left.untouched {
            rows.read = None;
            return Ok(None);
        }
        self.xp_group1_now(rec)?;
        if !left.only_set_changed(rec) {
            return Ok(None);
        }
        let after = self.xp_next_rows(rec, i32::MAX);
        self.xp_rows_read(rec, after);
        self.xp_rows_after(rec).map(Some)
    }

    /// The rows after the one `rec` holds, in its view.
    pub(super) fn xp_rows_after(&mut self, rec: &Rec) -> Result<Vec<Vec<Value>>, Signal> {
        let t = self.table(rec)?;
        let (after, ascending) = {
            let r = rec.borrow();
            (position(&t, r.key, &r.fields), r.ascending)
        };
        let mut rows = Vec::new();
        self.xp_scan_rows(rec, &t, ascending, Some(after), usize::MAX, &mut rows)?;
        Ok(rows)
    }
}

impl Left {
    /// Only the set of group 1 changed since the row was read: the step asked it and gave `rec` its filters.
    pub(super) fn only_set_changed(&self, rec: &Rec) -> bool {
        self.untouched && group1_signature(&rec.borrow()) != self.set
    }
}

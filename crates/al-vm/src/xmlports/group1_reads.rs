//! The rows an export reads from a table whose filter group 1 another variable changes while the export runs: BC holds one set per
//! session and table, and every single read asks it, also the read ahead of the row after the last one written (assumption
//! `group-one-filter-forms-other-variable`; the read-ahead cells of an Xml and a VariableText port, `MaxOccurs` Once and
//! unbounded, belong to corpus PR 2583). The rule for the record itself is `Session::group1_view_now`.

use super::*;
use crate::group1_sessions::{RowReader, group1_signature, signature_of};
use al_builtins::assumptions::{Assumption, assume};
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

/// The key, the order and the filters of each group.
type View = (usize, bool, u32, BTreeMap<i32, String>);

/// The view of `r` apart from filter group 1, to compare.
fn view_without_group1(r: &al_builtins::value::RecordState) -> View {
    let groups = r.filters.iter().map(|f| f.group).filter(|&g| g != 1);
    let filters = groups.map(|g| (g, signature_of(&r.filters, g))).collect();
    (r.key, r.ascending, r.field_descending, filters)
}

/// Whether table element `node` has `MaxOccurs = Once` and stands below a text element: the shape of the read-ahead cells.
pub(super) fn once_below_text(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    n.max_unbounded == Some(false) && n.parent.is_some_and(|p| schema.node(p).kind == ir::XmlNodeKind::Text)
}

impl Session {
    /// Before a read of the rows of a table element: its record gets the group 1 set of its table as it is now
    /// ([`Session::group1_view_now`]), and the filters it reads with are the answer. Nothing while no table has a set.
    pub(super) fn xp_group1_now(&self, rec: &Rec) -> Result<Option<String>, Signal> {
        if !self.global_group1.has_tables() {
            return Ok(None);
        }
        self.group1_view_now(rec, RowReader::ItemOrElement)?;
        Ok(Some(group1_signature(&rec.borrow())))
    }

    /// Whether the group 1 filters `rec` reads with now are not `with`, those of the row read last.
    pub(super) fn xp_group1_changed(&self, rec: &Rec, with: &str) -> Result<bool, Signal> {
        Ok(self.xp_group1_now(rec)?.is_some_and(|now| now != with))
    }

    /// The set changed after the one row an Xml export of `MaxOccurs = Once` writes: the row it holds afterwards is the next one in
    /// the set as it is now, or the written one when there is none. `ends_on` and `unpinned` are what it would hold in the set
    /// of before; the read is assumed where it gives something else.
    pub(super) fn xp_read_ahead_again(
        &mut self,
        rec: &Rec,
        ends_on: Option<Vec<Value>>,
        unpinned: bool,
    ) -> Result<(), Signal> {
        let stepped = self.xp_step(rec)?;
        let same = match &ends_on {
            Some(row) => self.xp_same_stored_values(rec, row)?,
            None => !unpinned && !stepped,
        };
        if !same {
            assume(Assumption::GroupOneFilterFormsOtherVariable);
        }
        Ok(())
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

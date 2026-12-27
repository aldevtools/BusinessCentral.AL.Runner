//! The walk over the rows an export writes of a table element ([`Walk`]), and the row the record of a `MaxOccurs = Once` element
//! holds after its one row is written.
//!
//! BC reads on after each row, also after a Skip: the next row from the position the record holds then, in the filters, the key,
//! the direction, the group 1 set and the link as they stand then (corpus-pr2583:"REC FG1 R9 Moved Row Tests" Moved_*, FewRows_*,
//! SetChange_*, LinkDropped_*). The record holds that row, or keeps its own when there is none.
//! A later pass without rows leaves the record as it is, and with `MinOccurs = Once` writes one element from it
//! (corpus-pr2583:"REC FG1 R8 Held Row Tests").
//!
//! An Unbounded element whose next row is not the one the table held before the triggers ran writes it under [`HELD_ROW`]. For a
//! Once element earlier pins give the held row of some elements and row counts ([`held_row_pinned`]). Every other one, and a row
//! that is not the one the table held after the first, marks the record ([`RecordState::buffer_assumption`]): only a read of its
//! buffer flags the test.

use super::pass::{export_triggers_below, nested_table, unlinked_below_table};
use super::*;
use crate::records::XP_ROW_AFTER_BREAK;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{BufferAssumption, FieldSet, RecordState};

const HELD_ROW: Assumption = Assumption::GroupOneFilterFormsOtherVariable;

/// One pass of a `MaxOccurs = Once` table element, as its rows were before the first one is loaded.
pub(super) struct OncePass {
    /// How many rows were read.
    rows: usize,
    pinned: bool,
    below_table: bool,
}

impl OncePass {
    /// `None` for an element without that limit.
    pub(super) fn of(schema: &Schema, node: usize, rows: usize) -> Option<Self> {
        (schema.node(node).max_unbounded == Some(false)).then(|| Self {
            rows,
            pinned: held_row_pinned(schema, node, rows),
            below_table: nested_table(schema, node),
        })
    }

    /// Whether what the export does after a Skip or Break of the first row has no pin of its own: two rows, or more of them below
    /// another table element.
    fn flow_unpinned(&self) -> bool {
        self.rows == 2 || self.rows > 2 && self.below_table
    }

    /// The row's OnAfterGetRecord asked Break. No cell has it with two or more rows.
    pub(super) fn broken(&self, rec: &Rec) -> Result<(), Signal> {
        if self.flow_unpinned() {
            return unsupported(
                "XmlPort export of a table element with MaxOccurs = Once and two rows whose first OnAfterGetRecord breaks (not pinned)",
            );
        }
        if self.rows > 1 {
            rec.borrow_mut().unpinned_buffer = Some(XP_ROW_AFTER_BREAK);
        }
        Ok(())
    }
}

/// Whether a pin gives the row the record of `MaxOccurs = Once` element `node` holds after a pass of `rows` rows whose triggers
/// changed neither the table nor what the record reads.
fn held_row_pinned(schema: &Schema, node: usize, rows: usize) -> bool {
    let n = schema.node(node);
    let triggers = export_triggers_below(schema, node);
    let unlinked = unlinked_below_table(schema, node);
    if rows < 2 {
        true
    } else if nested_table(schema, node) && !unlinked {
        // corpus:"LT NP4 XmlPort Tests" Y9_XmlPort_LinkedOnceOnce_ZeroOneTwoRows `held 3/10/A/h3l10`, _TwoRowsThenNone
        // `<Line head="1" no="10">` under heads 2 and 3, _OneRowThenNone.
        rows == 2 && !n.link_fields.is_empty() && !n.min_zero && !triggers
    } else if triggers {
        // Two rows: corpus:"LT QR XP Container Tests" TR_Booking_TwoReplyRows. Six without LinkTable below a table element:
        // TU_NestedReal_SlotNoFilter `get slot 101;get item 12;pre slot f= at=102`, TU_NestedReal_ItemFilterFirstPass,
        // TU_NestedTemp_TwoTwoNoneFiltered.
        rows == 2 || unlinked
    } else {
        // corpus:"LT NP4 XmlPort Tests" NP4_XmlPort_OnceOnce_TwoRows, Y9_XmlPort_OnceOnce_ThreeRowsThenNone `<Child cid="12">` under
        // head 2.
        unlinked && !n.min_zero && rows <= 3
    }
}

/// Whether `d` holds a row marked here.
pub(crate) fn is_marked(d: &RecordState) -> bool {
    d.buffer_assumption.as_ref().is_some_and(|m| m.under == HELD_ROW)
}

/// The export loaded a row into `rec`: what it held after an earlier pass is gone.
pub(super) fn row_loaded(rec: &Rec) {
    let mut r = rec.borrow_mut();
    if is_marked(&r) {
        r.buffer_assumption = None;
    }
    r.unpinned_buffer.take_if(|w| *w == XP_ROW_AFTER_BREAK);
}

/// The number of the temporary table a record reads, if it is one, and the change stamp of the rows.
type RowsStamp = (Option<u64>, u64);

/// The rows of one pass of a table element, and what its record read them with.
pub(super) struct Walk {
    /// The rows after the one the record holds, as they were read before the first trigger ran. `None` once a step gave another
    /// row, and for the Integer table, whose rows are read one at a time.
    listed: Option<std::vec::IntoIter<Vec<Value>>>,
    view: ViewStart,
    /// [`Session::xp_rows_stamp`].
    stamp: Option<RowsStamp>,
    /// The group 1 set.
    set: String,
    /// The position of the row the record holds, as it was read.
    at: Vec<Value>,
}

impl Session {
    /// Loads the first of `rows`, the rows of a pass, into `rec`; `None` without rows. `one_by_one`: `rows` has no more than the
    /// first.
    pub(super) fn xp_walk(
        &mut self,
        rec: &Rec,
        rows: Vec<Vec<Value>>,
        one_by_one: bool,
    ) -> Result<Option<Walk>, Signal> {
        let set = self.xp_group1_now(rec)?;
        let mut rows = rows.into_iter();
        let Some(first) = rows.next() else {
            return Ok(None);
        };
        self.load(rec, first)?;
        Ok(Some(Walk {
            listed: (!one_by_one).then_some(rows),
            view: ViewStart::of(&rec.borrow()),
            stamp: self.xp_rows_stamp(rec),
            set,
            at: Vec::new(),
        }))
    }

    /// The record holds a row of `walk` whose triggers did not run yet.
    pub(super) fn xp_walk_at(&self, rec: &Rec, walk: &mut Walk) -> Result<(), Signal> {
        row_loaded(rec);
        Self::mark_pass_read(rec);
        walk.at = self.xp_position(rec)?;
        Ok(())
    }

    /// The read after a row of an Unbounded element: whether `rec` holds another row now.
    pub(super) fn xp_walk_on(&mut self, rec: &Rec, walk: &mut Walk) -> Result<bool, Signal> {
        let moved = self
            .xp_position(rec)?
            .iter()
            .zip(&walk.at)
            .any(|(now, then)| !now.identical(then));
        let untouched = !moved && self.xp_reads_as(rec, walk);
        // Asked after the comparison: it gives the record the set as it is now.
        let set = self.xp_group1_now(rec)?;
        let Some(listed) = &mut walk.listed else {
            // From where it was read, the step is the read of the next row every Integer element makes.
            if moved {
                assume(HELD_ROW);
            }
            return self.xp_step(rec);
        };
        if untouched && set != walk.set {
            // Only the group 1 set changed, which has its own mark (`Session::group1_view_now`): the rows after this one are others.
            let after = self.xp_next_rows(rec, i32::MAX);
            self.xp_rows_read(rec, after);
            *listed = self.xp_rows_after(rec)?.into_iter();
            walk.view = ViewStart::of(&rec.borrow());
            walk.set = set;
        }
        let then = listed.next();
        if !untouched {
            let more = self.xp_step_off_note(rec)?;
            if !self.xp_steps_to(rec, more, then.as_deref())? {
                assume(HELD_ROW);
                walk.listed = None;
                return Ok(more);
            }
        }
        match then {
            Some(row) => self.load(rec, row).map(|()| true),
            None => Ok(false),
        }
    }

    /// The read after the one row of a Once element; `skipped`: its OnAfterGetRecord asked Skip.
    pub(super) fn xp_read_ahead(
        &mut self,
        rec: &Rec,
        walk: &mut Walk,
        pass: &OncePass,
        skipped: bool,
    ) -> Result<(), Signal> {
        if skipped && pass.flow_unpinned() {
            assume(HELD_ROW);
        }
        let then = walk.listed.as_mut().and_then(Iterator::next);
        let more = self.xp_step_off_note(rec)?;
        if !self.xp_steps_to(rec, more, then.as_deref())? || !pass.pinned || skipped && pass.rows > 1 {
            BufferAssumption::mark(&mut rec.borrow_mut().buffer_assumption, HELD_ROW, FieldSet::All);
        }
        Ok(())
    }

    /// The step to the next row. Its answer is compared with the row read before the triggers ([`Self::xp_steps_to`]), not with a
    /// Next() in the other view (`xport_view`).
    fn xp_step_off_note(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let note = std::mem::take(&mut rec.borrow_mut().filters.xport);
        let more = self.xp_step(rec);
        Self::xp_noted_read_end(rec, Some(note));
        more
    }

    /// Whether the step gave `then`, the row the table held after the one before; `more`: whether it gave a row.
    fn xp_steps_to(&self, rec: &Rec, more: bool, then: Option<&[Value]>) -> Result<bool, Signal> {
        let same = match then {
            Some(row) if more => self.xp_same_stored_values(rec, row)?,
            then => more == then.is_some(),
        };
        if !same && xport_view::view_differs(&rec.borrow()) {
            assume(Assumption::XmlportLinkedPassView);
        }
        Ok(same)
    }

    /// Whether `rec` reads what it read the rows of `walk` with, apart from the group 1 set of its table.
    fn xp_reads_as(&mut self, rec: &Rec, walk: &Walk) -> bool {
        walk.stamp.is_some() && self.xp_rows_stamp(rec) == walk.stamp && walk.view.reads_as(&rec.borrow())
    }

    /// `None` where nothing tells whether the rows changed: computed rows, and a record of another company or of an external table.
    fn xp_rows_stamp(&mut self, rec: &Rec) -> Option<RowsStamp> {
        let (table, temp) = {
            let r = rec.borrow();
            if r.company.is_some() || r.crm || r.temporary != r.temp_id.is_some() {
                return None;
            }
            (r.table, r.temp_id.as_ref().map(|t| t.id()))
        };
        let changes = match temp {
            Some(_) => self.store_changes(rec),
            None => self.table_stamp(table)?,
        };
        Some((temp, changes))
    }

    fn xp_position(&self, rec: &Rec) -> Result<Vec<Value>, Signal> {
        let t = self.table(rec)?;
        let r = rec.borrow();
        Ok(position(&t, r.key, &r.fields))
    }
}

//! The row the record of a `MaxOccurs = Once` table element holds after its one row is written.
//!
//! BC reads on after OnAfterGetRecord of that row, also after a Skip: the next row from the position the record holds then, in the
//! group 1 set and the link as they stand then. The record holds that row, or keeps its own when there is none. A later pass
//! without rows leaves the record as it is, and with `MinOccurs = Once` writes one element from it
//! (corpus-pr2583:"REC FG1 R8 Held Row Tests").
//!
//! Earlier pins give the held row of some elements and row counts ([`held_row_pinned`]). Every other one, and a row that is not the
//! one the table held after the first before the triggers ran, marks the record ([`RecordState::buffer_assumption`]): only a read of
//! its buffer flags the test.

use super::pass::{export_triggers_below, nested_table, unlinked_below_table};
use super::*;
use crate::records::XP_ROW_AFTER_BREAK;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{BufferAssumption, FieldSet, RecordState};

const HELD_ROW: Assumption = Assumption::GroupOneFilterFormsOtherVariable;

/// One pass of a `MaxOccurs = Once` table element, as its rows were before the first one is loaded.
pub(super) struct OncePass {
    /// How many rows were read.
    pub(super) rows: usize,
    /// The row after the first one.
    ahead: Option<Vec<Value>>,
    pinned: bool,
    below_table: bool,
}

impl OncePass {
    /// Leaves the first of `rows`, the only one the element writes. `None`, and every row stays, for an element without that
    /// limit.
    pub(super) fn of(schema: &Schema, node: usize, rows: &mut Vec<Vec<Value>>) -> Option<Self> {
        (schema.node(node).max_unbounded == Some(false)).then(|| Self {
            rows: rows.len(),
            pinned: held_row_pinned(schema, node, rows.len()),
            below_table: nested_table(schema, node),
            ahead: rows.drain(1.min(rows.len())..).next(),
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

impl Session {
    /// The read after the row of `pass`; `skipped`: its OnAfterGetRecord asked Skip.
    pub(super) fn xp_read_ahead(&mut self, rec: &Rec, pass: &OncePass, skipped: bool) -> Result<(), Signal> {
        if skipped && pass.flow_unpinned() {
            assume(HELD_ROW);
        }
        // Compared with the row read before the triggers, not with a Next() in the other view (`xport_view`).
        let note = std::mem::take(&mut rec.borrow_mut().filters.xport);
        let stepped = self.xp_step(rec);
        Self::xp_noted_read_end(rec, Some(note));
        let as_before = match (&pass.ahead, stepped?) {
            (Some(row), true) => self.xp_same_stored_values(rec, row)?,
            (ahead, stepped) => ahead.is_some() == stepped,
        };
        if !as_before && xport_view::view_differs(&rec.borrow()) {
            assume(Assumption::XmlportLinkedPassView);
        }
        if !as_before || !pass.pinned || skipped && pass.rows > 1 {
            BufferAssumption::mark(&mut rec.borrow_mut().buffer_assumption, HELD_ROW, FieldSet::All);
        }
        Ok(())
    }
}

//! The note a record variable holds after a Blob went into one of its fields by assignment, while nothing else happened to
//! the variable: what `CalcFields` then does with the value that is not saved. al-vm `records/assigned_blob.rs` owns the rule
//! and writes, reads and ends the note.

use crate::stream::{AssignedWrite, BlobBuf, BlobCell, BlobRef};
use std::sync::Weak;

/// What the measured `CalcFields` of the assigned field does (corpus:"LT BACF Matrix", corpus:"LT BACF Neighbors").
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AssignedCell {
    /// The value went over the Blob of the row the variable holds: `CalcFields` keeps it while the Blob of that row is empty.
    /// `then_write`: also after one `WriteText` into the assigned value.
    OverRow { then_write: bool },
    /// No assignment: a stream may write into the empty Blob of the row the variable holds, read without `CalcFields`, and
    /// `CalcFields` keeps the one write while the Blob of that row is empty.
    Stream,
    /// The value went into a record that holds no row: `CalcFields` finds none and empties the Blob.
    NoRow,
}

/// One assigned Blob (see the module).
#[derive(Debug)]
pub struct AssignedBlob {
    /// The buffer the field got. The note is over once the field holds another one.
    buffer: Weak<BlobCell>,
    /// Its `BlobBuf::content_edits` then.
    edits: u32,
    pub cell: AssignedCell,
    /// The session's commit and rollback counts at the assignment.
    pub moment: (u64, u64),
}

impl AssignedBlob {
    pub fn new(buffer: &BlobRef, cell: AssignedCell, moment: (u64, u64)) -> AssignedBlob {
        AssignedBlob {
            buffer: std::sync::Arc::downgrade(buffer),
            edits: buffer.borrow().content_edits,
            cell,
            moment,
        }
    }

    /// Whether `b` is the buffer the assignment stored.
    pub fn is_of(&self, b: &BlobRef) -> bool {
        std::ptr::eq(self.buffer.as_ptr(), std::sync::Arc::as_ptr(b))
    }

    /// Whether `b`, the noted buffer, holds what the cell measures: the assigned value, that value after one `WriteText`, or
    /// one `WriteText` alone.
    pub fn holds_measured_value(&self, b: &BlobRef) -> bool {
        let b = b.borrow();
        let unedited = b.content_edits == self.edits;
        match self.cell {
            AssignedCell::Stream => !unedited && one_write_over_empty(&b),
            AssignedCell::OverRow { then_write: true } if !unedited => {
                b.line_breaks.one_text_write_over_content(b.content_edits)
            }
            AssignedCell::OverRow { .. } | AssignedCell::NoRow => unedited,
        }
    }
}

/// Whether one stream write made what `b` holds out of an empty Blob, and `b` is no assigned copy.
pub fn one_write_over_empty(b: &BlobBuf) -> bool {
    b.written
        && b.written_base.as_deref() == Some(&[])
        && b.assigned_write == AssignedWrite::No
        && b.line_breaks.one_text_write(b.content_edits)
}

/// The [`AssignedBlob`] of a record variable, if any. `Clone` gives none: a copy of a record state (a record passed by value,
/// `:=`, xRec, a Variant's record) is not the variable the value went into.
#[derive(Debug, Default)]
pub struct AssignedBlobNote {
    pub note: Option<Box<AssignedBlob>>,
    /// How many record methods of the variable but `CalcFields` run right now: code that sees it above 0 is a trigger or an
    /// event of the variable's own Insert, Modify, Delete, Rename or Validate.
    pub running: u32,
    /// The variable is the `Rec` or `xRec` of a page.
    pub of_page: bool,
}

impl AssignedBlobNote {
    /// What is known of the variable itself, for a state put back into that same variable (al-vm `run_restore.rs`).
    pub fn without_note(&self) -> Self {
        AssignedBlobNote {
            note: None,
            running: self.running,
            of_page: self.of_page,
        }
    }
}

impl Clone for AssignedBlobNote {
    fn clone(&self) -> Self {
        AssignedBlobNote::default()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A copy of a record state must not carry the note: the buffer in the copy may still be the noted one.
    #[test]
    fn a_copy_of_the_record_state_has_no_note() {
        let blob = BlobRef::default();
        let note = AssignedBlob::new(&blob, AssignedCell::NoRow, (0, 0));
        assert!(note.is_of(&blob) && note.holds_measured_value(&blob) && !note.is_of(&BlobRef::default()));
        let held = AssignedBlobNote {
            note: Some(Box::new(note)),
            ..Default::default()
        };
        assert!(held.clone().note.is_none());
    }
}

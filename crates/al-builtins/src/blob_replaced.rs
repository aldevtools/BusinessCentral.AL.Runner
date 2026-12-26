//! How the buffer of a Blob field came into its record field since the last save or fetch (`BlobBuf::replaced`): what tells a
//! value nobody saved from a stored one, and whether a temporary record still shares the buffer with its row. Read by al-vm
//! `records/blob_in_hand.rs` (`CalcFields`, assumption `blob-calcfields-by-stored-row`).

use crate::assumptions::{Assumption, assume};
use crate::stream::{BlobCell, BlobRef};

/// Whether a buffer took the place of another one in its record field since the last save or fetch (`BlobBuf::replaced`).
#[derive(Debug, Default, Clone)]
pub enum Replaced {
    #[default]
    No,
    /// The record holds it apart from the row under its key: `CalcFields` loaded it, or a temporary record went apart from its row
    /// ([`part`]). A value assigned after it does not reach the row.
    Own,
    /// The record's own Insert or Modify stored its content. In BC a record that takes it over keeps the value at `CalcFields`, but
    /// its Modify does not store it (corpus PR 2866, `InsertedTemporaryRecord_*`): not served, also not after a move.
    Saved,
    /// A move put it there.
    Yes,
    /// `Target.Field := Source` of a temporary record put it there, in place of the buffer `row` (the first one of a chain),
    /// which the row holds. `kept`: the record and the row went apart since, and this buffer, the record's one until then, stands
    /// for the row's Blob. A stream opened on it before still writes there, one opened after writes into the record's buffer only
    /// (tests CalcFields_WriteAfterSplit_* and CalcFields_StreamAcrossSplit_* of codeunit "REC CalcFields Writer Tests", corpus
    /// PR 2900, open).
    Assigned {
        row: std::sync::Weak<BlobCell>,
        kept: Option<BlobRef>,
    },
    /// The row of a temporary record holds a value assigned before this one, which the runtime did not store, or two rows hold
    /// the buffer.
    Unserved,
}

/// The record whose field holds `b` goes apart from its temporary row. An assigned value stays in `b`, for the row and the streams
/// opened before, and the field gets the copy returned here. `known`: how many references to `b` the caller holds, the field's
/// one included.
pub fn part(b: &BlobRef, known: usize) -> Option<BlobRef> {
    let row = match &b.borrow().replaced {
        Replaced::Assigned { row, kept: None } => Some(row.clone()),
        _ => None,
    };
    let Some(row) = row else {
        let state = &mut b.borrow_mut().replaced;
        if matches!(state, Replaced::No) {
            *state = Replaced::Own;
        }
        return None;
    };
    // Both buffers have the same content now, so only a stream opened before can tell them apart.
    if std::sync::Arc::strong_count(b) > known && b.borrow().line_breaks.stream_opened() {
        assume(Assumption::BlobCalcFieldsByStoredRow);
    }
    let mut copy = b.borrow().clone();
    copy.shared_pos = None;
    copy.replaced = Replaced::Assigned {
        row,
        kept: Some(b.clone()),
    };
    Some(std::sync::Arc::new(BlobCell::new(copy)))
}

impl Replaced {
    /// A save stored the buffer. A temporary record and its row still share an empty one, content is copied to the row.
    pub fn saved(&mut self, empty: bool) {
        *self = match self {
            Replaced::No if empty => Replaced::No,
            Replaced::Assigned { .. } | Replaced::Unserved if empty => Replaced::Unserved,
            _ if empty => Replaced::Own,
            _ => Replaced::Saved,
        };
    }
}

//! How the buffer of a Blob field came into its record field since the last save or fetch (`BlobBuf::replaced`): what tells a
//! value nobody saved from a stored one, and whether a temporary record still shares the buffer with its row. Read by al-vm
//! `records/blob_in_hand.rs` (`CalcFields`, assumption `blob-calcfields-by-stored-row`).

use crate::stream::BlobCell;

/// Whether a buffer took the place of another one in its record field since the last save or fetch (`BlobBuf::replaced`).
#[derive(Debug, Default, Clone)]
pub enum Replaced {
    #[default]
    No,
    /// The record holds it apart from the row under its key: `CalcFields` loaded it, or a temporary record went apart from its row
    /// ([`Replaced::cut`]). A value assigned after it does not reach the row.
    Own,
    /// The record's own Insert or Modify stored its content. In BC a record that takes it over keeps the value at `CalcFields`, but
    /// its Modify does not store it (corpus PR 2866, `InsertedTemporaryRecord_*`): not served, also not after a move.
    Saved,
    /// A move put it there.
    Yes,
    /// `Target.Field := Source` of a temporary record put it there, in place of the buffer `row` (the first one of a chain),
    /// which the row holds. `kept`: the record and the row went apart since, and this is the content the row keeps, whatever a
    /// stream writes into the record's buffer after that (tests
    /// CalcFields_WriteAfterSplit_* of codeunit "REC CalcFields Writer Tests", corpus PR 2900, open).
    Assigned {
        row: std::sync::Weak<BlobCell>,
        kept: Option<std::sync::Arc<Vec<u8>>>,
    },
    /// The row of a temporary record holds a value assigned before this one, which the runtime did not store, or two rows hold
    /// the buffer.
    Unserved,
}

impl Replaced {
    /// The record and its temporary row no longer share the buffer, which holds `content`.
    pub fn cut(&mut self, content: &[u8]) {
        match self {
            Replaced::No => *self = Replaced::Own,
            Replaced::Assigned { kept, .. } => {
                kept.get_or_insert_with(|| std::sync::Arc::new(content.to_vec()));
            }
            Replaced::Own | Replaced::Saved | Replaced::Yes | Replaced::Unserved => {}
        }
    }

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

//! The copy of a stored row's Blob that a record gets. The store shares a row's Blob objects with its snapshots and with
//! the install baseline of every test thread (ADR-069 risk 1), so a row that goes into a record takes copies first: a
//! read through `Session::copy_blob_db_row`, a row-by-row write through [`own_row_blobs`].

use crate::Session;
use crate::records::Rec;
use al_builtins::stream::{BlobCell, BlobRef, copy_blob_db_row_of};
use al_builtins::value::Value;
use al_data::TableDef;

/// Replaces the Blobs of a stored `row` by the record's own before `rec` holds it, where the row does not come from a
/// read: `ModifyAll` and a row-by-row `DeleteAll`. Each copy keeps every mark of the stored buffer, so a trigger sees
/// what the stored row's own buffer shows, and what it writes stays out of that row. A temporary table's rows belong to
/// one session and stay the stored objects.
pub(crate) fn own_row_blobs(rec: &Rec, row: &mut [Value]) {
    if rec.borrow().temp_id.is_some() {
        return;
    }
    for v in row {
        if let Value::Blob(b) = v {
            let buf = b.borrow().clone();
            let saved = b.saved();
            *b = BlobRef::of(BlobCell::new(buf));
            b.set_saved(saved);
        }
    }
}

impl Session {
    /// Replaces the Blobs of a database row by the unloaded ones a record read from it holds: a read, and the `Rec` and
    /// `xRec` of a related row a `Rename` rewrote.
    pub(crate) fn database_row_blobs(&self, t: &TableDef, row: &mut [Value]) {
        for (pos, v) in row.iter_mut().enumerate() {
            if let Value::Blob(b) = v {
                // A row an Insert stored with no Blob through the assumption (`records/blob_saves.rs`): its read is flagged.
                if b.borrow().never_loaded_insert {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlobNeverLoadedNotStored);
                }
                *b = self.copy_blob_db_row(t, pos, b);
            }
        }
    }

    /// The unloaded copy of a stored row's Blob field `pos`, marked when the field says `Compressed = false`: its stored size is then the
    /// content's (corpus:"LT BSS Probe" StoredSize_*_Result).
    pub(crate) fn copy_blob_db_row(&self, t: &TableDef, pos: usize, b: &BlobRef) -> BlobRef {
        let uncompressed = self
            .field_property(t, pos, "Compressed")
            .is_some_and(|v| v.trim().eq_ignore_ascii_case("false"));
        copy_blob_db_row_of(b, uncompressed)
    }
}

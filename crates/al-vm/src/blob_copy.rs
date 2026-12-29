//! The copy of a stored row's Blob that a record gets. The store shares a row's Blob objects with its snapshots and with
//! the install baseline of every test thread (ADR-069 risk 1), so a row that goes into a record takes copies first.

use crate::Session;
use crate::records::Rec;
use al_builtins::stream::{BlobRef, copy_blob_db_row_of};
use al_builtins::value::Value;
use al_data::TableDef;

impl Session {
    /// Replaces the Blobs of a stored `row` by the record's own copies before `rec` holds it: every place that puts a row
    /// of the store into a record calls this. A temporary table's rows hold the record's own Blob objects (`load`).
    pub(crate) fn own_row_blobs(&self, t: &TableDef, rec: &Rec, row: &mut [Value]) {
        if rec.borrow().temp_id.is_some() {
            return;
        }
        for (pos, v) in row.iter_mut().enumerate() {
            if let Value::Blob(b) = v {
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

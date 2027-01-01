//! A Record converted to a RecordRef: assigned to a RecordRef variable or passed to a by-value RecordRef parameter. The RecordRef
//! holds a copy of the record's table, buffer, filters, key and current row, not shared afterwards: a change through the ref does
//! not reach the record and one to the record does not reach the ref (corpus:"LT CX Variants"/RecordToRecordRef_Implicit
//! RecordToRecordRef_Implicit: `assigned` and `param` `85482|2|2`, `assigned_filters` `Id: 2..3`, `record_after_ref_change` `two`,
//! `ref_after_record_change` `changed`). A temporary record, or one whose buffer carries an unpinned state, is not pinned and refused.

use crate::describe::Describe;
use crate::library_kind::LibraryKind;
use crate::native::Signal;
use crate::stream::BlobRef;
use crate::value::{LibraryValue, RecordState, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// The RecordRef a Record `v` converts to.
#[cold]
pub fn record_into_recordref(v: &Value) -> Result<Value, Signal> {
    let Value::Record(rec) = v else {
        return Err(Signal::unsupported(format!(
            "conversion of {} to RecordRef",
            v.describe()
        )));
    };
    let rec = rec.borrow();
    if rec.temporary || rec.unpinned_buffer.is_some() {
        return Err(Signal::unsupported(format!(
            "conversion of a temporary Record, or one in an unpinned state, of table object {} to RecordRef (not pinned)",
            rec.table
        )));
    }
    // No case measures a loaded or written Blob here: the ref and the record keep one buffer.
    let copy = recordref_copy(&rec, BlobRef::clone);
    Ok(Value::Library(
        LibraryKind::RecordRef,
        Rc::new(RefCell::new(LibraryValue::RecordRef(Rc::new(RefCell::new(copy))))),
    ))
}

/// The record a RecordRef holds when it takes a copy of `rec` (a conversion, RecordRef.GetTable), its Blobs as
/// [`own_blobs`] copies them with `own`. The ref's SecurityFiltering() reads Validated, also when the record was declared with or set to
/// another value (corpus:"LT SF Flow"/SF_RecordRef). Microsoft code reads it: Sales-Post, Purch.-Post and Service-Post call
/// `GetLastEntryNo` on their `[SecurityFiltering(SecurityFilter::Ignored)] GLEntry` in LockTables (legacy posting with
/// Automatic Cost Posting), and Find Record Management.FindLastEntryIgnoringSecurityFilter reads `RecRef.SecurityFiltering`
/// of the RecordRef it took through a Variant.
pub fn recordref_copy(rec: &RecordState, own: fn(&BlobRef) -> BlobRef) -> RecordState {
    let mut copy = rec.transfer(crate::marks::Transfer::RecordRefGetTable);
    copy.crm_opened.into_new_record();
    own_blobs(&mut copy, own);
    copy.security_filtering = 0;
    copy.security_filtering_unpinned = false;
    copy
}

/// The Blobs of a record copy. A Blob the record read from the database without `CalcFields` gets its own buffer and stays
/// unloaded: a `CalcField` through the ref loads that copy and leaves the record's Blob unloaded
/// (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_TempBlobToRecord_Modify, `Temp Blob`.FromRecord, 'row after from record').
/// Any other is copied by `own`: [`proven_own_content`](crate::blob_copies::proven_own_content) where the pinned corpus covers
/// the route, [`own_content`](crate::blob_copies::own_content) where `blob-compare-record-states` does, and `BlobRef::clone`,
/// which shares the buffer, on a route that neither covers.
pub fn own_blobs(copy: &mut RecordState, own: fn(&BlobRef) -> BlobRef) {
    // A shared buffer holds no Blob (`Fields`); walking it mutably would only copy it.
    if copy.fields.is_shared() {
        return;
    }
    for v in &mut copy.fields {
        if let Value::Blob(b) = v {
            let (unloaded, uncompressed) = {
                let b = b.borrow();
                (b.db_row && !b.loaded, b.uncompressed)
            };
            *b = match unloaded {
                true => crate::stream::copy_blob_db_row_of(b, uncompressed),
                false => own(b),
            };
        }
    }
}

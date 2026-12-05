//! A Record converted to a RecordRef: assigned to a RecordRef variable or passed to a by-value RecordRef parameter. The RecordRef
//! holds a copy of the record's table, buffer, filters, key and current row, not shared afterwards: a change through the ref does
//! not reach the record and one to the record does not reach the ref (corpus:"LT CX Variants"/RecordToRecordRef_Implicit
//! RecordToRecordRef_Implicit: `assigned` and `param` `85482|2|2`, `assigned_filters` `Id: 2..3`, `record_after_ref_change` `two`,
//! `ref_after_record_change` `changed`). A temporary record (declared `temporary`, or of a TableType = Temporary table) converts
//! the same way, and the RecordRef is temporary and shares the record's temporary table (`temp_id`), as RecordRef.GetTable does:
//! open corpus PR 1889 (al-runner issue 10180), recordref-fieldref/recordref/RecordToRecordRefTemp.al:258-495 (assignment, a
//! by-value parameter and GetTable give the same results), :535-725 (empty record, inserts through the ref, key, sort order and
//! marks), BC 27.5, 28.5 and 29.0; served through the assumption entry `temporary-record-into-recordref`. A record whose buffer
//! carries an unpinned state is not pinned and refused.

use crate::describe::Describe;
use crate::library_kind::LibraryKind;
use crate::native::Signal;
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
    if rec.unpinned_buffer.is_some() {
        return Err(Signal::unsupported(format!(
            "conversion of a Record in an unpinned state, of table object {} to RecordRef (not pinned)",
            rec.table
        )));
    }
    if rec.temporary {
        crate::assumptions::assume(crate::assumptions::Assumption::TemporaryRecordIntoRecordref);
    }
    let copy = recordref_copy(&rec);
    Ok(Value::Library(
        LibraryKind::RecordRef,
        Rc::new(RefCell::new(LibraryValue::RecordRef(Rc::new(RefCell::new(copy))))),
    ))
}

/// The record a RecordRef holds when it takes a copy of `rec` (a conversion, RecordRef.GetTable): its own Blobs
/// ([`own_unloaded_blobs`]). The ref's SecurityFiltering() reads Validated, also when the record was declared with or set to
/// another value (corpus:"LT SF Flow"/SF_RecordRef). Microsoft code reads it: Sales-Post, Purch.-Post and Service-Post call
/// `GetLastEntryNo` on their `[SecurityFiltering(SecurityFilter::Ignored)] GLEntry` in LockTables (legacy posting with
/// Automatic Cost Posting), and Find Record Management.FindLastEntryIgnoringSecurityFilter reads `RecRef.SecurityFiltering`
/// of the RecordRef it took through a Variant.
pub fn recordref_copy(rec: &RecordState) -> RecordState {
    let mut copy = rec.clone();
    own_unloaded_blobs(&mut copy);
    copy.security_filtering = 0;
    copy.security_filtering_unpinned = false;
    copy
}

/// A Blob of a stored row whose bytes were not read yet gets its own copy, so the copy and the record do not share it (as
/// RecordRef.GetTable does).
pub fn own_unloaded_blobs(copy: &mut RecordState) {
    // A shared buffer holds no Blob (`Fields`); walking it mutably would only copy it.
    if copy.fields.is_shared() {
        return;
    }
    for v in &mut copy.fields {
        if let Value::Blob(b) = v {
            let unloaded = {
                let b = b.borrow();
                b.db_row && !b.loaded
            };
            if unloaded {
                *b = crate::stream::copy_blob_db_row(b);
            }
        }
    }
}

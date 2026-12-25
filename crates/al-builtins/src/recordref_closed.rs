//! A RecordRef that is not open: one never opened (`LibraryValue::Empty`), one closed (`LibraryValue::ClosedRecordRef`, set by
//! `RecordRef.Close` in al-vm `refs.rs`, and by an `Open` that raised or a `Get` that left a ref never opened not open, al-vm
//! `unopened_refs.rs` `after_open_attempt`) or one emptied by `Clear` or `Open(0)` (`LibraryValue::EmptiedRef`, [`cleared`] and
//! `after_open_attempt`). Every place that answers a RecordRef that is not open answers all of them alike, except the members the
//! corpus measured only in some of these states (al-vm `unopened_refs.rs`); [`ClosedBy`] says how a closed one came to be so.
//!
//! a RecordRef that is not open, never opened (`LibraryValue::Empty`) or closed
//! (`LibraryValue::ClosedRecordRef`, set by `RecordRef.Close`).

use crate::library_kind::LibraryKind;
use crate::value::{EmptiedRef, LibraryValue};

/// What left a RecordRef not open ([`LibraryValue::ClosedRecordRef`]). The corpus measured each named state on its own
/// (corpus:"LT RUO Probe"/MakeState, corpus:"LT RUO Closed KeyIndex Tests", corpus:"LT UH RecordRef After Calls"/Try), so al-vm
/// `unopened_refs.rs` serves a member only in the states it was measured in.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ClosedBy {
    /// `Close` of an open RecordRef that was not temporary and named no company, whatever table it held and however it was
    /// opened (`Open`, `GetTable`, `Get`): `Close` drops all of that.
    Close,
    /// `Close` of a RecordRef never opened.
    CloseOfNeverOpened,
    /// `Close` of a RecordRef never opened, then an `Open(0)` that raised nothing.
    CloseOfNeverOpenedThenOpenZero,
    /// An `Open` of a table that does not exist, on a RecordRef never opened.
    OpenOfMissingTable,
    /// A `Get` of a blank RecordId that answered false, on a RecordRef never opened.
    GetOfBlankRecordId,
    /// A `Get` of a RecordId whose row does not exist that answered false, on a RecordRef never opened.
    GetOfMissingRow,
    /// Any other sequence.
    Other,
}

/// Whether a RecordRef handle holds no open record: never opened, closed, or emptied.
pub fn not_open(l: &LibraryValue) -> bool {
    matches!(
        l,
        LibraryValue::Empty
            | LibraryValue::ClosedRecordRef(_)
            | LibraryValue::EmptiedRef(
                EmptiedRef::ClearedOpenRecordRef
                    | EmptiedRef::ZeroOpenedRecordRef
                    | EmptiedRef::ZeroOpenedOtherForm
                    | EmptiedRef::OtherRecordRef
            )
    )
}

/// What `Clear` leaves in a new handle for the RecordRef (`record_ref`) or KeyRef that held `old`: a RecordRef that was open and
/// a KeyRef that held a key are the states corpus PR 1411 measured (corpus:"LT UH RecordRef After Calls"); any other is
/// kept apart from them.
pub fn cleared(record_ref: bool, old: &LibraryValue) -> LibraryValue {
    LibraryValue::EmptiedRef(match (record_ref, old) {
        (true, LibraryValue::RecordRef(_)) => EmptiedRef::ClearedOpenRecordRef,
        (true, _) => EmptiedRef::OtherRecordRef,
        (false, LibraryValue::KeyRef(..)) => EmptiedRef::ClearedAssignedKeyRef,
        (false, _) => EmptiedRef::OtherKeyRef,
    })
}

/// The handle a variable assigned from the KeyRef or FieldRef handle `h` of type `kind` gets, where the corpus measured members only
/// on the variable that was cleared or never assigned itself: the copy gets a handle of its own in another state. A KeyRef cleared
/// after it held a key: corpus:"LT UH RecordRef After Calls"/TryKeyRef `TryKeyRef`. A FieldRef never assigned:
/// corpus:"LT FrU Unassigned Filters"/TryMember. `None`: any other handle is assigned as it is.
pub fn ref_assigned_copy(kind: &LibraryKind, h: &LibraryValue) -> Option<LibraryValue> {
    let state = match (kind, h) {
        (LibraryKind::KeyRef, LibraryValue::EmptiedRef(EmptiedRef::ClearedAssignedKeyRef)) => EmptiedRef::OtherKeyRef,
        (LibraryKind::FieldRef, LibraryValue::Empty) => EmptiedRef::FieldRef,
        _ => return None,
    };
    Some(LibraryValue::EmptiedRef(state))
}

/// Whether a FieldRef handle holds no field: never assigned, or emptied.
pub fn fieldref_unassigned(l: &LibraryValue) -> bool {
    matches!(l, LibraryValue::Empty | LibraryValue::EmptiedRef(EmptiedRef::FieldRef))
}

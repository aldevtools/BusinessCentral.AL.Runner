//! `=` and `<>` of two Blob values (`FieldRef.Value` of a Blob field; two Blob fields of records or two Variants do not compile:
//! tests/must-not-compile/cases/2555-blob-field-compare-direct.al, 0502-variant-comparison-operators.al; `<` between two FieldRef
//! values does not either, 2556-fieldref-value-ordered-compare.al).
//!
//! One rule. A value in a record variable has content or not, and shows its bytes, the stored row, or both:
//!
//! | value | bytes | stored row |
//! |---|---|---|
//! | read with Get, the copy a record assignment made, `FieldRef.Value` of such a Blob with content (`unread_content`) | no | yes |
//! | loaded: `CalcFields`, a stream write, a fresh record, `TransferFields` | yes | no |
//! | loaded when this variable's `Insert` or `Modify` stored it (no write or `CalcFields` since), also in the copy a record assignment or a measured `RecordRef` transfer made | yes | yes |
//!
//! | two values | equal |
//! |---|---|
//! | one has content, the other none | never |
//! | neither has content | always |
//! | both have content and both show bytes (two saved values too) | when the bytes are |
//! | both have content, both show the stored row and one shows no bytes | always: rows `abc` and `xyz` too |
//! | both have content, one shows only bytes and the other only the row | never |
//!
//! Measured: every pair of 17 record states in both directions, and nine temporary states against five database states
//! (corpus-pr2448:"LT Y49 Blob Compare", BC 28.5). The rows about content and bytes that main already served are pinned
//! (corpus:"LT Y49 Blob Compare"/BlobCmp_FieldRef_CopyInVariable, corpus:"LT Y49 Blob Compare"/BlobCmp_FieldRef_DifferentRows,
//! corpus:"LT Y49 Blob Compare"/BlobCmp_FieldRef_TempAgainstStored, corpus:"LT Y49 Blob Compare"/BlobCmp_FieldRef_BothEmpty).
//! An answer that differs from the one without the save state (`without_save_state`; an empty value that shows only bytes
//! against one that shows only the row, and a saved value against the row, among them) runs under
//! `blob-compare-record-states` (the save shapes: corpus-pr2467:"LT Y49 Blob Compare Saves"; a `Rename` and `Media` are not
//! marked here; what ends the saved state: `blob_transfer::written_into_field`). The saved state is the slot's
//! (`BlobRef::saved`), not the buffer's: two variables that hold one buffer each have their own.

use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::stream::{BlobBuf, BlobRef};
use std::cmp::Ordering;

/// What a comparison sees of a Blob in a record variable (the first table of the module header).
struct Seen {
    content: bool,
    bytes: Option<Vec<u8>>,
    /// The value stands for the stored row's content.
    row: bool,
    /// The bytes are those of a loaded Blob a record assignment copied: they show, not the stored row (corpus PR 2467).
    copied_loaded: bool,
}

fn seen(b: &BlobRef) -> Result<Seen, Signal> {
    let saved = b.saved();
    let buf: &BlobBuf = &b.borrow();
    if buf.render_pending.is_some() {
        return Err(Signal::Unsupported(
            "comparison of a Blob that holds a rendered report (ADR-040)".into(),
        ));
    }
    let loaded = !buf.unread_content && buf.loaded;
    Ok(Seen {
        content: buf.unread_content || !buf.bytes.is_empty(),
        bytes: loaded.then(|| buf.bytes.clone()),
        row: !loaded || saved,
        copied_loaded: loaded && buf.refetch,
    })
}

/// The answer of the rule before the save state was known: a loaded value showed its bytes, a copy of one and an unread value
/// only whether they have content. `None` where it refused (an empty loaded Blob against an empty one that is not loaded).
fn without_save_state(x: &Seen, y: &Seen) -> Option<bool> {
    let bytes = |v: &Seen| v.bytes.clone().filter(|_| !v.copied_loaded);
    match (bytes(x), bytes(y)) {
        (Some(a), Some(b)) => Some(a == b),
        (None, None) => Some(x.content == y.content),
        (Some(b), None) if b.is_empty() && !y.content => None,
        (None, Some(b)) if b.is_empty() && !x.content => None,
        _ => Some(false),
    }
}

/// `Equal` or `Less` (an order of two Blobs does not compile). An answer that differs from [`without_save_state`] comes from
/// `blob-compare-record-states`; where the two agree nothing is assumed.
pub(crate) fn compare(a: &BlobRef, b: &BlobRef) -> Result<Ordering, Signal> {
    let (x, y) = (seen(a)?, seen(b)?);
    let equal = match (x.content, y.content, &x.bytes, &y.bytes) {
        (false, false, ..) => true,
        (true, true, Some(bytes_x), Some(bytes_y)) => bytes_x == bytes_y,
        (true, true, ..) => x.row && y.row,
        _ => false,
    };
    if without_save_state(&x, &y) != Some(equal) {
        assume(Assumption::BlobCompareRecordStates);
    }
    Ok(if equal { Ordering::Equal } else { Ordering::Less })
}

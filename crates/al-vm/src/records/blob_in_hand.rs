//! `CalcFields` of a Blob field that holds something already: whether the value in hand stays or the row is read. The one owner of
//! that rule (al-runner issue 11730); `Session::load_blobs` asks it.
//!
//! BC decides by the stored row, not by how the value came into the record: the row's Blob is empty, the value in hand stays;
//! it holds content, the row is read; there is no row, the Blob becomes empty ([`by_stored_row`], assumption
//! `blob-calcfields-by-stored-row`). [`by_its_marks`] holds what is pinned without it. Once the probe is pinned it goes, with
//! the marks `BlobBuf::assigned_unsaved` and `BlobBuf::assigned_write` that only it reads.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::stream::{AssignedWrite, BlobBuf, BlobRef, Replaced};
use al_builtins::stream_live_view::left_for;
use al_builtins::value::DirtyBase;

/// What `CalcFields` does with the Blob in hand.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum InHand {
    Keeps,
    /// The Blob becomes the row's, or empty when there is no row.
    ReadsRow,
    /// There is no row: the record gets a new empty Blob, and a stream opened before keeps the old one.
    NewEmpty,
    /// The value stays, and the record goes apart from its temporary row, which has the value too (`blob_replaced::part`).
    Parts,
    /// The Blob becomes the content a temporary row kept when the record went apart from it (`Replaced::Assigned`).
    ReadsKept,
}

/// What the marks of the buffer alone say: the pinned cells below, and else what the runtime did before the rule. `None`: it
/// refuses. `keeps_content`: the buffer holds content no row read replaces; `stale`: another variable changed the row's Blob
/// since. [`by_stored_row`] corrects it.
pub(super) fn by_its_marks(
    r: &RecordState,
    buf: &BlobBuf,
    row: Option<&Value>,
    keeps_content: bool,
    stale: bool,
) -> Option<InHand> {
    let stored = row.is_some();
    // An assigned Blob that nothing saved or wrote since is kept, as an unsaved stream write is, when the stored row's Blob is
    // empty (al-runner issue 7961; corpus:"LT BACF Matrix"/Assign_Ins_FromTmpIns).
    let stored_empty = matches!(row, Some(Value::Blob(src)) if src.borrow().bytes.is_empty());
    if keeps_content && stored_empty && buf.assigned_unsaved {
        return Some(InHand::Keeps);
    }
    // Pinned: corpus:"LT Blob CalcFields Stale" (empty, loaded-earlier and unsaved-write buffers).
    if stale || !keeps_content {
        return Some(InHand::ReadsRow);
    }
    // Pinned: corpus:"LT Blob Write Then Copy" (Stored_*), the unsaved write survives the copy.
    if buf.refetch && buf.written {
        return Some(if stored { InHand::Keeps } else { InHand::ReadsRow });
    }
    if !stored && r.inserted {
        return Some(InHand::ReadsRow);
    }
    // An assigned copy of an in-memory write in a record never inserted and without filters reads empty
    // (streams/BlobCopyNeighbors.al:3102-3134, :3311-3316, `AssignedNeverInserted`; no cell sets a filter).
    match buf.assigned_write {
        AssignedWrite::NeverInsertedEmpties if !stored && r.filters.is_empty() => Some(InHand::ReadsRow),
        AssignedWrite::NeverInsertedEmpties | AssignedWrite::Unmeasured if !stored => None,
        _ => Some(InHand::Keeps),
    }
}

/// `CalcFields` of the Blob in hand `buf` over the Blob `row` of the stored row (`None`: no row under the key). BC looks at the row
/// alone: no row empties the Blob, content replaces it, an empty Blob leaves what is in hand. `marks` is the answer of
/// [`by_its_marks`]; the assumption is marked only where the row changes it. A stream or another record that
/// holds the buffer too shows whether the record got a new one.
///
/// The answer of the marks stays where the rule is not served:
/// - a buffer in the mark of another rule (a report not rendered, a `File`, .NET, a Blob an Insert did not store);
/// - a Blob the variable's own Insert or Modify saved, while another variable emptied the row, or that another record
///   took over from it. BC keeps it as well, but the next Modify does not store it, and the runtime's would;
/// - a value assigned to a temporary record over an earlier one its row holds, or after a second row (`Replaced::Unserved`).
pub(super) fn by_stored_row(
    r: &RecordState,
    pos: usize,
    cell: &BlobRef,
    row: Option<&Value>,
    marks: Option<InHand>,
) -> Result<InHand, Signal> {
    let buf = &*cell.borrow();
    // The caller and the record hold it. Another holder can tell whether it was emptied when it has content or a stream was opened.
    let known = 1 + r.blob_copies_of(pos, cell);
    let shared =
        std::sync::Arc::strong_count(cell) > known && (buf.line_breaks.stream_opened() || !buf.bytes.is_empty());
    let rule = if other_rule(buf) { None } else { row_says(r, buf, row) };
    let same = match (rule, row) {
        (Some(InHand::NewEmpty), _) => buf.bytes.is_empty() || marks == Some(InHand::ReadsRow),
        (Some(InHand::ReadsKept), _) => false,
        (_, Some(Value::Blob(b))) => b.borrow().bytes == buf.bytes && (buf.loaded || buf.bytes.is_empty()),
        _ => buf.bytes.is_empty(),
    };
    match (marks, rule) {
        (Some(marks), None) => Ok(marks),
        (Some(marks), Some(rule)) if marks == rule => Ok(marks),
        // The record's answer is the same; whatever else holds the old buffer is marked where it shows the difference
        // (`stream_live_view::left_for`).
        (Some(InHand::Keeps), Some(InHand::Parts)) => Ok(InHand::Parts),
        (Some(_), Some(InHand::NewEmpty)) if same && shared => Ok(InHand::NewEmpty),
        (Some(marks), Some(_)) if same => Ok(marks),
        (_, Some(rule)) => {
            assume(Assumption::BlobCalcFieldsByStoredRow);
            Ok(rule)
        }
        (None, None) => Err(Signal::unsupported(
            "CalcFields of a Blob assigned from an in-memory write, in a record never inserted, outside the measured shape (not pinned)",
        )),
    }
}

/// [`InHand::NewEmpty`]: the record gets a new buffer in the place of `old`, in the snapshots its own methods compare with too.
pub(super) fn new_empty(r: &mut RecordState, pos: usize, old: &BlobRef) -> BlobRef {
    let new = al_builtins::stream::copy_for_assignment(old);
    left_for(old, &new);
    let (base, alt) = match &mut r.is_dirty_base {
        DirtyBase::Row { base, alt, .. } => (Some(base), alt.as_mut()),
        _ => (None, None),
    };
    let snapshots = [r.dirty_base.as_mut(), r.last_modify.as_mut(), base, alt];
    let rows = snapshots.into_iter().flatten().map(Vec::as_mut_slice);
    for row in rows.chain([&mut r.fields[..]]) {
        if let Some(Value::Blob(b)) = row.get_mut(pos)
            && std::sync::Arc::ptr_eq(b, old)
        {
            *b = new.clone();
        }
    }
    new
}

/// The content [`InHand::ReadsKept`] reads.
pub(super) fn kept(buf: &BlobBuf) -> Vec<u8> {
    match &buf.replaced {
        Replaced::Assigned { kept: Some(kept), .. } => kept.borrow().bytes.clone(),
        _ => Vec::new(),
    }
}

/// A buffer in the mark of another rule.
fn other_rule(b: &BlobBuf) -> bool {
    b.render_pending.is_some()
        || b.file
        || b.dotnet_view != 0
        || b.dotnet_rewritten
        || b.unread_content
        || b.never_loaded_insert
}

/// The rule of [`by_stored_row`]. `None`: not served.
fn row_says(r: &RecordState, buf: &BlobBuf, row: Option<&Value>) -> Option<InHand> {
    let stored = match row {
        // The buffer of a temporary record is emptied in place: a stream opened before still belongs to the field
        // (`CalcFields_UnsavedBlob_OutStreamOpenedBefore_Temporary` of the probe).
        None if r.temporary => return Some(InHand::ReadsRow),
        None => return Some(InHand::NewEmpty),
        Some(Value::Blob(stored)) => stored,
        Some(_) => return None,
    };
    if other_rule(&stored.borrow()) {
        return None;
    }
    // A temporary row inserted with an empty Blob and the record share one buffer, and a value assigned to the record goes into
    // it: the row holds the value in hand as long as it holds the buffer the assignment replaced. A row that another variable
    // saved since has a new buffer and is read, as before the rule, although BC keeps the value.
    if r.temporary {
        return match &buf.replaced {
            Replaced::Unserved => None,
            Replaced::Assigned { row, kept } if std::ptr::eq(row.as_ptr(), std::sync::Arc::as_ptr(stored)) => {
                Some(match kept {
                    None => InHand::Parts,
                    Some(kept) if kept.borrow().bytes == buf.bytes => InHand::Keeps,
                    Some(_) => InHand::ReadsKept,
                })
            }
            _ => Some(InHand::ReadsRow),
        };
    }
    if !stored.borrow().bytes.is_empty() {
        return Some(InHand::ReadsRow);
    }
    // A Blob never loaded, the record's own or a source's, holds no value, whatever its bytes say.
    let unsaved = matches!(
        buf.replaced,
        Replaced::Yes | Replaced::Assigned { .. } | Replaced::Unserved
    );
    let in_hand = buf.db_row || unsaved;
    (buf.written || (buf.loaded && in_hand)).then_some(InHand::Keeps)
}

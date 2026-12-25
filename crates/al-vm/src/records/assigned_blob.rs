//! `CalcFields` of a Blob value that is not saved, over a row whose Blob is empty: the one owner of the cells of
//! corpus:"LT BACF Matrix" and corpus:"LT BACF Neighbors" (al-runner issue 11730). BC keeps the value in hand when the row's Blob
//! is empty, reads the row when it holds content, and empties the Blob when there is no row.
//!
//! An assignment is served from the facts of the source buffer, the target field and the record ([`assigned`]) and leaves a note
//! on the record variable (al-builtins `assigned_blob.rs`); so does CreateOutStream of an empty Blob a Get read. The note ends
//! at every record method but `CalcFields`, every other write into the record, a Commit and a rollback, none of which a cell
//! runs in between; what other variables do to the row does not end it
//! (corpus:"LT BACF Neighbors"/Assign_OtherVarModifiesField_ThenCalcFields).
//!
//! No note, so `Session::load_blobs` decides from the buffer alone, as it did before this rule: in a trigger or an event of the
//! variable's own record method, for the `Rec` of a page, for a source or a target field of another kind than
//! `FieldKind::Plain`, and for every state the cells do not hold. Its older branch for `BlobBuf::assigned_unsaved` keeps the
//! value of corpus:"LT BACF Matrix"/Assign_Ins_FromTmpIns in those places too.

use super::*;
use crate::blob_transfer::{BlobMove, FieldKind};
use al_builtins::assigned_blob::{AssignedBlob, AssignedCell, one_write_over_empty};
use al_builtins::stream::{AssignedWrite, BlobBuf, BlobRef};
use al_builtins::value::{ReadBy, VersionHow};

/// The measured sources: what the buffer of the assigned Blob holds.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Source {
    /// Content the Insert of a temporary record saved, read from that record (corpus:"LT BACF Lib"/AssignFrom, state tins).
    TemporaryRow,
    /// A copy of such content that a Variant or a RecordRef holds
    /// (corpus:"LT BACF Neighbors"/Assign_FromVariant_ThenCalcFields,
    /// corpus:"LT BACF Neighbors"/Assign_FromFieldRefValue_ThenCalcFields).
    TemporaryRowCopy,
    /// Content CalcFields loaded from a stored row, read from that record (state calc).
    LoadedRow,
    /// Content one `WriteText` wrote in memory, of a temporary record or not (states tmem and mem).
    Written,
}

/// The measured targets: what the field held before (corpus:"LT BACF Lib"/PrepareTarget).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Target {
    /// The empty Blob of a record variable that never held a row (noins).
    NoRow,
    /// The empty Blob the variable's Insert saved (ins).
    Inserted,
    /// Content one `WriteText` wrote over that Blob (dirty).
    Written,
    /// The empty Blob of a stored row a Get read, without CalcFields (getempty).
    UnreadEmpty,
    /// The Blob with content of a stored row a Get read, without CalcFields (old).
    UnreadContent,
    /// The empty Blob a temporary record inserted (temp).
    TemporaryEmpty,
}

/// A buffer in a mark of another rule, which no cell runs.
fn marked(b: &BlobBuf) -> bool {
    b.refetch
        || b.temp_row
        || b.uncompressed
        || b.file
        || b.dotnet_view != 0
        || b.dotnet_rewritten
        || b.render_pending.is_some()
        || b.unread_content
        || b.never_loaded_insert
        || b.first_write_truncates
        || b.assigned_write != AssignedWrite::No
}

/// The empty Blob of a stored row, read without CalcFields, after its first CreateOutStream (which truncates at the first
/// write) and before a write.
fn opened_unread_empty(b: &BlobBuf) -> bool {
    let opened = b.first_write_truncates && b.line_breaks.out_opens() == 1 && b.content_edits == 1;
    let unread = b.db_row && !b.loaded && !b.fetched && !b.written && b.bytes.is_empty();
    opened && unread && b.render_pending.is_none() && !b.never_loaded_insert
}

fn source(b: &BlobBuf) -> Option<Source> {
    if marked(b) || b.from_other_field_kind || !b.loaded || b.bytes.is_empty() {
        return None;
    }
    match (b.db_row, b.persisted, b.inserted, b.written) {
        (false, true, true, false) if b.temp_inserted => Some(Source::TemporaryRow),
        (false, true, true, false) => Some(Source::TemporaryRowCopy),
        (true, false, _, false) if !b.line_breaks.unedited_copy(b.content_edits) => Some(Source::LoadedRow),
        (false, false, false, true) if one_write_over_empty(b) => Some(Source::Written),
        _ => None,
    }
}

fn target(b: &BlobBuf, r: &RecordState, commits: u64) -> Option<Target> {
    if marked(b) || r.row_origin.is_some_and(|o| o.own_modified) {
        return None;
    }
    let own_insert = r.inserted
        && r.row_origin
            .is_some_and(|o| o.own_write && !o.read_in_write_tx && o.commits == commits);
    // Its last write is its Insert, not a Rename.
    let own_insert = own_insert && (r.temporary || written_by_insert(r));
    // The variable ran no method but `Init`: it never held a row.
    let never_used = r.row_origin.is_none() && (r.methods.others_are(&[]) || r.methods.others_are(&[RecordOp::Init]));
    // A Blob CalcFields loaded, or one emptied after a write, holds nothing too, but was edited: no cell assigns over it.
    let unedited = b.content_edits == 0;
    match (r.temporary, b.loaded, b.db_row, b.bytes.is_empty(), b.written) {
        (false, true, false, true, false) if own_insert && unedited => Some(Target::Inserted),
        (false, true, false, true, false) if never_used && unedited => Some(Target::NoRow),
        (false, true, false, false, true) if own_insert && one_write_over_empty(b) => Some(Target::Written),
        (false, false, true, true, false) if read_by_get(r, commits) => Some(Target::UnreadEmpty),
        (false, false, true, false, false) if read_by_get(r, commits) => Some(Target::UnreadContent),
        (true, true, false, true, false) if r.inserted && b.persisted && unedited => Some(Target::TemporaryEmpty),
        _ => None,
    }
}

/// Whether the version of the row `r` holds came from the variable's own Insert.
fn written_by_insert(r: &RecordState) -> bool {
    (r.version_entry.0.as_ref()).is_some_and(|v| v.source.how == VersionHow::OwnInsert)
}

/// Whether `Get` read the row `r` holds, a row the open transaction wrote: no cell reads a committed one.
fn read_by_get(r: &RecordState, commits: u64) -> bool {
    r.row_origin
        .is_some_and(|o| (o.read_in_write_tx, o.read_by, o.commits) == (true, ReadBy::Get, commits))
}

/// The cell of `value` going into the Blob field at `pos` of `r`, a field of kind `kind`, by `how`; asked before the field is
/// written, with `commits` the session's commit count. `None`: no cell measures it.
pub(crate) fn assigned(
    r: &RecordState,
    commits: u64,
    pos: usize,
    value: &Value,
    how: BlobMove,
    kind: impl FnOnce() -> FieldKind,
) -> Option<AssignedCell> {
    let (Value::Blob(new), Value::Blob(old)) = (value, &r.fields[pos]) else {
        return None;
    };
    let session_row = r.company.is_none() && !r.change_company_called && !r.load.partial;
    let handed_back = std::sync::Arc::ptr_eq(new, old);
    let own_code = r.assigned_blob.running == 0 && !r.assigned_blob.of_page;
    if !session_row || !own_code || (handed_back && how != BlobMove::WriteBack) {
        return None;
    }
    let from_field_ref = match how {
        // CreateOutStream handed the Blob back, and the stream may write into it next
        // (corpus:"LT BACF Neighbors"/Control_OutStreamWrite_GetEmpty_ThenCalcFields).
        BlobMove::WriteBack if handed_back => {
            let opened = opened_unread_empty(&old.borrow()) && !r.temporary && read_by_get(r, commits);
            return (opened && kind() == FieldKind::Plain).then_some(AssignedCell::Stream);
        }
        BlobMove::Assign { from_own_record, .. } if !from_own_record => false,
        // The RecordRef read the row itself (`RecordRef.Get`): one `GetTable` filled holds no base.
        BlobMove::FieldRefValue if r.dirty_base.is_some() => true,
        _ => return None,
    };
    let (source, target) = (source(&new.borrow())?, target(&old.borrow(), r, commits)?);
    let over = |then_write| Some(AssignedCell::OverRow { then_write });
    let cell = match (from_field_ref, source, target) {
        // corpus:"LT BACF Neighbors"/FieldRefValueSet_ThenCalcField
        (true, Source::TemporaryRow, Target::UnreadEmpty) => over(false),
        (true, ..) => None,
        // corpus:"LT BACF Matrix"/Assign_NotIns_FromTmpIns, corpus:"LT BACF Matrix"/Assign_NotIns_FromCalc
        (_, Source::TemporaryRow | Source::LoadedRow, Target::NoRow) => Some(AssignedCell::NoRow),
        // corpus:"LT BACF Matrix"/Assign_Ins_FromTmpIns, corpus:"LT BACF Neighbors"/Assign_ThenOutStreamWrite_ThenCalcFields
        (_, Source::TemporaryRow, Target::Inserted) => over(true),
        // corpus:"LT BACF Matrix"/Assign_Ins_FromCalc, corpus:"LT BACF Neighbors"/Assign_FromVariant_ThenCalcFields,
        // corpus:"LT BACF Neighbors"/Assign_FromFieldRefValue_ThenCalcFields
        (_, Source::LoadedRow | Source::TemporaryRowCopy, Target::Inserted) => over(false),
        // corpus:"LT BACF Matrix"/Assign_Dirty_FromTmpIns, corpus:"LT BACF Matrix"/Assign_Dirty_FromCalc,
        // corpus:"LT BACF Matrix"/Assign_GetEmpty_FromTmpIns, corpus:"LT BACF Matrix"/Assign_GetEmpty_FromCalc
        (_, Source::TemporaryRow | Source::LoadedRow, Target::Written | Target::UnreadEmpty) => over(false),
        // corpus:"LT BACF Neighbors"/Assign_Old_OtherVarClearsBlob_ThenCalcFields
        (_, Source::TemporaryRow, Target::UnreadContent) => over(false),
        // corpus:"LT BACF Matrix"/Assign_Temp_FromTmpIns, corpus:"LT BACF Matrix"/Assign_Temp_FromCalc,
        // corpus:"LT BACF Matrix"/Assign_Temp_FromTmpMem, corpus:"LT BACF Matrix"/Assign_Temp_FromMem
        (_, Source::TemporaryRow | Source::LoadedRow | Source::Written, Target::TemporaryEmpty) => over(false),
        _ => None,
    };
    cell.filter(|_| kind() == FieldKind::Plain)
}

/// A record method other than `CalcFields` starts on `rec`: no cell runs one between the assignment and `CalcFields`, and none
/// assigns in a trigger or an event of such a method.
pub(super) fn assigned_blob_before(method: RecordOp, rec: &Rec) {
    if method != RecordOp::CalcFields {
        let held = &mut rec.borrow_mut().assigned_blob;
        held.note = None;
        held.running += 1;
    }
}

/// The method [`assigned_blob_before`] saw start has ended.
pub(super) fn assigned_blob_after(method: RecordOp, rec: &Rec) {
    if method != RecordOp::CalcFields {
        let held = &mut rec.borrow_mut().assigned_blob;
        held.running = held.running.saturating_sub(1);
    }
}

/// Whether the row the variable holds has the version of the stored one.
fn same_version(t: &TableDef, held: &[Value], stored: Option<&[Value]>) -> bool {
    let version = |row| crate::version_entry::row_version(t, row);
    stored.is_some_and(|row| version(held) == version(row))
}

/// What a measured `CalcFields` does with the Blob in hand.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum InHand {
    Keeps,
    ReadsRow,
}

/// `CalcFields` loads the Blob fields at `positions` of `rec`: without the assigned one, it is a method no cell runs.
pub(super) fn assigned_blob_loads(rec: &Rec, positions: &[usize]) {
    let other = {
        let r = rec.borrow();
        let of = |n: &AssignedBlob, p: &usize| matches!(&r.fields[*p], Value::Blob(b) if n.is_of(b));
        (r.assigned_blob.note.as_deref()).is_some_and(|n| !positions.iter().any(|p| of(n, p)))
    };
    if other {
        rec.borrow_mut().assigned_blob.note = None;
    }
}

impl Session {
    /// The write of field `pos` of `r` is done: the record holds the note of `cell`, the one [`assigned`] gave before it, and no
    /// earlier one. A builtin that hands the assigned buffer back (`HasValue`, `CreateInStream`, `CreateOutStream`) wrote no
    /// other value: what a stream then writes into it, the note sees in the buffer.
    pub(crate) fn note_assigned_blob(&self, r: &mut RecordState, pos: usize, cell: Option<AssignedCell>) {
        if let Value::Blob(b) = &r.fields[pos]
            && self.blob_field_kind(r.table as usize, pos) != FieldKind::Plain
        {
            b.borrow_mut().from_other_field_kind = true;
        }
        if cell.is_none() {
            let kept = |n: &AssignedBlob| matches!(&r.fields[pos], Value::Blob(b) if n.is_of(b));
            if r.assigned_blob.note.as_deref().is_some_and(|n| !kept(n)) {
                r.assigned_blob.note = None;
            }
            return;
        }
        if let (Some(cell), Value::Blob(b)) = (cell, &r.fields[pos]) {
            let note = AssignedBlob::new(b, cell, (self.commits, self.rollbacks));
            r.assigned_blob.note = Some(Box::new(note));
        }
    }

    /// What `CalcFields` of the Blob field at `pos` of `rec` does with the buffer in hand, where a cell measures it; `stored` is
    /// the row under the record's primary key. `None`: as before.
    pub(super) fn unsaved_blob_in_hand(
        &self,
        rec: &Rec,
        t: &TableDef,
        pos: usize,
        stored: Option<&[Value]>,
    ) -> Option<InHand> {
        let r = rec.borrow();
        let Value::Blob(buf) = &r.fields[pos] else { return None };
        let note =
            r.assigned_blob.note.as_deref().filter(|n| {
                n.is_of(buf) && n.holds_measured_value(buf) && n.moment == (self.commits, self.rollbacks)
            })?;
        // The row is the one the variable holds: another row under a changed key has another SystemId. A temporary row has
        // none; there the note, which a write of a key field ends, says that the key is the same.
        let held = crate::version_entry::system_id_of(t, &r.fields);
        let own_row_empty = || {
            stored.is_some_and(|row| {
                (held.is_some() || r.temporary)
                    && held == crate::version_entry::system_id_of(t, row)
                    && matches!(&row[pos], Value::Blob(b) if empty_row_blob(b))
            })
        };
        match note.cell {
            // No cell has another variable change the row after a stream write.
            AssignedCell::Stream if marked(&buf.borrow()) || !same_version(t, &r.fields, stored) => None,
            AssignedCell::OverRow { .. } | AssignedCell::Stream => own_row_empty().then_some(InHand::Keeps),
            AssignedCell::NoRow => (stored.is_none() && held.is_none()).then_some(InHand::ReadsRow),
        }
    }
}

/// A row's Blob that holds nothing, and not because what it holds is unknown.
fn empty_row_blob(b: &BlobRef) -> bool {
    let b = b.borrow();
    b.bytes.is_empty() && b.render_pending.is_none() && !b.never_loaded_insert
}

//! `CopyStream(OutStream, InStream)` and `CopyStream(OutStream, InStream, Count)` where both streams belong to the same Blob
//! (assumption `copystream-same-blob-doubles`). BC gives the streams of one Blob one shared position: the place the OutStream
//! writes next ([`crate::stream::BlobBuf::write_pos`]). The copy reads from that position, not from the InStream's own one, and
//! writes what it read right after it. Corpus PR 1848 (merged, not in the pin yet) measured ImageHandlerScale.al:555 (Image
//! Handler Management.ScaleDownFromBlob within its limits: the Blob then holds its bytes twice) on BC 27.5, 28.5 and 29.0. The
//! corpus probe ImageHandlerSelfCopy.al (al-runner issue 10021) measured the orders: the InStream created before or after the
//! OutStream, read from first, one or two writes first, the byte-count form, InStream uses after the CreateOutStream, an InStream
//! created after a write, a JSON or XML document WriteTo before the copy, two copies and a count past the end after a write. A use
//! of the InStream does not move the shared position.
//!
//! A typed read of the InStream keeps its own position: corpus:"Probe Streams Contracts"/InStream_CreatedBeforeAWrite_SeesTheWrite
//! reads from 0 after a write moved the shared position to 5. So the shared position is read only here.
//!
//! The shared position is [`SharedPos`] on the Blob ([`crate::stream::BlobBuf::shared_pos`]). `CreateOutStream` sets it at
//! the write position ([`open`]). Only the measured writers carry it on ([`carry`]): `WriteText(Text)`, a same-Blob copy, a JSON
//! WriteTo and an XML document WriteTo (both put it back to 0: OutJsonWriteTo_ThenCopy, OutXmlWriteTo_ThenCopy). Every other
//! change of the bytes leaves it behind, and the copy then reads from the InStream's own position, as on main.
//!
//! Entry points: [`shared_start`], [`open`], [`carry`].

use crate::assumptions::{Assumption, hit};
use crate::stream::{BlobBuf, BlobRef, InState};

/// The position the streams of one Blob share, valid while the Blob is at the content edit and byte count it was set at.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct SharedPos {
    edits: u32,
    len: usize,
    at: usize,
    phase: Phase,
}

/// What happened to the position since `CreateOutStream` set it (corpus PR 1978 ImageHandlerSelfCopyCalcFields.al).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Phase {
    /// `CreateOutStream` set it (or a measured writer carried it on).
    Out,
    /// A `CreateInStream` came after: a `CalcFields` of a temporary row then leaves it behind ([`reseat`]).
    InAfterOut,
    /// A `CalcFields` of a temporary row ran since the last `CreateInStream`, so the next `CreateOutStream` shares no position
    /// (CalcFieldsBetween_Copy, the temporary row: 6 bytes, as main, where the stored rows hold their bytes twice).
    AfterTempCalc,
    /// A `CalcFields` of a temporary row ran after the `CreateOutStream` that followed the `CreateInStream`: the copy that comes
    /// reads as it does from `at` and writes nothing (CalcFieldsAfterOutStream_Copy_TempRow, CalcFieldsAfterWriteText_Copy_TempRow).
    Detached,
}

impl Phase {
    fn byte(self) -> u8 {
        self as u8
    }

    fn of_byte(b: u8) -> Option<Phase> {
        [Phase::Out, Phase::InAfterOut, Phase::AfterTempCalc, Phase::Detached]
            .into_iter()
            .find(|p| p.byte() == b)
    }
}

impl SharedPos {
    pub(crate) fn parts(self) -> (u32, usize, usize, u8) {
        (self.edits, self.len, self.at, self.phase.byte())
    }

    pub(crate) fn from_parts(edits: u32, len: usize, at: usize, phase: u8) -> Option<Self> {
        Some(Self {
            edits,
            len,
            at,
            phase: Phase::of_byte(phase)?,
        })
    }
}

/// Where a measured writer leaves the shared position.
#[derive(Clone, Copy)]
pub(crate) enum After {
    /// After what it wrote: `WriteText(Text)` (OutWritten_ThenCopy, OutWrittenTwice_ThenCopy) and a same-Blob copy
    /// (OutCreated_CopyTwice: a second copy adds nothing).
    Written,
    /// Back at 0: a JSON WriteTo (OutJsonWriteTo_ThenCopy) and an XML document WriteTo (OutXmlWriteTo_ThenCopy: 96 bytes).
    Start,
}

fn set(buf: &mut BlobBuf, at: usize, phase: Phase) {
    buf.shared_pos = Some(SharedPos {
        edits: buf.content_edits,
        len: buf.bytes.len(),
        at,
        phase,
    });
}

/// The shared position while the Blob is at the content edit and byte count it was set at.
fn valid(buf: &BlobBuf) -> Option<SharedPos> {
    buf.shared_pos
        .filter(|p| (p.edits, p.len) == (buf.content_edits, buf.bytes.len()))
}

/// The shared position a copy and a writer go by: not one a `CalcFields` of a temporary row left behind.
fn current(buf: &BlobBuf) -> Option<(usize, Phase)> {
    valid(buf)
        .filter(|p| matches!(p.phase, Phase::Out | Phase::InAfterOut))
        .map(|p| (p.at, p.phase))
}

/// `CreateOutStream`: the streams of the Blob share the new stream's write position.
pub(crate) fn open(buf: &mut BlobBuf) {
    crate::stream_copy_cut::opened(buf);
    if buf.shared_pos.is_some_and(|p| p.phase == Phase::AfterTempCalc) {
        buf.shared_pos = None;
        return;
    }
    let at = buf.write_pos;
    set(buf, at, Phase::Out);
}

/// The shared position of `b` before a `CalcFields` of one of its Blob fields, for [`reseat`] after it.
pub fn seat(b: &BlobRef) -> Seat {
    let buf = b.borrow();
    Seat {
        pos: valid(&buf),
        first_fetch: !buf.fetched,
    }
}

/// What [`seat`] saw.
#[derive(Clone, Copy)]
pub struct Seat {
    pos: Option<SharedPos>,
    /// The row was read without `CalcFields` and none ran yet: this call is the first to load the Blob.
    first_fetch: bool,
}

/// `CalcFields` of a Blob field ran on `b` (the buffer was read again from the row, which bumped its content edits). Measured
/// (corpus PR 1978 ImageHandlerSelfCopyCalcFields.al, Blob 'abcdef', whole copy and Count 3):
/// - a stored row keeps the position wherever the call came (before, between and after the streams, after `WriteText('X')`: the
///   Get-only row loads the Blob then; Get + CalcFields reloads it and the X is gone): the position is seated again on the reloaded bytes;
/// - a temporary row: a call after the `CreateOutStream` that followed the `CreateInStream` leaves the position behind
///   ([`Phase::Detached`]: the copy computes as from it and writes nothing), a call between the two streams, or with no position, makes
///   the next `CreateOutStream` share none ([`Phase::AfterTempCalc`], unless a `CreateInStream` comes first, [`in_created`]).
///
/// A stored row whose length changed by the reload, other than the first load of the Blob, keeps no position: the row changed
/// under the streams, which is not measured.
pub fn reseat(b: &BlobRef, seat: Seat, temporary: bool) {
    let mut buf = b.borrow_mut();
    if temporary {
        match seat.pos.map(|p| (p.at, p.phase)) {
            Some((at, Phase::Out)) => set(&mut buf, at, Phase::Detached),
            _ => set(&mut buf, 0, Phase::AfterTempCalc),
        }
        return;
    }
    if let Some(p) = seat.pos
        && matches!(p.phase, Phase::Out | Phase::InAfterOut)
        && (seat.first_fetch || p.len == buf.bytes.len())
    {
        set(&mut buf, p.at, p.phase);
    }
}

/// `Blob.CreateInStream`: the `CalcFields` of a temporary record's Blob before it no longer matters, and a position set before
/// is one an `InStream` came after.
pub(crate) fn in_created(buf: &mut BlobBuf) {
    match buf.shared_pos.map(|p| p.phase) {
        Some(Phase::AfterTempCalc | Phase::Detached) => buf.shared_pos = None,
        Some(Phase::Out) => {
            if let Some(p) = &mut buf.shared_pos {
                p.phase = Phase::InAfterOut;
            }
        }
        _ => {}
    }
}

/// Runs a measured writer on `b` and carries the shared position past it, when the Blob had one before.
pub(crate) fn carry<T>(
    b: &BlobRef,
    after: After,
    write: impl FnOnce() -> Result<T, crate::native::Signal>,
) -> Result<T, crate::native::Signal> {
    let shared = current(&b.borrow()).map(|(_, phase)| phase);
    let done = write()?;
    if let Some(phase) = shared {
        let mut buf = b.borrow_mut();
        let at = match after {
            After::Written => buf.write_pos,
            After::Start => 0,
        };
        set(&mut buf, at, phase);
    }
    Ok(done)
}

/// Puts `bytes` in the place of what `buf` holds, the position its streams share at `shared`, if any (`stream_after_stop`).
pub(crate) fn put_bytes(buf: &mut BlobBuf, bytes: Vec<u8>, shared: Option<usize>) {
    let phase = valid(buf).map_or(Phase::Out, |p| p.phase);
    buf.shared_pos = None;
    buf.bytes = bytes;
    buf.content_written();
    if let Some(at) = shared {
        set(buf, at, phase);
    }
}

/// Where the copy from `src` into `out` starts reading, when both are streams of one Blob, else `None` (main's copy from the
/// InStream's own position). The answer is the Blob's shared position: the copy reads the bytes from there, the caller then sets
/// the write position after them and writes them there. Measured (corpus probe ImageHandlerSelfCopy.al, on a Temp Blob, a
/// temporary record's Blob field and an inserted database record's Blob field, 33 bytes): position 0 after `CreateOutStream`
/// with the InStream created before it, at its start or 2 characters on (InAtStart_ThenOut_Copy, InRead_ThenOut_Copy, also with
/// an ImageHandler constructor between: InAtStart_ThenOut_SizeBetween_Copy, InAtStart_SizeBefore_Out_Copy and their InRead_
/// forms), created after it (OutFirst_ThenIn_Copy), after one or two writes (OutWritten_ThenCopy, OutWrittenTwice_ThenCopy), and
/// the byte-count form from 0, after a read and after a write (CopyCount3, InRead_CopyCount3, OutWritten_ThenCopyCount3); after
/// a read, an EOS or a copy elsewhere of the InStream following the CreateOutStream (OutCreated_InRead_ThenCopy,
/// OutCreated_InEos_ThenCopy, OutCreated_InCopiedElsewhere_ThenCopy), the InStream created after a write
/// (OutWritten_ThenInCreated_Copy), position 0 again after a JSON WriteTo (OutJsonWriteTo_ThenCopy) and an XML document WriteTo
/// (OutXmlWriteTo_ThenCopy), and the end after a full copy (OutCreated_CopyTwice).
/// The Blob is one of the holders the probe measured, in the state it measured: its bytes loaded and not empty (a Temp Blob, a
/// temporary record's Blob, a stored row written, read with CalcFields or Modified: ImageHandlerSelfCopyHolders.al), or the
/// unloaded Blob of a stored row read without CalcFields, which holds no bytes in memory (StoredRows_Copy, StoredRowGet_CopyCount3_Error:
/// the copy writes nothing and a count of 3 raises 'An invalid length 3 was specified in stream function. 0 was expected.'). Any
/// other state keeps the copy from the InStream's own position.
pub(crate) fn shared_start(out: &BlobRef, src: &InState) -> Option<Start> {
    let src_blob = src.live_blob()?;
    if !std::sync::Arc::ptr_eq(src_blob, out) {
        return None;
    }
    let buf = out.borrow();
    let p = valid(&buf).filter(|p| p.phase != Phase::AfterTempCalc)?;
    // A stream sees no bytes of a Blob a stored row did not load (`BlobBuf::visible`): StoredRows_Copy, StoredRowGet_CopyCount3_Error.
    let loaded_with_bytes = (buf.loaded, buf.bytes.is_empty()) == (true, false);
    let unread_row = (buf.loaded, buf.db_row) == (false, true);
    if !((loaded_with_bytes || unread_row) && buf.content_mark().is_none()) {
        return None;
    }
    let start = Start {
        at: p.at.min(buf.visible().len()),
        detached: p.phase == Phase::Detached,
    };
    hit(Assumption::CopystreamSameBlobDoubles).then_some(start)
}

/// Where a same-Blob copy starts reading ([`shared_start`]).
#[derive(Clone, Copy)]
pub(crate) struct Start {
    pub at: usize,
    /// The position a `CalcFields` of a temporary row left behind: the copy writes nothing ([`Phase::Detached`]).
    pub detached: bool,
}

/// A copy from a [`Phase::Detached`] position ran: later streams of the Blob share no position.
pub(crate) fn end_detached(out: &BlobRef) {
    out.borrow_mut().shared_pos = None;
}

/// The copy wrote into the Blob of a stored row that was read without `CalcFields`, the Blob loaded by a `CalcFields` since the
/// `CreateOutStream`: the write adds to what the Blob holds, the content is not replaced (StoredRowGet CalcFieldsAfterOutStream:
/// 12 bytes, the Blob twice). Another write there stays refused (`UNLOADED_THEN_LOADED`).
pub(crate) fn copy_writes_after_load(out: &BlobRef) {
    let mut buf = out.borrow_mut();
    if buf.loaded {
        buf.first_write_truncates = false;
    }
}

/// Whether a CalcFields of a stored row drops an unsaved stream write: the stored bytes of `src` differ from both the bytes the
/// write began over (`buf.written_base`) and the buffer `buf`, or the row is not empty and still holds `base`. BC reads the row again and the write
/// is gone (corpus PR 1978 ImageHandlerSelfCopyCalcFields.al CalcFieldsAfterWriteText_Copy_StoredRowGetCalcFields: 'abcdef' written
/// to 'Xbcdef', CalcFields: 'abcdef'). The streams keep their shared position through the reload ([`reseat`]).
pub fn write_is_gone(src: &BlobBuf, buf: &BlobBuf) -> bool {
    let Some(base) = &buf.written_base else {
        return false;
    };
    (src.bytes != *base && src.bytes != buf.bytes) || (!src.bytes.is_empty() && src.bytes == *base)
}

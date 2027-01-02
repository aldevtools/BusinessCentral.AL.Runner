//! `CopyStream(OutStream, InStream)` without a byte count cuts the Blob at the end of the copied bytes (assumption
//! `copystream-cuts-blob`): a Blob of 16 characters holds 'XYZ' after a copy of 'XYZ' into a new OutStream. A copy with a byte
//! count and `WriteText` keep the rest (corpus:"LT StT CopyStream"/CopyFromMidPosition `text-after-reset`,
//! corpus:"LT StT CopyStream"/TempBlobRecreateOutStreamTruncates).
//!
//! BC gives each OutStream of a Blob its own position; the runner keeps one per Blob ([`BlobBuf::write_pos`]). So the cut is made only
//! where the two are the same: the copy goes through the Blob's newest OutStream, and no older one was used since that one was
//! opened ([`Outs`]). A `CalcFields` or `Blob.Import` in between ends it ([`loaded`]). Any other copy keeps the bytes it kept before.
//! Once an XML document stands behind its declaration ([`own_positions`]), each OutStream writes at its own position.
//!
//! Entry point: [`cut`].

use crate::assumptions::{Assumption, hit};
use crate::stream::{BlobBuf, BlobRef, InState, UNLOADED_WRITE};
use crate::stream_live_view::View;
use crate::value::{LibraryValue, Value};

/// The OutStreams opened on a buffer. A copy of the buffer starts without any (`LiveView::clone`).
#[derive(Debug, Default)]
pub(crate) struct Outs {
    /// The stamp of the newest one (the fourth part of [`LibraryValue::OutStream`]).
    newest: Option<u32>,
    /// Another one was used since the newest was opened.
    older_used: bool,
    /// The stamp of the stream [`BlobBuf::write_pos`] belongs to.
    current: Option<u32>,
    /// Where each of the others stood when the next one came into use.
    parked: std::collections::BTreeMap<Option<u32>, usize>,
    /// Each stream writes at its own position ([`own_positions`]).
    own: bool,
}

/// `Blob.CreateOutStream` opened a stream on `buf`, stamped with the content edits the buffer has now.
pub(crate) fn opened(buf: &mut BlobBuf) {
    let outs = &mut buf.live_view.outs;
    outs.newest = Some(buf.content_edits);
    outs.current = outs.newest;
    outs.older_used = false;
}

/// Keeps the position of the stream used last, before another one is opened or used.
pub(crate) fn park(buf: &mut BlobBuf) {
    let outs = &mut buf.live_view.outs;
    if outs.current.is_some() || outs.own {
        outs.parked.insert(outs.current, buf.write_pos);
    }
}

/// An XML document was written that leaves its stream behind the declaration: from here on each OutStream of the Blob writes at
/// its own position (assumed `xml-write-declared-encoding`, `TwoStreams_Before`, `TwoStreams_Late`).
pub(crate) fn own_positions(buf: &mut BlobBuf) {
    buf.live_view.outs.own = true;
}

/// A stream of `old` moves to `new`, the buffer that replaced it, where it has no stamp ([`stamp_here`]).
pub(crate) fn moved_in(new: &mut BlobBuf, old: &BlobBuf) {
    park(new);
    let outs = &mut new.live_view.outs;
    outs.current = None;
    outs.own |= old.live_view.outs.own;
}

/// The stream stamped `stamp` writes next. Where the streams have their own positions it goes on where it stood; a stream whose
/// position is not known keeps the one the Blob has.
fn turn_to(buf: &mut BlobBuf, stamp: Option<u32>) {
    park(buf);
    buf.live_view.outs.current = stamp;
    if crate::stream_state::state(buf) != crate::stream_state::StreamState::Own {
        return;
    }
    let outs = &mut buf.live_view.outs;
    if let Some(at) = outs.parked.remove(&stamp).filter(|at| *at != buf.write_pos) {
        buf.write_pos = at;
        buf.xml_position = true;
    }
}

/// `CalcFields` (whether it loads the content or keeps it) or `Blob.Import` gave `buf` its content: no probe measures a whole copy
/// through an OutStream opened before.
pub fn loaded(buf: &mut BlobBuf) {
    buf.live_view.outs = Outs::default();
}

/// AL or .NET uses an OutStream on `b`. `stamp` is its stamp, `None` for a stream that is not known to be the newest: a copy, or
/// one that moved here from a replaced buffer, whose stamp counts the edits of that one ([`stamp_here`]).
pub fn used(b: &BlobRef, stamp: Option<u32>) {
    let (older, other) = changed_by_use(&b.borrow(), stamp);
    if older {
        b.borrow_mut().live_view.outs.older_used = true;
    }
    if b.borrow().file {
        // A File's streams carry the generation of the File, not a stamp of `Outs`.
        crate::stream_state::file_used(&mut b.borrow_mut(), stamp);
    } else if other {
        turn_to(&mut b.borrow_mut(), stamp);
    }
}

/// What a use of the stream stamped `stamp` changes: an older one is noted for the first time, and another one than last wrote.
fn changed_by_use(buf: &BlobBuf, stamp: Option<u32>) -> (bool, bool) {
    let outs = &buf.live_view.outs;
    (outs.newest != stamp && !outs.older_used, outs.current != stamp)
}

/// Whether [`used`] changes nothing.
pub(crate) fn use_is_known(buf: &BlobBuf, stamp: Option<u32>) -> bool {
    changed_by_use(buf, stamp) == (false, false)
}

/// [`crate::stream_state::use_stream`] for a writer that takes the Blob out of the stream itself (reports, queries, XMLports, media,
/// .NET).
pub fn used_by_platform(stream: &LibraryValue) -> Result<(), crate::native::Signal> {
    match stream {
        LibraryValue::OutStream(b, _, _, stamp, view) => crate::stream_state::use_stream(b, stamp_here(*stamp, view)),
        _ => Ok(()),
    }
}

/// Whether each OutStream writes at its own position ([`own_positions`]).
pub(crate) fn has_own_positions(buf: &BlobBuf) -> bool {
    buf.live_view.outs.own
}

/// The stamp of a stream on the buffer it was opened on, `None` once it moved to another.
pub(crate) fn stamp_here(stamp: Option<u32>, view: &View) -> Option<u32> {
    stamp.filter(|_| !view.moved())
}

/// Whether an OutStream was used that is not known to be the newest of `buf`, since that one was opened ([`used`]).
pub(crate) fn older_used(buf: &BlobBuf) -> bool {
    buf.live_view.outs.older_used
}

/// Whether the OutStream `stream` is the newest of its Blob and no older one was used since it was opened.
fn only_newest_used(stream: &LibraryValue) -> bool {
    let LibraryValue::OutStream(b, _, _, stamp, view) = stream else {
        return false;
    };
    let outs = &b.borrow().live_view.outs;
    outs.newest.is_some() && outs.newest == stamp_here(*stamp, view) && !outs.older_used
}

/// Whether the content of `buf`, which `stream` writes, is in a state the probe measured: a Blob AL alone wrote, no `File`, no
/// .NET stream on it and no mark but the one of a temporary record's row read without `CalcFields` (CopyOverContent_TempRowGet_* and TempRow_*,
/// "LT PFR Tests" *_CopyStreamOver_Cuts).
fn measured_state(buf: &BlobBuf, stream: &LibraryValue) -> bool {
    let mark_measured = match buf.render_pending.as_deref() {
        None => true,
        Some(mark) => mark == UNLOADED_WRITE && buf.temp_read && on_temporary_record(stream),
    };
    mark_measured && (buf.file, buf.dotnet_view, buf.dotnet_rewritten) == (false, 0, false)
}

/// Whether the OutStream was opened on a field of a temporary record.
fn on_temporary_record(stream: &LibraryValue) -> bool {
    let LibraryValue::OutStream(_, _, Some(open), ..) = stream else {
        return false;
    };
    open.record.upgrade().is_some_and(|r| r.borrow().temporary)
}

/// Where the Blob ends after a whole copy.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum End {
    /// The rest stays: the source reads the Blob it writes, or no cell has the copy.
    Kept,
    /// Behind the copied bytes, where a DotNet `GZipStream` works on the Blob (`stream_borrowed::copy_cuts`).
    AfterGZip,
    /// Behind the copied bytes, where [`cut`] finds a measured OutStream and content.
    AfterCopy,
}

/// The [`End`] a whole copy of `src` gives `out`; asked before the copy writes.
pub(crate) fn end(out: &BlobRef, src: &InState) -> End {
    if src.live_blob().is_some_and(|b| std::sync::Arc::ptr_eq(b, out)) {
        End::Kept
    } else if crate::stream_borrowed::copy_cuts(out, src) {
        End::AfterGZip
    } else {
        End::AfterCopy
    }
}

/// [`end`] for a copy from a .NET stream of type `clr_type`: only a `MemoryStream` is measured
/// (corpus-pr2683:"Test DotNet Value Kinds"/CopyStream_FromMemoryStream_OverLongerContent).
pub fn end_from_dotnet(out: &BlobRef, clr_type: &str) -> End {
    if out.borrow().dotnet_ahead {
        End::AfterGZip
    } else if clr_type == "System.IO.MemoryStream" {
        End::AfterCopy
    } else {
        End::Kept
    }
}

/// A whole copy through `stream` just wrote into its Blob `out`, and `out.write_pos` stands after the copied bytes: what lies
/// behind them goes. An InStream made before that stands beyond the new end reads freed memory in BC, so a read there refuses
/// (`stream_live_view::refuse_read_past_end`).
pub fn cut(out: &BlobRef, stream: &Value, end: End) {
    // A copy that wrote nothing after an XML `WriteTo` that stopped: no cell measures it, main's bytes and position decide.
    crate::stream_after_stop::before_other_writer(out);
    match end {
        End::Kept => return,
        End::AfterGZip => return crate::stream_borrowed::cut_after_copy(out),
        End::AfterCopy => {}
    }
    let Value::Library(_, stream) = stream else {
        return;
    };
    let stream = &*stream.borrow();
    if !only_newest_used(stream) {
        return;
    }
    let mut buf = out.borrow_mut();
    let end = buf.write_pos;
    if end >= buf.bytes.len() || !measured_state(&buf, stream) || !hit(Assumption::CopystreamCutsBlob) {
        return;
    }
    buf.bytes.truncate(end);
    buf.content_written();
    buf.live_view.shortened();
    if buf.render_pending.is_some() {
        // The rest of the row's content the record never loaded is gone: what the Blob holds is all known.
        buf.render_pending = None;
    }
}

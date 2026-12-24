//! `CopyStream(OutStream, InStream)` without a byte count cuts the Blob at the end of the copied bytes (assumption
//! `copystream-cuts-blob`): a Blob of 16 characters holds 'XYZ' after a copy of 'XYZ' into a new OutStream. A copy with a byte
//! count and `WriteText` keep the rest (corpus:"LT StT CopyStream"/CopyFromMidPosition `text-after-reset`,
//! corpus:"LT StT CopyStream"/TempBlobRecreateOutStreamTruncates).
//!
//! BC gives each OutStream of a Blob its own position; the runner keeps one per Blob ([`BlobBuf::write_pos`]). So the cut is made only
//! where the two are the same: the copy goes through the Blob's newest OutStream, and no older one was used since that one was
//! opened ([`Outs`]). Any other copy keeps the bytes it kept before.
//!
//! Entry point: [`cut`].

use crate::assumptions::{Assumption, hit};
use crate::stream::{BlobBuf, BlobRef, UNLOADED_WRITE};
use crate::value::{LibraryValue, Value};

/// The OutStreams opened on a buffer. A copy of the buffer starts without any (`LiveView::clone`).
#[derive(Debug, Default)]
pub(crate) struct Outs {
    /// The stamp of the newest one (the fourth part of [`LibraryValue::OutStream`]).
    newest: Option<u32>,
    /// Another one was used since the newest was opened.
    older_used: bool,
}

/// `Blob.CreateOutStream` opened a stream on `buf`, stamped with the content edits the buffer has now.
pub(crate) fn opened(buf: &mut BlobBuf) {
    buf.live_view.outs = Outs {
        newest: Some(buf.content_edits),
        older_used: false,
    };
}

/// AL uses the OutStream on `b` with stamp `stamp`.
pub(crate) fn used(b: &BlobRef, stamp: Option<u32>) {
    let older = {
        let outs = &b.borrow().live_view.outs;
        outs.newest != stamp && !outs.older_used
    };
    if older {
        b.borrow_mut().live_view.outs.older_used = true;
    }
}

/// Whether `stream` is the newest OutStream of its Blob and no older one was used since it was opened.
fn only_newest_used(stream: &Value) -> bool {
    let Value::Library(_, h) = stream else {
        return false;
    };
    match &*h.borrow() {
        LibraryValue::OutStream(b, _, _, Some(stamp), _) => {
            let outs = &b.borrow().live_view.outs;
            outs.newest == Some(*stamp) && !outs.older_used
        }
        _ => false,
    }
}

/// Whether the content of `buf` is in a state the probe measured: a Blob AL alone wrote, no `File`, no .NET stream on it and no mark
/// but the one of a temporary row read without `CalcFields` (CopyOverContent_TempRowGet_*).
fn measured_state(buf: &BlobBuf) -> bool {
    let mark_measured = match buf.render_pending.as_deref() {
        None => true,
        Some(mark) => mark == UNLOADED_WRITE && buf.temp_row,
    };
    mark_measured && (buf.file, buf.dotnet_view, buf.dotnet_rewritten) == (false, 0, false)
}

/// A whole copy through `stream` just wrote into its Blob `out`, and `out.write_pos` stands after the copied bytes: what lies
/// behind them goes. An InStream made before that stands beyond the new end reads freed memory in BC, so a read there refuses
/// (`stream_live_view::refuse_read_past_end`).
pub fn cut(out: &BlobRef, stream: &Value) {
    if !only_newest_used(stream) {
        return;
    }
    let mut buf = out.borrow_mut();
    let end = buf.write_pos;
    if end >= buf.bytes.len() || !measured_state(&buf) || !hit(Assumption::CopystreamCutsBlob) {
        return;
    }
    buf.bytes.truncate(end);
    buf.live_view.shortened();
    if buf.render_pending.is_some() {
        // The rest of the row's content the record never loaded is gone: what the Blob holds is all known.
        buf.render_pending = None;
    }
}

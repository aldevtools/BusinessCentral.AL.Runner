//! The Blob after a `WriteTo(OutStream)` that stopped at a character with XmlWriteOptions, or at the namespace of the element
//! written: it holds what was written up to the value, and the position the Blob's streams share is 0.
//!
//! The writers corpus PRs 2704 and 2742 (through a new OutStream) measured next go on from there ([`measured`], assumption
//! `xml-write-to-after-stop`): their bytes go over the held ones from the position, a copy of another Blob replaces them. Every
//! other writer keeps main's result: main wrote the whole document, and what measured writers added since after it. So does any
//! writer once an older OutStream, or a copy of one, was used beside the newest: BC gives each its own position
//! (`stream_copy_cut`), and no cell uses two in turn.
//!
//! When main's bytes come back: for an AL writer right before its first byte ([`write_start`]), not for a call that writes
//! nothing, except a CopyStream without a count: main's bytes are back after it, because main cuts the Blob where the copy
//! ends (`stream_copy_cut::cut`). Before the first byte, for three callers that look at the bytes or the position first ([`before_other_writer`]): a DotNet
//! object that gets the OutStream, `Query.SaveAsCsv`, and a CopyStream after a DotNet `GZipStream` used the Blob. There main's
//! bytes are back even when the caller then writes nothing; no corpus test covers one of the three after a stop.

use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::stream::{BlobBuf, BlobRef, Encoding, InState};
use crate::value_codec::{Reader, put_bytes, put_u8, put_u32};

/// What the Blob would hold on main, kept while only [`measured`] writers wrote into it since the stop.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct AfterStop {
    pub bytes: Vec<u8>,
    /// The position of the next write.
    pub pos: u32,
    /// The position the Blob's streams share (`stream_self_copy`), when main's last writer carried it.
    pub shared: Option<u32>,
    /// A [`measured`] writer went on from the stop.
    pub went_on: bool,
    /// The stop was at half of a surrogate pair: main never got there, and no cell writes on, so every writer refuses.
    pub at_half: bool,
    /// [`BlobBuf::content_edits`] this belongs to: any other edit of the Blob ends it.
    pub edits: u32,
}

impl AfterStop {
    /// Main writes `bytes` at its position; `carries`: its writer carries the shared position past them.
    fn write(&mut self, bytes: &[u8], carries: bool) {
        let at = self.pos as usize;
        let end = at + bytes.len();
        self.bytes.splice(at..end.min(self.bytes.len()), bytes.iter().copied());
        self.pos = u32::try_from(end).unwrap_or(u32::MAX);
        self.shared = self.shared.filter(|_| carries).map(|_| self.pos);
    }
}

/// Takes the state out of `buf`, when it still belongs to what the Blob holds.
fn take(buf: &mut BlobBuf) -> Option<Box<AfterStop>> {
    let edits = buf.content_edits;
    buf.line_breaks.after_stop.take().filter(|s| s.edits == edits)
}

fn put_back(buf: &mut BlobBuf, mut s: Box<AfterStop>) {
    s.edits = buf.content_edits;
    buf.line_breaks.after_stop = Some(s);
}

/// A `WriteTo` stopped and `buf` holds what it kept; main would have written `whole` at its position, which puts the shared
/// position to 0 when it `shares` one. The same stop again writes that after what main holds already.
pub(crate) fn note(buf: &mut BlobBuf, whole: &[u8], shares: bool) {
    let mut s = take(buf).unwrap_or_default();
    s.write(whole, false);
    s.shared = shares.then_some(0);
    put_back(buf, s);
}

/// The mark (`BlobBuf::render_pending`) of a Blob after a stop at half of a surrogate pair where no cell looked into it.
pub(crate) const HALF_BYTES_UNKNOWN: &str = "XML WriteTo stopped at half of a surrogate pair";

/// The refusal of a look into a Blob with the mark [`HALF_BYTES_UNKNOWN`].
pub(crate) fn half_bytes_unknown() -> Signal {
    Signal::Unsupported(
        "what the Blob holds after WriteTo stopped at half of a surrogate pair here (not pinned)".into(),
    )
}

/// A `WriteTo` stopped at half of a surrogate pair and `buf` holds what it kept; `measured`: a cell looked into the Blob.
pub(crate) fn note_half(buf: &mut BlobBuf, measured: bool) {
    if !measured {
        buf.put_mark(HALF_BYTES_UNKNOWN.into());
    }
    let stop = AfterStop {
        at_half: true,
        ..Default::default()
    };
    put_back(buf, Box::new(stop));
}

/// Runs `write`, a writer 2704 measured through an OutStream of the default encoding: it goes on from the stop. `on_main`: what the same call writes on main, and whether it carries the shared position; `None` ends the
/// state, for a call main refuses or that leaves a Blob like any other. Through another encoding, or after an older OutStream was
/// used, main's state comes back first.
pub(crate) fn measured<T>(
    b: &BlobRef,
    enc: Encoding,
    on_main: Option<(&[u8], bool)>,
    write: impl FnOnce() -> Result<T, Signal>,
) -> Result<T, Signal> {
    if on_main.is_some_and(|(bytes, _)| bytes.is_empty()) {
        return write();
    }
    if !measured_stream(&b.borrow(), enc) {
        put_main_back(&mut b.borrow_mut());
        return write();
    }
    if b.borrow().line_breaks.after_stop.as_ref().is_some_and(|s| s.at_half) {
        put_main_back(&mut b.borrow_mut());
        return write();
    }
    let state = take(&mut b.borrow_mut());
    if state.is_some() {
        assume(Assumption::XmlWriteToAfterStop);
    }
    let done = write()?;
    if let (Some(mut s), Some((bytes, carries))) = (state, on_main) {
        s.write(bytes, carries);
        s.went_on = true;
        put_back(&mut b.borrow_mut(), s);
    }
    Ok(done)
}

/// `WriteText`, with a text (`carries` the shared position) or without one, and `Write(Text)`: [`measured`], when there is
/// something to write.
pub(crate) fn write_text(
    b: &BlobRef,
    enc: Encoding,
    bytes: &[u8],
    carries: bool,
    write: impl FnOnce(),
) -> Result<(), Signal> {
    let run = || {
        write();
        Ok(())
    };
    measured(b, enc, Some((bytes, carries)), || {
        if carries {
            crate::stream_self_copy::carry(b, crate::stream_self_copy::After::Written, run)
        } else {
            run()
        }
    })
}

/// Before a writer that is not [`measured`] looks at the position: main's state.
pub(crate) fn put_main_back(buf: &mut BlobBuf) {
    if let Some(s) = take(buf) {
        if s.at_half {
            crate::text::refuse_half();
        }
        buf.write_pos = s.pos as usize;
        crate::stream_self_copy::put_bytes(buf, s.bytes, s.shared.map(|p| p as usize));
    }
}

/// [`put_main_back`] for a writer outside this crate (a .NET object the OutStream is handed to, `Query.SaveAsCsv`).
pub fn before_other_writer(b: &BlobRef) {
    put_main_back(&mut b.borrow_mut());
}

/// Where a write of `len` bytes at `at` goes, right before it (every write into a Blob): at the stream's position after
/// [`put_main_back`]. A write of nothing leaves the state.
pub(crate) fn write_start(buf: &mut BlobBuf, at: usize, len: usize) -> usize {
    if at != buf.write_pos {
        return at;
    }
    if len > 0 {
        put_main_back(buf);
    } else if let Some(mut s) = take(buf) {
        s.edits = buf.content_edits.wrapping_add(1);
        buf.line_breaks.after_stop = Some(s);
    }
    buf.write_pos
}

/// `CreateOutStream` on `buf` counted as an edit and put the position to 0: the content stays, on main too.
pub(crate) fn reopened(buf: &mut BlobBuf) {
    let before = buf.content_edits.wrapping_sub(1);
    if let Some(mut s) = buf.line_breaks.after_stop.take().filter(|s| s.edits == before) {
        (s.pos, s.shared) = (0, Some(0));
        put_back(buf, s);
    }
}

/// Whether the writes since the last `CreateOutStream` all went through that OutStream, of the default encoding.
fn measured_stream(buf: &BlobBuf, enc: Encoding) -> bool {
    enc == Encoding::MsDos && !crate::stream_copy_cut::older_used(buf)
}

/// Whether the next XML write through an OutStream of `enc` goes on from the stop: over the held bytes from the stream's
/// position, which it does not move, the byte order mark first only at position 0.
pub(crate) fn goes_on(buf: &BlobBuf, enc: Encoding) -> bool {
    let live = buf
        .line_breaks
        .after_stop
        .as_ref()
        .is_some_and(|s| s.edits == buf.content_edits && !s.at_half);
    live && measured_stream(buf, enc)
}

/// Whether `buf` holds just what a stop kept, `kept`, the position at 0: the same `WriteTo` stops there again.
pub(crate) fn holds_stop(buf: &BlobBuf, enc: Encoding, kept: &str) -> bool {
    let held = buf.bytes.strip_prefix(b"\xEF\xBB\xBF") == Some(kept.as_bytes());
    held && buf.write_pos == 0 && goes_on(buf, enc)
}

/// `CopyStream` without a count from `src` into `out`. From the start of another Blob its bytes replace what a stop kept, also
/// when there are none; from the same Blob it reads from the position they share. Another Blob's InStream read before is not measured, nor is a
/// copy after another writer went on from the stop: both keep main's result, a copy that writes nothing too
/// (`stream_copy_cut::cut` asks for it).
pub(crate) fn before_whole_copy(out: &BlobRef, enc: Encoding, src: &InState) {
    let Some(from) = src.live_blob() else {
        return;
    };
    let same = std::sync::Arc::ptr_eq(from, out);
    let served = same || (src.pos.get() == 0 && from.borrow().loaded);
    let mut buf = out.borrow_mut();
    let right_after = buf.line_breaks.after_stop.as_ref().is_some_and(|s| !s.went_on);
    if served && right_after && goes_on(&buf, enc) {
        assume(Assumption::XmlWriteToAfterStop);
        buf.line_breaks.after_stop = None;
        if !same {
            buf.bytes.clear();
        }
    } else if same {
        put_main_back(&mut buf);
    }
}

/// `CopyStream` with a count between two streams of the Blob `out`: not measured.
pub(crate) fn before_counted_copy(out: &BlobRef, src: &InState) {
    if src.live_blob().is_some_and(|b| std::sync::Arc::ptr_eq(b, out)) {
        put_main_back(&mut out.borrow_mut());
    }
}

/// Appends the bytes form of `s` (`LineBreakHistory::put`).
pub(crate) fn put(s: Option<&AfterStop>, out: &mut Vec<u8>) {
    let AfterStop {
        bytes,
        pos,
        shared,
        went_on,
        at_half,
        edits,
    } = s.cloned().unwrap_or_default();
    put_u8(out, u8::from(s.is_some()));
    put_u8(out, u8::from(shared.is_some()));
    put_u8(out, u8::from(went_on));
    put_u8(out, u8::from(at_half));
    put_bytes(out, &bytes);
    for n in [pos, shared.unwrap_or(0), edits] {
        put_u32(out, n);
    }
}

/// What [`put`] wrote; the outer `None` for bytes it did not write.
pub(crate) fn read(r: &mut Reader) -> Option<Option<Box<AfterStop>>> {
    let (on, shares, went_on, at_half) = (r.u8()? == 1, r.u8()? == 1, r.u8()? == 1, r.u8()? == 1);
    let bytes = r.bytes()?.to_vec();
    let (pos, shared, edits) = (r.u32()?, r.u32()?, r.u32()?);
    let state = AfterStop {
        bytes,
        pos,
        shared: shares.then_some(shared),
        went_on,
        at_half,
        edits,
    };
    Some(on.then(|| Box::new(state)))
}

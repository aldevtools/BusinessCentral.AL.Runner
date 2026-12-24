//! The Blob after a `WriteTo(OutStream)` that stopped at a character with XmlWriteOptions, or at the namespace of the element
//! written: it holds what was written up to the value, and the position the Blob's streams share is 0.
//!
//! The writers corpus PR 2704 measured next go on from there ([`Next::Measured`], assumption `xml-write-to-after-stop`): their
//! bytes go over the held ones from the position, a copy of another Blob replaces them. Every other writer keeps main's
//! result: main wrote the whole document, so that comes back right before the first byte of such a writer
//! ([`write_start`]), never for a call that writes nothing.

use crate::assumptions::{Assumption, assume};
use crate::stream::{BlobBuf, BlobRef, Encoding, InState};
use crate::value_codec::{Reader, put_bytes, put_u8, put_u32};

/// What a Blob keeps of the stop while only the writers above wrote into it since.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct AfterStop {
    /// What main would hold; `None` once a measured writer went on from the stop.
    pub main: Option<MainState>,
    /// [`BlobBuf::content_edits`] this belongs to: any other edit of the Blob ends it.
    pub edits: u32,
}

/// The Blob as main's write leaves it, whole and without the stop.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct MainState {
    pub bytes: Vec<u8>,
    pub pos: u32,
    /// Main's write carries the position the Blob's streams share (`stream_self_copy`).
    pub shares: bool,
}

/// Who writes next.
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum Next {
    /// A writer PR 2704 measured, through an OutStream of the default encoding.
    Measured,
    Other,
}

impl Next {
    pub(crate) fn through(enc: Encoding) -> Next {
        if enc == Encoding::MsDos {
            Next::Measured
        } else {
            Next::Other
        }
    }
}

fn state(buf: &mut BlobBuf) -> Option<&mut AfterStop> {
    let edits = buf.content_edits;
    buf.line_breaks.after_stop.as_mut().filter(|s| s.edits == edits)
}

/// A `WriteTo` stopped and `buf` holds what it kept; main would have written `whole` at its position. The same stop again
/// writes that after what main holds already.
pub(crate) fn note(buf: &mut BlobBuf, whole: &[u8], shares: bool) {
    let mut main = state(buf).and_then(|s| s.main.take()).unwrap_or_default();
    let at = main.pos as usize;
    let end = at + whole.len();
    main.bytes.splice(at..end.min(main.bytes.len()), whole.iter().copied());
    main.pos = u32::try_from(end).unwrap_or(u32::MAX);
    main.shares = shares;
    buf.line_breaks.after_stop = Some(AfterStop {
        main: Some(main),
        edits: buf.content_edits,
    });
}

/// `next` is about to write at least one byte into `buf`: it goes on from the stop, or from main's state.
pub(crate) fn before_write(buf: &mut BlobBuf, next: Next) {
    if next == Next::Other {
        return put_main_back(buf);
    }
    if let Some(s) = state(buf)
        && s.main.take().is_some()
    {
        assume(Assumption::XmlWriteToAfterStop);
    }
}

fn put_main_back(buf: &mut BlobBuf) {
    if let Some(main) = state(buf).and_then(|s| s.main.take()) {
        buf.line_breaks.after_stop = None;
        buf.write_pos = main.pos as usize;
        crate::stream_self_copy::put_bytes(buf, main.bytes, main.shares);
    }
}

/// Before a writer outside this crate that looks at the position or the bytes before it writes (a .NET object the OutStream is
/// handed to, `Query.SaveAsCsv`): main's state.
pub fn before_other_writer(b: &BlobRef) {
    before_write(&mut b.borrow_mut(), Next::Other);
}

/// Where a write of `len` bytes at `at` goes, right before it (every write into a Blob): at the stream's position after
/// [`put_main_back`], when no measured writer came first.
pub(crate) fn write_start(buf: &mut BlobBuf, at: usize, len: usize) -> usize {
    if at != buf.write_pos {
        return at;
    }
    if len > 0 {
        put_main_back(buf);
    }
    let next_edit = buf.content_edits.wrapping_add(1);
    if let Some(s) = state(buf) {
        s.edits = next_edit;
    }
    buf.write_pos
}

/// `CreateOutStream` on `buf` counted as an edit and put the position to 0: the content stays, on main too.
pub(crate) fn reopened(buf: &mut BlobBuf) {
    let before = buf.content_edits.wrapping_sub(1);
    if let Some(s) = buf.line_breaks.after_stop.as_mut().filter(|s| s.edits == before) {
        s.edits = buf.content_edits;
        if let Some(main) = &mut s.main {
            main.pos = 0;
        }
    }
}

/// Whether the next XML write into `buf` goes on from the stop: over the held bytes from the stream's position, which it
/// does not move, the byte order mark first only at position 0.
pub(crate) fn goes_on(buf: &mut BlobBuf, enc: Encoding) -> bool {
    enc == Encoding::MsDos && state(buf).is_some()
}

/// Whether `buf` holds just what a stop kept, `kept`, the position at 0: the same `WriteTo` stops there again.
pub(crate) fn holds_stop(buf: &mut BlobBuf, enc: Encoding, kept: &str) -> bool {
    let held = buf.bytes.strip_prefix(b"\xEF\xBB\xBF") == Some(kept.as_bytes());
    held && enc == Encoding::MsDos && buf.write_pos == 0 && state(buf).is_some_and(|s| s.main.is_some())
}

/// `CopyStream` without a count from `src` into `out`: the bytes of another Blob replace what a stop kept, also when there are
/// none.
pub(crate) fn before_whole_copy(out: &BlobRef, enc: Encoding, src: &InState) {
    let other = src
        .live_blob()
        .is_some_and(|b| !std::sync::Arc::ptr_eq(b, out) && b.borrow().loaded);
    let mut buf = out.borrow_mut();
    if other && enc == Encoding::MsDos && state(&mut buf).is_some_and(|s| s.main.is_some()) {
        before_write(&mut buf, Next::Measured);
        buf.line_breaks.after_stop = None;
        buf.bytes.clear();
    }
}

/// `CopyStream` between two streams of the Blob `out`: it reads from the position they share, 0 after the stop.
pub(crate) fn before_self_copy(out: &BlobRef, enc: Encoding, src: &InState) {
    if src.live_blob().is_some_and(|b| std::sync::Arc::ptr_eq(b, out)) {
        before_write(&mut out.borrow_mut(), Next::through(enc));
    }
}

/// Appends the bytes form of `s` (`LineBreakHistory::put`).
pub(crate) fn put(s: Option<&AfterStop>, out: &mut Vec<u8>) {
    let AfterStop { main, edits } = s.cloned().unwrap_or_default();
    let flags = [s.is_some(), main.is_some(), main.as_ref().is_some_and(|m| m.shares)];
    for on in flags {
        put_u8(out, u8::from(on));
    }
    let MainState { bytes, pos, .. } = main.unwrap_or_default();
    put_bytes(out, &bytes);
    put_u32(out, pos);
    put_u32(out, edits);
}

/// What [`put`] wrote; the outer `None` for bytes it did not write.
pub(crate) fn read(r: &mut Reader) -> Option<Option<AfterStop>> {
    let (on, has_main, shares) = (r.u8()? == 1, r.u8()? == 1, r.u8()? == 1);
    let bytes = r.bytes()?.to_vec();
    let main = MainState {
        bytes,
        pos: r.u32()?,
        shares,
    };
    let edits = r.u32()?;
    Some(on.then_some(AfterStop {
        main: has_main.then_some(main),
        edits,
    }))
}

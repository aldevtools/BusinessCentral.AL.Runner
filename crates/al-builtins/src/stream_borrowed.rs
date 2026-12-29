//! The AL streams a DotNet `GZipStream` works on (al-vm `dotnet/gzip_read.rs`): .NET and AL each have their own position.
//!
//! An `InStream`: BC keeps one .NET position per Blob, next to the position of each AL stream ([`Stand`], corpus PR 2641, codeunit
//! 95301 "GZip DotNet Bad Trailer"). What moves it:
//! - .NET reads from there on, and AL's positions stay (GZipDotNet_InStreamAfterRead, GZipDotNet_InStreamAfterDispose).
//! - A call on any `InStream` of the Blob, and a new `GZipStream` on it, puts it where that stream stands after the call
//!   (GZipDotNet_CopyToOutStream_AfterALUsedTheInStream, .._AnotherInStreamUsed, .._AnotherInStreamThenTheFirst).
//! - `Position := n` and `ResetPosition` put it where the stream stood before them (.._AfterPositionSet, .._AfterResetPosition).
//! - A call that reads the stream to its end without moving it (a media import, a hash, `HttpContent.WriteFrom`, `ReadFrom` of XML and
//!   JSON) puts it at the end (.._AfterMediaHashAndHttp, .._AfterXmlPortXmlAndJson, .._AfterAFailedParse); `ToBase64` does so on some
//!   versions only (.._AfterToBase64, [`read_by_base64`]).
//! - A write puts it at the end of the written bytes, also a write of nothing and one by .NET (.._BlobWrittenThenAUse,
//!   .._AUseThenBlobWritten, .._AfterAWriteOfNothing, .._AfterDotNetWroteTheBlob). `Modify`, `CalcFields`, `CreateOutStream` and
//!   `Blob.Import` alone leave it (.._BlobFieldStoredAndLoaded, .._AfterBlobImport).
//!
//! `CreateInStream` into the same variable leaves the `GZipStream` with the stream it was made on (GZipDotNet_InStreamCreatedAgain).
//!
//! An `OutStream`: `CopyTo` writes at AL's position and leaves it, so the next write goes over the copied bytes
//! (GZipDotNet_CopyToOutStream_TargetInUse). Where the stream stands after that write depends on the writer ([`Route`]); a writer no
//! cell measures goes on after the copied bytes, as on main ([`past_the_copy`]).
//!
//! Only streams of a Blob are measured: an `InStream` that reads none and the streams of a `File` are not [`open`]ed.
//!
//! [`write_routed`] places the bytes of every writer but two: `OutStream.Write` itself, and an XML `WriteTo`, which
//! `xml/write_to_position.rs` `write_ruled` places because it encodes per declaration and puts the root element apart.
//!
//! Entry points: `open`, `Lent::untouched`, `Lent::rest`, `Lent::took`, `left`, `read_to_end_of`, `write_in_place`, `write_routed`.

use crate::assumptions::{Assumption, assume};
use crate::native::{Ctx, Signal, unsupported};
use crate::stream::{BlobBuf, BlobCell, BlobRef, InState, out_buf, render_pending_error, with_in, write_bytes_at_pos};
use crate::stream_state::{StreamState, state};
use crate::value::{LibraryValue, Value};
use std::sync::{Arc, Weak};

/// Where .NET stands in a Blob a `GZipStream` was made on (`LiveView::dotnet`); a Blob without one has none.
#[derive(Clone, Debug)]
pub struct Stand {
    at: usize,
    /// The stream of the last AL call, when that call put .NET where the stream stands.
    reader: Option<Arc<()>>,
    /// AL moved it since the last .NET call.
    by_al: bool,
}

/// What an `InStream` keeps for the `GZipStream`s made on it ([`InState::borrowed`]).
#[derive(Clone, Debug, Default)]
pub struct Borrowed {
    /// Tells the stream from one created again in the same variable.
    token: Arc<()>,
    /// A .NET call read from it: what AL and .NET find in it from then on rests on `gzip-read-content`.
    read: bool,
}

/// An AL use of the stream starts, by any route (`stream_live_view::follow`). After a .NET read, what AL finds is
/// `gzip-read-content`'s.
pub(crate) fn used_by_al(s: &mut InState) {
    if s.borrowed.as_ref().is_some_and(|b| b.read) {
        assume(Assumption::GZipReadContent);
    }
    let Some(blob) = s.live_blob().filter(|b| b.borrow().live_view.dotnet.is_some()).cloned() else {
        return;
    };
    let (at, token) = (s.pos.get(), s.borrowed.get_or_insert_default().token.clone());
    blob.borrow_mut().live_view.dotnet = Some(Stand {
        at,
        reader: Some(token),
        by_al: true,
    });
}

/// The AL use that [`used_by_al`] began ends with the stream at byte `at` of `buf`; without it .NET stands where
/// that use began.
pub fn left(buf: &mut BlobBuf, at: usize) {
    if let Some(stand) = buf.live_view.dotnet.as_mut().filter(|s| s.reader.is_some()) {
        stand.at = at;
    }
}

/// [`left`] for a stream at hand.
pub fn left_in(s: &InState) {
    if let Some(blob) = s.live_blob().filter(|b| b.borrow().live_view.dotnet.is_some()) {
        left(&mut blob.borrow_mut(), s.pos.get());
    }
}

/// Moves the stream to byte `at` outside `with_in`: .NET stands there too.
pub fn move_to(s: &mut InState, at: usize) {
    s.pos.set(at);
    left_in(s);
}

/// Where the stream stands before AL moves it, for [`put_at`]; `None` without a .NET position, so that asking does not count as a use
/// of a position an import kept.
pub(crate) fn stood_at(s: &InState) -> Option<usize> {
    s.live_blob()
        .is_some_and(|b| b.borrow().live_view.dotnet.is_some())
        .then(|| s.pos.get())
}

/// `Base64Convert.ToBase64` reads the `InStream` `v` with `read`: which byte .NET stands at then depends on the BC version
/// (GZipDotNet_CopyToOutStream_AfterToBase64).
pub(crate) fn read_by_base64<T>(
    c: &dyn Ctx,
    v: &mut Value,
    read: impl FnOnce(&mut Value) -> Result<T, Signal>,
) -> Result<T, Signal> {
    let before = in_state_of(v, |s| s.pos.get());
    let done = read(v)?;
    in_state_of(v, |s| {
        if let Some(blob) = s.live_blob().filter(|b| b.borrow().live_view.dotnet.is_some()) {
            match before.filter(|_| c.to_base64_leaves_dotnet_in_place()) {
                Some(at) => put_at(&mut blob.borrow_mut(), at),
                None => read_to_end(s),
            }
        }
    });
    Ok(done)
}

/// The stream's bytes were read to the end while its position stayed (`stream::hand_to_content`, the `ReadFrom` of JSON and XML): .NET
/// stands at the end.
pub(crate) fn read_to_end_of(v: &Value) {
    in_state_of(v, |s| read_to_end(s));
}

/// [`read_to_end_of`] for the state itself.
pub(crate) fn read_to_end(s: &InState) {
    read_up_to(s, s.len());
}

/// A call read the stream up to byte `at`, which is not where main leaves the stream: .NET stands there (`BigText.Read` up to a zero
/// byte, GZipDotNet_CopyToOutStream_AfterBigTextUpToAZeroByte).
pub(crate) fn read_up_to(s: &InState, at: usize) {
    if let Some(blob) = s.live_blob() {
        put_at(&mut blob.borrow_mut(), at);
    }
}

/// AL put .NET at byte `at` of `buf` and no stream stands there: `Position := n` and `ResetPosition` (`at` is the old position), a write
/// (its end).
pub(crate) fn put_at(buf: &mut BlobBuf, at: usize) {
    if let Some(stand) = &mut buf.live_view.dotnet {
        *stand = Stand {
            at,
            reader: None,
            by_al: true,
        };
    }
}

/// The `InStream` `v` is handed to other .NET code, which counts as an AL use.
pub fn handed_to_dotnet(v: &Value) {
    in_state_of(v, used_by_al);
}

/// .NET read `blob` through a `Stream` variable and stands at byte `at` (GZipDotNet_CopyToOutStream_AfterDotNetUsedTheInStream `net
/// stream byte`).
pub fn read_by_dotnet(blob: &BlobRef, at: usize) {
    put_at(&mut blob.borrow_mut(), at);
}

/// The Blob of an `InStream` a .NET object keeps and reads later.
pub struct Kept {
    blob: Weak<BlobCell>,
    /// A cell shows where such an object leaves .NET.
    measured: bool,
}

/// [`Kept`] of the `InStream` `v`; `measured` when a cell has an object made this way on a Blob a `GZipStream` was made on before.
pub fn kept_by_dotnet(v: &Value, measured: bool) -> Option<Kept> {
    in_state_of(v, |s| {
        let blob = s.live_blob()?;
        Some(Kept {
            blob: Arc::downgrade(blob),
            measured: measured && blob.borrow().live_view.dotnet.is_some(),
        })
    })?
}

impl Kept {
    /// The object read its stream, `to_end` when to the end. Without a cell .NET stays where it stood, as on main, and what comes next
    /// is marked.
    pub fn read(&self, to_end: bool) {
        let Some(blob) = self.blob.upgrade() else { return };
        if self.measured && to_end {
            let end = blob.borrow().visible().len();
            read_by_dotnet(&blob, end);
        } else if let Some(stand) = &mut blob.borrow_mut().live_view.dotnet {
            stand.by_al = true;
        }
    }
}

/// The `InStream` a `GZipStream` was made on, as the `GZipStream` last saw it. The Blob reference is weak, because the Blob code
/// counts the strong ones.
#[derive(Clone, Debug)]
pub struct Lent {
    token: Arc<()>,
    blob: Weak<BlobCell>,
    /// The edits of the Blob but `CreateOutStream`.
    edits: u32,
}

fn in_state_of<T>(v: &Value, f: impl FnOnce(&mut InState) -> T) -> Option<T> {
    let Value::Library(_, h) = v else { return None };
    match &mut *h.borrow_mut() {
        LibraryValue::InStream(s) => Some(f(s)),
        _ => None,
    }
}

fn edits(blob: &BlobRef) -> u32 {
    let buf = blob.borrow();
    buf.line_breaks.edits_but_opens(buf.content_edits)
}

/// A .NET call on `blob` ends at byte `at`.
fn dotnet_at(blob: &BlobRef, at: usize) {
    blob.borrow_mut().live_view.dotnet = Some(Stand {
        at,
        reader: None,
        by_al: false,
    });
}

/// A `GZipStream` is made on `v`: the .NET position goes to AL's. `None` for a stream that is not of a Blob.
pub fn open(v: &Value) -> Option<Lent> {
    in_state_of(v, |s| {
        let blob = s.live_blob().filter(|b| !b.borrow().file)?.clone();
        let b = s.borrowed.get_or_insert_default();
        if b.read {
            assume(Assumption::GZipReadContent);
        }
        dotnet_at(&blob, s.pos.get());
        Some(Lent {
            token: b.token.clone(),
            blob: Arc::downgrade(&blob),
            edits: edits(&blob),
        })
    })?
}

impl Lent {
    /// Runs `f` on the stream in `v`, unless that is another one than the `GZipStream` was made on.
    fn on_own<T>(&self, v: &Value, f: impl FnOnce(&mut InState) -> T) -> Option<T> {
        in_state_of(v, |s| {
            let own = s.borrowed.as_ref().is_some_and(|b| Arc::ptr_eq(&b.token, &self.token));
            own.then(|| f(s))
        })?
    }

    /// The Blob, when the variable holds another stream now. `None` for one that is gone or that another buffer replaced.
    fn blob_alone(&self) -> Option<BlobRef> {
        self.blob.upgrade().filter(|b| !b.borrow().live_view.has_replacement())
    }

    /// Whether AL left the stream and its Blob alone since the last .NET call; another `GZipStream` may have read.
    pub fn untouched(&self, v: &Value) -> bool {
        let blob = self.on_own(v, |s| {
            crate::stream_live_view::settle(s);
            s.live_blob().cloned()
        });
        let blob = blob.unwrap_or_else(|| self.blob_alone());
        blob.is_some_and(|b| {
            std::ptr::eq(self.blob.as_ptr(), Arc::as_ptr(&b))
                && b.borrow().live_view.dotnet.as_ref().is_some_and(|s| !s.by_al)
                && edits(&b) == self.edits
        })
    }

    /// The byte .NET stands at and what `f` makes of the bytes from there on; `None` when the variable holds another stream and the
    /// Blob is gone or replaced. The position itself moves with [`Lent::took`].
    pub fn rest<T>(&self, v: &mut Value, f: impl FnOnce(&[u8]) -> T) -> Result<Option<(usize, T)>, Signal> {
        let own = self.on_own(v, |s| {
            crate::stream_live_view::settle(s);
            let stand = s.live_blob().and_then(|b| b.borrow().live_view.dotnet.clone());
            // Its own last call: where the stream stands now.
            let at = match &stand {
                Some(Stand { at, reader, .. }) if !reader.as_ref().is_some_and(|r| Arc::ptr_eq(r, &self.token)) => *at,
                _ => s.pos.get(),
            };
            (stand, at, s.borrowed.clone())
        });
        let Some((stand, at, borrowed)) = own else {
            assume(Assumption::GZipReadContent);
            let Some(blob) = self.blob_alone() else {
                return Ok(None);
            };
            let mut buf = blob.borrow_mut();
            if let Some(report) = &buf.render_pending {
                return Err(render_pending_error(report));
            }
            buf.line_breaks.in_uses += 1;
            let at = buf.live_view.dotnet.as_ref().map_or(0, |s| s.at);
            return Ok(Some((at, f(buf.visible().get(at..).unwrap_or_default()))));
        };
        // The read goes through `with_in` for its refusals and is no use by AL.
        let rest = with_in(Some(v), |s| Ok(s.with_data(|d| f(d.get(at..).unwrap_or_default()))))?;
        in_state_of(v, |s| {
            s.borrowed = borrowed;
            if let Some(blob) = s.live_blob() {
                blob.borrow_mut().live_view.dotnet = stand;
            }
        });
        Ok(Some((at, rest)))
    }

    /// A .NET call read up to byte `to`.
    pub fn took(&mut self, v: &Value, to: usize) {
        let own = self.on_own(v, |s| {
            if let Some(b) = &mut s.borrowed {
                b.read = true;
            }
            s.live_blob().cloned()
        });
        if let Some(blob) = own.unwrap_or_else(|| self.blob.upgrade()) {
            dotnet_at(&blob, to);
            self.edits = edits(&blob);
            self.blob = Arc::downgrade(&blob);
        }
    }
}

/// Where a write that is not `OutStream.Write` goes and where it leaves the stream ([`write_routed`]).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Route {
    /// At the stream's position, over what is there, and the position stays: a query as Xml, `Media.ExportStream`, a report as Xml.
    /// After a `CopyTo(OutStream)`: GZipDotNet_CopyToOutStream_ThenQuery, .._ThenMedia, .._ThenReport. Elsewhere, in a Blob and a
    /// File, assumed `xml-write-declared-encoding`, as every other route's place outside a copy.
    Stays,
    /// As [`Route::Stays`]; into a File it closes the File's stream ([`crate::file_streams::closed_check`]).
    SaveAsCsv,
    /// As [`Route::Stays`] after a `CopyTo(OutStream)`, where alone it is measured: `FromBase64`, an `XmlDocument`
    /// (.._ThenCopyStreamAndBase64, .._ThenXml). Elsewhere as [`Route::Unmeasured`].
    StaysAfterCopy,
    /// At the stream's position, which goes to the end of the content: an XMLport as Xml (after a copy .._ThenXmlPort).
    ToTheEnd,
    /// As [`Route::ToTheEnd`]: an XMLport as VariableText or FixedText. After a `CopyTo(OutStream)` no cell measures it.
    TextPort,
    /// No cell measures it: main's answer, after the copied bytes and where main left the stream ([`to_mains_place`]).
    Unmeasured,
}

/// Writes `bytes` to the stream position of `blob` as `route` says. Refused: [`to_mains_place`].
pub fn write_routed(blob: &BlobRef, bytes: &[u8], route: Route) -> Result<(), Signal> {
    write_placed(blob, bytes, route, true)
}

/// [`write_routed`] of an XMLport or a query as Xml, which leaves its byte order mark out where [`unmarked_behind_bytes`] says.
pub fn write_export(blob: &BlobRef, bytes: &[u8], route: Route) -> Result<(), Signal> {
    let exports_only = {
        let buf = blob.borrow();
        buf.bytes.is_empty() || buf.line_breaks.exports_only == Some(buf.content_edits)
    };
    // The one exception to the mark rule. BC writes one mark (matrix row XMLport then XMLport), main's answer stays behind
    // content that XML exports alone wrote until corpus PR 2976 is pinned; then delete this exception and
    // `LineBreakHistory::exports_only`.
    let written = if exports_only {
        bytes
    } else {
        unmarked_behind_bytes(blob, bytes)
    };
    // A mark that stays behind content is main's byte, not BC's: nothing behind it is measured.
    let kept_mark = exports_only
        && blob.borrow().write_pos != 0
        && (bytes.starts_with(&[0xFF, 0xFE]) || bytes.starts_with(&[0xEF, 0xBB, 0xBF]));
    write_placed(blob, written, route, written.len() == bytes.len())?;
    if exports_only {
        let mut buf = blob.borrow_mut();
        buf.line_breaks.exports_only = Some(buf.content_edits);
        if kept_mark {
            buf.line_breaks.measured_place = None;
        }
    }
    Ok(())
}

/// `mains`: main writes the same bytes.
fn write_placed(blob: &BlobRef, bytes: &[u8], route: Route, mains: bool) -> Result<(), Signal> {
    crate::file_streams::closed_check(&blob.borrow())?;
    let ahead = blob.borrow().dotnet_ahead;
    if route == Route::Unmeasured || (route, ahead) == (Route::StaysAfterCopy, false) {
        to_mains_place(blob)?;
    }
    if matches!(route, Route::Unmeasured | Route::TextPort) {
        past_the_copy(blob);
    }
    let (at, kept, measured) = {
        let buf = blob.borrow();
        (buf.write_pos, buf.xml_position, measured_next(&buf))
    };
    crate::stream::write_bytes(blob, bytes);
    let mut buf = blob.borrow_mut();
    match (route, ahead) {
        (Route::Stays | Route::SaveAsCsv | Route::StaysAfterCopy, true) => {
            buf.write_pos = at;
            buf.dotnet_ahead = true;
        }
        (Route::ToTheEnd, true) => {
            buf.write_pos = buf.bytes.len();
            buf.dotnet_ahead = false;
        }
        (Route::SaveAsCsv, false) if buf.file => buf.file_streams.closed = state(&buf) == StreamState::Only,
        (Route::Stays | Route::SaveAsCsv, false) => {
            let end = buf.write_pos;
            keep_position(&mut buf, at, (mains && !kept).then_some(end));
        }
        // A second OutStream on old content is not measured: it stays behind its own bytes, as main's.
        (Route::ToTheEnd | Route::TextPort, false)
            if buf.write_pos < buf.bytes.len()
                && (kept || (state(&buf), buf.line_breaks.out_opens()) == (StreamState::Only, 1)) =>
        {
            assume(Assumption::XmlWriteDeclaredEncoding);
            buf.write_pos = buf.bytes.len();
        }
        _ => {}
    }
    // The routes the writer matrix measured outside a copy.
    note_measured(
        &mut buf,
        measured && !ahead && !matches!(route, Route::Unmeasured | Route::StaysAfterCopy),
    );
    Ok(())
}

/// Whether writers of the writer matrix (corpus PR 2976) alone set the stream's position
/// ([`crate::stream_line_breaks::LineBreakHistory::measured_place`]).
pub fn position_measured(buf: &BlobBuf) -> bool {
    state(buf) == StreamState::Only && buf.line_breaks.measured_place == Some(buf.content_edits)
}

/// Asked before a measured writer: whether [`position_measured`] holds after it.
pub(crate) fn measured_next(buf: &BlobBuf) -> bool {
    (state(buf) == StreamState::Only && buf.bytes.is_empty()) || position_measured(buf)
}

/// Records after a measured writer what [`measured_next`] answered before it.
pub(crate) fn note_measured(buf: &mut BlobBuf, before: bool) {
    if before {
        buf.line_breaks.measured_place = Some(buf.content_edits);
    }
}

/// The stream stands at `at` by the rule of assumption `xml-write-declared-encoding`; main's write gives the same bytes and leaves it
/// at `main_end`, or gives others. An unmeasured state keeps main's place.
pub(crate) fn keep_position(buf: &mut BlobBuf, at: usize, main_end: Option<usize>) {
    if !crate::stream_state::measured(buf) {
        return;
    }
    buf.write_pos = at;
    buf.xml_position = true;
    let edits = buf.content_edits;
    buf.line_breaks.main_end = main_end.and_then(|end| u32::try_from(end).ok()).map(|end| (edits, end));
}

/// For a writer that no cell measures at a position [`keep_position`] set: the stream goes where main's write left it, and the writer
/// gives main's answer. Refused when the bytes are not main's: main's answer is not there.
pub fn to_mains_place(blob: &BlobRef) -> Result<(), Signal> {
    let mut buf = blob.borrow_mut();
    if !buf.xml_position {
        return Ok(());
    }
    let edits = buf.content_edits;
    let Some((_, end)) = buf.line_breaks.main_end.take().filter(|(at, _)| *at == edits) else {
        return unsupported(
            "a write into a stream behind an XML document or an export, by a writer whose place there is not measured",
        );
    };
    buf.write_pos = end as usize;
    buf.xml_position = false;
    Ok(())
}

/// The Blob of `stream` when a `CopyTo(OutStream)` left it in front of the copied bytes and `measured` holds for the write that comes;
/// for any other write the position goes [`past_the_copy`].
pub(crate) fn over_the_copy(
    stream: &Value,
    measured: impl FnOnce() -> Result<bool, Signal>,
) -> Result<Option<BlobRef>, Signal> {
    let Value::Library(_, h) = stream else { return Ok(None) };
    let blob = match &*h.borrow() {
        LibraryValue::OutStream(blob, ..) if blob.borrow().dotnet_ahead => blob.clone(),
        _ => return Ok(None),
    };
    if measured()? {
        return Ok(Some(blob));
    }
    past_the_copy(&blob);
    Ok(None)
}

/// [`write_routed`] into the `OutStream` `stream`.
pub(crate) fn write_raw_routed(stream: &mut Value, bytes: &[u8], route: Route) -> Result<(), Signal> {
    let (blob, _) = out_buf(Some(stream))?;
    write_routed(&blob, bytes, route)
}

/// `bytes` as an XMLport or a query as Xml writes them: with the byte order mark only at position 0. After a `CopyTo(OutStream)`:
/// GZipDotNet_CopyToOutStream_AfterAWrite_ThenAnExport, .._ThenAnAlWrite_ThenAnExport; elsewhere assumed
/// `xml-write-declared-encoding`. A report as Xml keeps its mark at every position and goes through [`write_routed`].
fn unmarked_behind_bytes<'a>(blob: &BlobRef, bytes: &'a [u8]) -> &'a [u8] {
    let buf = blob.borrow();
    // In an unmeasured state main's answer stays, which leaves the mark out after a `CopyTo(OutStream)` alone.
    if buf.write_pos == 0 || !(buf.dotnet_ahead || crate::stream_state::measured(&buf)) {
        return bytes;
    }
    let unmarked = bytes
        .strip_prefix(&[0xFF, 0xFE])
        .or_else(|| bytes.strip_prefix(&[0xEF, 0xBB, 0xBF]));
    if unmarked.is_some() && !buf.dotnet_ahead {
        assume(Assumption::XmlWriteDeclaredEncoding);
    }
    unmarked.unwrap_or(bytes)
}

/// The position goes behind every byte written since the first `CopyTo(OutStream)`, where main leaves it: for a write no cell measures
/// there.
pub fn past_the_copy(blob: &BlobRef) {
    let mut buf = blob.borrow_mut();
    if std::mem::take(&mut buf.dotnet_ahead) {
        assume(Assumption::GZipReadContent);
        let len = buf.bytes.len();
        buf.write_pos = match buf.live_view.copied_end {
            0 => len,
            end => end.max(buf.write_pos).min(len),
        };
    }
}

/// Whether a `CopyStream` of the whole InStream `src` into `out` ends the Blob behind the copied bytes: after a `CopyTo(OutStream)` into it
/// (corpus PR 2641, GZipDotNet_CopyToOutStream_ThenCopyStreamAndBase64) and into a Blob a `GZipStream` reads (.._AfterAWriteOfNothing,
/// .._AfterAShortCopyStream). `stream_copy_cut` decides about any other copy; one from a stream of the same Blob is not measured.
pub fn copy_cuts(out: &BlobRef, src: &InState) -> bool {
    if src.live_blob().is_some_and(|b| Arc::ptr_eq(b, out)) {
        return false;
    }
    let buf = out.borrow();
    buf.dotnet_ahead || buf.live_view.dotnet.is_some()
}

/// The Blob ends where the `CopyStream` that [`copy_cuts`] ended.
pub fn cut_after_copy(out: &BlobRef) {
    let mut buf = out.borrow_mut();
    let end = buf.write_pos;
    if end < buf.bytes.len() {
        assume(Assumption::GZipReadContent);
        buf.bytes.truncate(end);
        buf.dotnet_ahead = false;
    }
}

/// `CopyTo(OutStream)`: `bytes` go to the stream's position, over what is there, and the position stays. The stream of a `File` is
/// not measured and moves on, as main's.
pub fn write_in_place(target: &mut Value, bytes: &[u8]) -> Result<(), Signal> {
    let (b, _) = out_buf(Some(target))?;
    to_mains_place(&b)?;
    let at = b.borrow().write_pos;
    let before = if b.borrow().dotnet_ahead {
        b.borrow().live_view.copied_end
    } else {
        0
    };
    let (_, end) = write_bytes_at_pos(&b, at, bytes);
    let mut buf = b.borrow_mut();
    if !buf.file && !bytes.is_empty() {
        buf.write_pos = end - bytes.len();
        buf.dotnet_ahead = true;
        buf.live_view.copied_end = end.max(before);
    }
    Ok(())
}

#[cfg(test)]
#[path = "stream_borrowed_tests.rs"]
mod tests;

//! The AL streams a DotNet `GZipStream` works on (al-vm `dotnet/gzip_read.rs`): .NET and AL each have their own position.
//!
//! An `InStream`: BC keeps one .NET position per Blob, next to the position of each AL stream ([`Stand`], corpus PR 2641, codeunit
//! 95301 "GZip DotNet Bad Trailer"). What moves it:
//! - .NET reads from there on, and AL's positions stay (GZipDotNet_InStreamAfterRead, GZipDotNet_InStreamAfterDispose).
//! - A call on any `InStream` of the Blob, and a new `GZipStream` on it, puts it where that stream stands after the call
//!   (GZipDotNet_CopyToOutStream_AfterALUsedTheInStream, .._AnotherInStreamUsed, .._AnotherInStreamThenTheFirst).
//! - `Position := n` and `ResetPosition` put it where the stream stood before them (.._AfterPositionSet, .._AfterResetPosition).
//! - An AL write of at least one byte puts it at the end of the written bytes (.._BlobWrittenThenAUse, .._AUseThenBlobWritten). `Modify`,
//!   `CalcFields` and `CreateOutStream` alone leave it (.._BlobFieldStoredAndLoaded).
//!
//! `CreateInStream` into the same variable leaves the `GZipStream` with the stream it was made on (GZipDotNet_InStreamCreatedAgain).
//!
//! An `OutStream`: `CopyTo` writes at AL's position and leaves it, so the next write goes over the copied bytes
//! (GZipDotNet_CopyToOutStream_TargetInUse).
//!
//! Only streams of a Blob are measured: an `InStream` that reads none and the streams of a `File` are not [`open`]ed.
//!
//! Entry points: `open`, `Lent::untouched`, `Lent::rest`, `Lent::took`, `left`, `write_in_place`.

use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::stream::{BlobBuf, BlobCell, BlobRef, InState, out_buf, render_pending_error, with_in, write_bytes_at_pos};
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
    /// A .NET call read from it since AL's last use.
    read: bool,
}

/// An AL use of the stream starts, by any route (`stream_live_view::follow`). After a .NET read, what AL finds is
/// `gzip-read-content`'s.
pub(crate) fn used_by_al(s: &mut InState) {
    if s.borrowed.as_mut().is_some_and(|b| std::mem::take(&mut b.read)) {
        assume(Assumption::GZipReadContent);
    }
    let Some(blob) = s.live_blob().filter(|b| b.borrow().live_view.dotnet.is_some()).cloned() else {
        return;
    };
    let (at, token) = (s.pos, s.borrowed.get_or_insert_default().token.clone());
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
        left(&mut blob.borrow_mut(), s.pos);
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
        if std::mem::take(&mut b.read) {
            assume(Assumption::GZipReadContent);
        }
        dotnet_at(&blob, s.pos);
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

    /// The bytes from the .NET position on, with the byte they start at; `None` when the variable holds another stream and the
    /// Blob is gone or replaced. The position itself moves with [`Lent::took`].
    pub fn rest(&self, v: &mut Value) -> Result<Option<(usize, Vec<u8>)>, Signal> {
        let own = self.on_own(v, |s| {
            crate::stream_live_view::settle(s);
            let stand = s.live_blob().and_then(|b| b.borrow().live_view.dotnet.clone());
            // Its own last call: where the stream stands now.
            let at = match &stand {
                Some(Stand { at, reader, .. }) if !reader.as_ref().is_some_and(|r| Arc::ptr_eq(r, &self.token)) => *at,
                _ => s.pos,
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
            return Ok(Some((at, buf.visible().get(at..).unwrap_or_default().to_vec())));
        };
        // The read goes through `with_in` for its refusals and is no use by AL.
        let rest = with_in(Some(v), |s| {
            Ok(s.with_data(|d| d.get(at..).unwrap_or_default().to_vec()))
        })?;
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

/// `CopyTo(OutStream)`: `bytes` go to the stream's position, over what is there, and the position stays. The stream of a `File` is
/// not measured and moves on, as main's.
pub fn write_in_place(target: &mut Value, bytes: &[u8]) -> Result<(), Signal> {
    let (b, _) = out_buf(Some(target))?;
    let at = b.borrow().write_pos;
    let (_, end) = write_bytes_at_pos(&b, at, bytes);
    let mut buf = b.borrow_mut();
    if !buf.file && !bytes.is_empty() {
        buf.write_pos = end - bytes.len();
        buf.dotnet_ahead = true;
    }
    Ok(())
}

#[cfg(test)]
#[path = "stream_borrowed_tests.rs"]
mod tests;

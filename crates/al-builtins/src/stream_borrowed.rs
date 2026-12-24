//! The AL streams a DotNet `GZipStream` works on (al-vm `dotnet/gzip_read.rs`): .NET and AL each have their own position.
//!
//! An `InStream`: .NET reads from its position on and AL's stays (corpus PR 2641, codeunit 95301 "GZip DotNet Bad Trailer",
//! GZipDotNet_InStreamAfterRead, GZipDotNet_InStreamAfterDispose). Making a `GZipStream` on it and every use of it by AL set the .NET
//! position back to AL's (GZipDotNet_CopyToOutStream_AfterALUsedTheInStream, GZipDotNet_TwoGZipStreamsTakingTurns). `CreateInStream`
//! into the same variable leaves the `GZipStream` with the stream it was made on (GZipDotNet_InStreamCreatedAgain).
//!
//! An `OutStream`: `CopyTo` writes at AL's position and leaves it, so the next write goes over the copied bytes
//! (GZipDotNet_CopyToOutStream_TargetInUse).
//!
//! Only streams of a Blob are measured: an `InStream` that reads none and the streams of a `File` are not [`open`]ed.
//!
//! Entry points: `open`, `Lent::since`, `Lent::rest`, `Lent::took`, `write_in_place`.

use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::stream::{BlobCell, InState, out_buf, with_in, write_bytes_at_pos};
use crate::value::{LibraryValue, Value};
use std::sync::{Arc, Weak};

/// Where .NET stands in an `InStream`.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
enum NetPosition {
    /// At AL's position.
    #[default]
    AtAl,
    /// At this byte: a .NET call read up to it.
    At(usize),
    /// A copy raised part way: where it stood is not tracked.
    Unknown,
}

/// What an `InStream` keeps for the `GZipStream`s made on it ([`InState::borrowed`]).
#[derive(Clone, Debug, Default)]
pub struct Borrowed {
    /// Tells the stream from one created again in the same variable.
    token: Arc<()>,
    net: NetPosition,
    /// The uses AL made of the stream.
    al_uses: u32,
}

/// An AL use of the stream, by any route (`stream_live_view::follow`). After a .NET read, what AL finds is `gzip-read-content`'s.
pub(crate) fn used_by_al(s: &mut InState) {
    if let Some(b) = &mut s.borrowed {
        b.al_uses = b.al_uses.wrapping_add(1);
        if std::mem::take(&mut b.net) != NetPosition::AtAl {
            assume(Assumption::GZipReadContent);
        }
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
    edits: u32,
    /// The uses AL made of the stream, and those of any stream on the Blob.
    al_uses: u32,
    blob_uses: u32,
    /// AL's position.
    pos: usize,
    net: NetPosition,
}

/// What happened to the stream since the `GZipStream` last saw it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Since {
    /// Nothing by AL; another `GZipStream` may have read.
    Untouched,
    /// AL used it: the .NET position is AL's.
    Used,
    /// AL set `Position` to a byte other than the first.
    Positioned,
    /// The Blob's content changed, or another buffer took its place.
    Rewritten,
    /// The variable holds another stream now; nobody used the Blob since.
    CreatedAgain,
    /// The variable holds another stream now, and the Blob was used, changed or is gone.
    Lost,
}

fn in_state_of<T>(v: &Value, f: impl FnOnce(&mut InState) -> T) -> Option<T> {
    let Value::Library(_, h) = v else { return None };
    match &mut *h.borrow_mut() {
        LibraryValue::InStream(s) => Some(f(s)),
        _ => None,
    }
}

fn lent(s: &InState) -> Option<Lent> {
    let (blob, b) = (s.live_blob()?, s.borrowed.as_ref()?);
    let buf = blob.borrow();
    Some(Lent {
        token: b.token.clone(),
        blob: Arc::downgrade(blob),
        edits: buf.content_edits,
        al_uses: b.al_uses,
        blob_uses: buf.line_breaks.in_uses,
        pos: s.pos,
        net: b.net,
    })
}

/// A `GZipStream` is made on `v`: the .NET position goes to AL's. `None` for a stream that is not of a Blob.
pub fn open(v: &Value) -> Option<Lent> {
    in_state_of(v, |s| {
        if s.live_blob()?.borrow().file {
            return None;
        }
        s.borrowed.get_or_insert_default();
        if let Some(b) = &mut s.borrowed
            && std::mem::take(&mut b.net) != NetPosition::AtAl
        {
            assume(Assumption::GZipReadContent);
        }
        lent(s)
    })?
}

impl Lent {
    pub fn since(&self, v: &Value) -> Since {
        let own = in_state_of(v, |s| {
            let same = s.borrowed.as_ref().is_some_and(|b| Arc::ptr_eq(&b.token, &self.token));
            same.then(|| (lent(s), s.moved_by_call))
        });
        let Some(Some((now, moved))) = own else {
            let kept = self.blob.upgrade().is_some_and(|b| {
                let buf = b.borrow();
                (buf.content_edits, buf.line_breaks.in_uses) == (self.edits, self.blob_uses)
            });
            return if kept { Since::CreatedAgain } else { Since::Lost };
        };
        match now {
            Some(now) if now.blob.ptr_eq(&self.blob) && now.edits == self.edits => {
                if now.al_uses == self.al_uses {
                    Since::Untouched
                } else if moved && now.pos != self.pos && now.pos != 0 {
                    Since::Positioned
                } else {
                    Since::Used
                }
            }
            _ => Since::Rewritten,
        }
    }

    /// The bytes from the .NET position on, with the byte they start at; `None` when that position is not known. The position
    /// itself moves with [`Lent::took`].
    pub fn rest(&self, v: &mut Value) -> Result<Option<(usize, Vec<u8>)>, Signal> {
        if self.since(v) == Since::CreatedAgain {
            assume(Assumption::GZipReadContent);
            let from = self.net.from(self.pos);
            return Ok(self.blob.upgrade().zip(from).map(|(blob, from)| {
                let mut buf = blob.borrow_mut();
                buf.line_breaks.in_uses += 1;
                (from, buf.visible().get(from..).unwrap_or_default().to_vec())
            }));
        }
        // The read goes through `with_in` for its refusals and is no use by AL.
        let kept = in_state_of(v, |s| s.borrowed.clone()).flatten().unwrap_or_default();
        with_in(Some(v), |s| {
            let from = kept.net.from(s.pos);
            s.borrowed = Some(kept);
            Ok(from.map(|from| (from, s.with_data(|d| d.get(from..).unwrap_or_default().to_vec()))))
        })
    }

    /// A .NET call read up to byte `to` (`None`: not known); the `GZipStream` sees the stream as it is now.
    pub fn took(&mut self, v: &Value, to: Option<usize>) {
        let net = to.map_or(NetPosition::Unknown, NetPosition::At);
        if matches!(self.since(v), Since::CreatedAgain | Since::Lost) {
            self.net = net;
            if let Some(b) = self.blob.upgrade() {
                self.blob_uses = b.borrow().line_breaks.in_uses;
            }
            return;
        }
        let now = in_state_of(v, |s| {
            if let Some(b) = &mut s.borrowed {
                b.net = net;
            }
            lent(s)
        });
        if let Some(Some(now)) = now {
            *self = now;
        }
    }
}

impl NetPosition {
    fn from(self, al: usize) -> Option<usize> {
        match self {
            NetPosition::AtAl => Some(al),
            NetPosition::At(at) => Some(at),
            NetPosition::Unknown => None,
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

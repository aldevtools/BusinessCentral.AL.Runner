//! An AL `InStream` a DotNet `GZipStream` reads from (al-vm `dotnet/gzip_read.rs`): .NET reads the bytes from the AL position on
//! and AL's own position, `EOS` and next read stay as they were (corpus PR 2641, codeunit 95301 "GZip DotNet Bad Trailer",
//! GZipDotNet_InStreamAfterRead). What a .NET read gives after AL used the stream in between is not measured, so the reader
//! compares a [`Stamp`].
//!
//! Entry points: `stamp`, `peek_rest`.

use crate::native::Signal;
use crate::stream::{BlobCell, with_in};
use crate::value::{LibraryValue, Value};
use std::sync::{Arc, Weak};

/// What changes when AL uses a stream, creates it again or writes the Blob behind it: the Blob, its content edits, the uses
/// of the stream and its position. A weak reference, because the Blob code counts the strong ones.
#[derive(Clone, Debug)]
pub struct Stamp {
    blob: Weak<BlobCell>,
    edits: u32,
    uses: u32,
    pos: usize,
}

impl PartialEq for Stamp {
    fn eq(&self, other: &Self) -> bool {
        self.blob.ptr_eq(&other.blob) && (self.edits, self.uses, self.pos) == (other.edits, other.uses, other.pos)
    }
}

/// The stamp of an `InStream` over a Blob; `None` for any other value.
pub fn stamp(v: &Value) -> Option<Stamp> {
    let Value::Library(_, h) = v else { return None };
    let LibraryValue::InStream(s) = &*h.borrow() else {
        return None;
    };
    let blob = s.live_blob()?;
    let edits = blob.borrow().content_edits;
    Some(Stamp {
        blob: Arc::downgrade(blob),
        edits,
        uses: s.uses,
        pos: s.pos,
    })
}

/// The bytes from the AL position on; the position stays. It counts as a use, so another reader of the stream sees it.
pub fn peek_rest(v: &mut Value) -> Result<Vec<u8>, Signal> {
    with_in(Some(v), |s| Ok(s.rest()))
}

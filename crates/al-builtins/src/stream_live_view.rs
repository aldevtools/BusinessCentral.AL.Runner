//! An `InStream` on a Blob field is a view of the buffer the field holds, with a position of its own: when a measured route
//! replaces that buffer's content, the stream reads the new content from where it stood (assumption `instream-live-view`,
//! al-runner issue 10529, open corpus PR 2077, InStreamBeforeBlobWrite.al). A copy of a buffer is no part of that view.
//!
//! BC measured on 27.5, 28.5 and 29.0: a reader made before `Temp Blob.FromFieldRef`, `FromRecord`, `FromRecordRef` or
//! `Rec.Data := Other.Data` (:154, :183, :212, :241, :511, :765) reads the new content, and `Clear` of the Temp Blob leaves
//! it reading nothing (:330). The runner replaces the field's buffer by a copy at an assignment (al-vm `blob_transfer`), so
//! the old buffer links to its successor ([`assigned_over`], [`detached`]) and the stream follows the link at its next use
//! ([`follow`]). A `CalcFields` that loads other bytes into the buffer in place ([`load_bytes`]) and a successor leave the stream
//! past the end of what the buffer holds when the content shrank: BC then reads bytes of freed memory (:154, :511, :670 `full`
//! cells, not asserted), so [`refuse_read_past_end`] refuses a read there (EOS and Length answer).
//!
//! Entry points: [`follow`], [`refuse_read_past_end`], [`assigned_over`], [`detached`], [`load_bytes`], [`LiveView`].

use crate::assumptions::{Assumption, assume};
use crate::native::{Signal, unsupported};
use crate::stream::{BlobBuf, BlobRef, InState, Source, new_blob};

/// The link of a buffer to the buffer that took its place in the field.
#[derive(Debug, Default)]
pub struct LiveView {
    /// The buffer an assignment (or a `Clear` of the Temp Blob) put in the place of this one.
    successor: Option<BlobRef>,
    /// A measured route replaced the bytes of this buffer, so a stream standing past their end reads freed memory in BC.
    replaced: bool,
}

/// A copy of a buffer stands in no view: it is no successor and replaced nothing.
impl Clone for LiveView {
    fn clone(&self) -> Self {
        LiveView::default()
    }
}

impl LiveView {
    /// Whether `other` links to the same successor and carries the same mark (`BlobBuf::differing_fields`).
    pub(crate) fn same_as(&self, other: &LiveView) -> bool {
        let same_link = match (&self.successor, &other.successor) {
            (None, None) => true,
            (Some(a), Some(b)) => std::sync::Arc::ptr_eq(a, b),
            _ => false,
        };
        same_link && self.replaced == other.replaced
    }
}

/// `Target.Field := Source` (al-vm `blob_transfer`) gave the field the buffer `new` in the place of `old`: the streams on `old`
/// read `new` (corpus PR 2077, InStreamBeforeBlobWrite.al:511 Rec.Data := Other.Data, :154 FromFieldRef).
pub fn assigned_over(old: &BlobRef, new: &BlobRef) {
    if std::sync::Arc::ptr_eq(old, new) {
        return;
    }
    new.borrow_mut().live_view.replaced = true;
    old.borrow_mut().live_view.successor = Some(new.clone());
}

/// `Clear` of the Temp Blob that holds `old` (InStreamBeforeBlobWrite.al:330): the streams on it read nothing from now on.
pub fn detached(old: &BlobRef) {
    old.borrow_mut().live_view.successor = Some(new_blob());
}

/// `CalcFields` loaded `bytes` into `buf` in place (InStreamBeforeBlobWrite.al:670): a stream past their end reads freed
/// memory in BC (`refuse_read_past_end`).
pub fn load_bytes(buf: &mut BlobBuf, bytes: Vec<u8>) {
    if buf.bytes != bytes {
        buf.live_view.replaced = true;
    }
    buf.bytes = bytes;
}

/// Before a use of `s`: moves it to the buffer that replaced the one it reads, keeping its position (assumption
/// `instream-live-view`), and marks it when it stands past the end of a buffer a measured route replaced.
pub(crate) fn follow(s: &mut InState) {
    let Some(mut buf) = s.live_blob().cloned() else {
        return;
    };
    let mut moved = false;
    loop {
        let next = buf.borrow().live_view.successor.clone();
        match next {
            Some(n) => {
                buf = n;
                moved = true;
            }
            None => break,
        }
    }
    if moved {
        assume(Assumption::InstreamLiveView);
        s.source = Source::Live(buf.clone());
        s.on_blob_field = false;
    }
    let b = buf.borrow();
    s.past_replaced_end = b.live_view.replaced && s.pos > b.visible().len();
}

/// A read through `s` (any use but EOS, Length, `ResetPosition` and `Position :=`, which `served` marks) refuses when `s`
/// stands past the end of a buffer a measured route replaced: BC returns bytes of freed memory there, no value is measured.
/// The refusal sits at the read, where those bytes would enter an AL variable, a copy or an output.
pub(crate) fn refuse_read_past_end(s: &InState, served: bool) -> Result<(), Signal> {
    if s.past_replaced_end && !served {
        return unsupported(
            "use of an InStream that stands past the end of a Blob whose content a Blob assignment or a CalcFields replaced (BC returns bytes of freed memory; only EOS and Length are measured)",
        );
    }
    Ok(())
}

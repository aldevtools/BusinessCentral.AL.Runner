//! A stream on a Blob field is a view of the buffer the field holds, with a position of its own: when a measured route
//! replaces that buffer's content, an `InStream` made before reads the new content from where it stood, and an `OutStream`
//! made before writes into the new content at its own position (assumption `instream-live-view`, al-runner issue 10529,
//! open corpus PR 2077, InStreamBeforeBlobWrite.al and InStreamBeforeBlobWriteCells.al). A copy of a buffer is no part of
//! that view, and neither is a record that holds the same buffer: only the streams of the record whose field is assigned follow.
//!
//! BC measured on 27.5, 28.5 and 29.0: a reader made before `Temp Blob.FromFieldRef`, `FromRecord`, `FromRecordRef` or
//! `Rec.Data := Other.Data` (:154, :183, :212, :241, :511, :765) reads the new content, and `Clear` of the Temp Blob leaves
//! it reading nothing (:330). An assignment on a copy of the record (a by-value parameter, `Copy := Rec`, `Copy`, a temporary
//! copy) reaches no stream of the first variable (Cells.al:227-357); a `var` parameter does (:246). The runner replaces the
//! field's buffer by a copy at an assignment (al-vm `blob_transfer`), so the old buffer lists the buffers that took its place
//! ([`assigned_over`], [`detached`]). The VM notes on each stream the record field it was made on ([`View::set_holder`], called
//! after `Blob.CreateInStream` and `Blob.CreateOutStream`), and the stream follows a link only to the buffer its own field
//! holds now ([`follow`], [`follow_out`]). A buffer a `CalcFields` loads other bytes into in place counts [`LiveView::reloads`],
//! one a whole copy cuts (`stream_copy_cut`) counts [`LiveView::cuts`].
//!
//! A stream that stood past the end of a replaced content reads bytes of freed memory in BC (:154, :511, :670 `full` cells,
//! and CellsAl :865-2300 for positions of 7 and more): [`refuse_read_past_end`] refuses a read there. EOS, Length, Position,
//! ResetPosition and `Position :=` answer (every cell of Cells.al:865-2300 asserts them). The mark is the stream's own
//! ([`View::replaced`]): a stream made after the replace never refuses.
//!
//! Entry points: [`follow`], [`follow_for_read`], [`follow_out`], [`refuse_read_past_end`], [`assigned_over`], [`detached`], [`load_bytes`],
//! [`View`], [`LiveView`].

use crate::assumptions::{Assumption, assume};
use crate::native::{Signal, unsupported};
use crate::stream::{BlobBuf, BlobCell, BlobRef, InState, Source, new_blob};
use crate::value::{RecordState, Value};
use std::cell::RefCell;
use std::rc::{Rc, Weak};
use std::sync::Arc;

/// What happened to a buffer under the streams that read or write it.
#[derive(Debug, Default)]
pub struct LiveView {
    /// The buffers an assignment put in the place of this one in a field (one per holder that assigned).
    successors: Vec<BlobRef>,
    /// The buffer a `Clear` of the Temp Blob put in the place of this one: the streams on it read and write nothing visible.
    detached: Option<BlobRef>,
    /// How often a `CalcFields` loaded other bytes into this buffer in place.
    reloads: u32,
    /// How often a whole copy cut this buffer.
    cuts: u32,
    /// The OutStreams opened on this buffer (`stream_copy_cut`).
    pub(crate) outs: crate::stream_copy_cut::Outs,
    /// Where the DotNet `GZipStream`s made on this Blob stand. No part of a stored form: they end with their session.
    pub(crate) dotnet: Option<crate::stream_borrowed::Stand>,
    /// The furthest byte written since the first DotNet `GZipStream.CopyTo` that left the position in front of its bytes
    /// (`stream_borrowed::write_in_place`), while `BlobBuf::dotnet_ahead` holds; 0 in a Blob
    /// loaded from its stored form.
    pub(crate) copied_end: usize,
    /// The buffer the record went on with when it left this one to the streams opened before (`blob_replaced`).
    left_for: Option<std::sync::Weak<BlobCell>>,
}

/// A copy of a buffer stands in no view: it replaced nothing and nothing replaced it.
impl Clone for LiveView {
    fn clone(&self) -> Self {
        LiveView::default()
    }
}

impl LiveView {
    /// The buffer lost its last bytes in place (`stream_copy_cut`): an InStream beyond the new end reads freed memory in BC.
    pub(crate) fn shortened(&mut self) {
        self.cuts = self.cuts.wrapping_add(1);
    }

    /// Whether another buffer took the place of this one for some stream.
    pub(crate) fn has_replacement(&self) -> bool {
        !self.successors.is_empty() || self.detached.is_some()
    }

    /// Whether `other` links to the same buffers and counts the same reloads (`BlobBuf::differing_fields`).
    pub(crate) fn same_as(&self, other: &LiveView) -> bool {
        (self.reloads, self.cuts) == (other.reloads, other.cuts)
            && self.successors.len() == other.successors.len()
            && self
                .successors
                .iter()
                .zip(&other.successors)
                .all(|(a, b)| Arc::ptr_eq(a, b))
            && match (&self.detached, &other.detached) {
                (None, None) => true,
                (Some(a), Some(b)) => Arc::ptr_eq(a, b),
                _ => false,
            }
            && match (&self.left_for, &other.left_for) {
                (None, None) => true,
                (Some(a), Some(b)) => a.ptr_eq(b),
                _ => false,
            }
    }
}

/// The record field a stream was made on, and what the stream did about replaced buffers.
#[derive(Debug, Clone, Default)]
pub struct View {
    /// The record and field `Blob.CreateInStream` or `Blob.CreateOutStream` ran on; `None` for a stream made otherwise.
    holder: Option<(Weak<RefCell<RecordState>>, usize)>,
    /// The stream moved to another buffer: every use of it runs through the assumption.
    moved: bool,
    /// The stream predates a replace of the content it reads (it moved, or a `CalcFields` loaded other bytes in place).
    pub replaced: bool,
    /// [`LiveView::reloads`] of the buffer the stream read when it last looked.
    seen_reloads: u32,
    /// [`LiveView::cuts`] of that buffer then, for an InStream.
    seen_cuts: u32,
    /// [`BlobBuf::saved_mark`](crate::stream::BlobBuf) of the buffer when the stream was made: the report save whose content
    /// the stream was made on.
    made_on: Option<Arc<str>>,
    /// A report event handed the stream to its subscriber ([`LibraryValue::report_event_stream`](crate::value::LibraryValue)).
    pub(crate) report_event: bool,
}

impl View {
    /// The view of a stream just made on `buf`.
    pub(crate) fn of(buf: &BlobRef) -> View {
        let buf = buf.borrow();
        View {
            seen_reloads: buf.live_view.reloads,
            seen_cuts: buf.live_view.cuts,
            made_on: buf.saved_mark().cloned(),
            ..View::default()
        }
    }

    /// The view of the stream a report event hands to its subscriber.
    pub(crate) fn of_report_event() -> View {
        View {
            report_event: true,
            ..View::default()
        }
    }

    /// Whether the stream moved to another buffer (assumption `instream-live-view`).
    pub fn moved(&self) -> bool {
        self.moved
    }

    /// Whether the stream was made on the content the save that left `mark` wrote. No for a stream made before that save,
    /// which BC may give nothing to read (corpus PR 2077, InStreamBeforeBlobWrite.al:812).
    pub(crate) fn made_on(&self, mark: &Arc<str>) -> bool {
        self.made_on.as_ref().is_some_and(|on| Arc::ptr_eq(on, mark))
    }

    /// Whether `buf`, which the stream reads, is still the content of what it was made on: it was made on no record field, or
    /// that field lives and holds `buf`. No for a field that another buffer took without the stream following (`follow`), and
    /// for a record that is gone.
    pub(crate) fn still_holds(&self, buf: &BlobRef) -> bool {
        self.holder.is_none() || self.held().is_some_and(|held| Arc::ptr_eq(&held, buf))
    }

    /// The stream was made on field `field` of `record`.
    pub fn set_holder(&mut self, record: &Rc<RefCell<RecordState>>, field: usize) {
        self.holder = Some((Rc::downgrade(record), field));
    }

    /// The buffer the holder's field holds now, when the holder lives and is not borrowed.
    fn held(&self) -> Option<BlobRef> {
        let (record, field) = self.holder.as_ref()?;
        let record = record.upgrade()?;
        let record = record.try_borrow().ok()?;
        match record.fields.get(*field) {
            Some(Value::Blob(b)) => Some(b.clone()),
            _ => None,
        }
    }

    /// The live record whose field the stream was made on, when that field holds `buf` now.
    pub(crate) fn holder_of(&self, buf: &BlobRef) -> Option<Rc<RefCell<RecordState>>> {
        let held = self.held()?;
        if !Arc::ptr_eq(&held, buf) {
            return None;
        }
        self.holder.as_ref()?.0.upgrade()
    }

    /// The buffer that replaced `buf` for this stream, if one did: the buffer its field holds now when `buf` leads there
    /// through assignments, else the buffer a `Clear` of the Temp Blob left.
    fn replacement(&self, buf: &BlobRef) -> Option<Replacement> {
        if !buf.borrow().live_view.has_replacement() {
            return None;
        }
        if let Some(held) = self.held()
            && !Arc::ptr_eq(&held, buf)
            && reaches(buf, &held)
        {
            return Some(Replacement::Assigned(held));
        }
        buf.borrow().live_view.detached.clone().map(Replacement::Detached)
    }

    /// Notes a cut of `buf` by a whole copy, for an InStream that reads it.
    fn note_cut(&mut self, buf: &BlobRef) {
        let cuts = buf.borrow().live_view.cuts;
        if cuts != self.seen_cuts {
            self.seen_cuts = cuts;
            self.replaced = true;
        }
    }

    /// Whether [`follow_out`] of an OutStream on `buf` changes nothing: no buffer took the place of this one, the stream
    /// never moved, it saw every reload, and no record left the buffer.
    pub(crate) fn rests_on(&self, buf: &BlobBuf) -> bool {
        let live = &buf.live_view;
        !self.moved && self.seen_reloads == live.reloads && !live.has_replacement() && live.left_for.is_none()
    }

    /// Moves the stream's view of `buf` to the buffer that replaced it; notes a reload of the content in place.
    fn settle(&mut self, buf: &BlobRef) -> Option<BlobRef> {
        let reloads = buf.borrow().live_view.reloads;
        if reloads != self.seen_reloads {
            self.seen_reloads = reloads;
            self.replaced = true;
        }
        let next = self.replacement(buf);
        // A stream the Temp Blob's `Clear` detached reads and writes an empty buffer at any position: every cell measures it
        // (Cells.al:1909-2235), so it never stands in freed memory.
        match &next {
            Some(Replacement::Assigned(_)) => {
                self.moved = true;
                self.replaced = true;
            }
            Some(Replacement::Detached(_)) => self.moved = true,
            None => {}
        }
        if self.moved {
            assume(Assumption::InstreamLiveView);
        }
        next.map(|r| match r {
            Replacement::Assigned(b) | Replacement::Detached(b) => b,
        })
    }
}

/// The buffer that took the place of one a stream was made on.
enum Replacement {
    /// The buffer the stream's own field holds after assignments.
    Assigned(BlobRef),
    /// The empty buffer of a `Clear` of the Temp Blob.
    Detached(BlobRef),
}

/// Whether the buffers `from` lists as successors lead to `to`.
fn reaches(from: &BlobRef, to: &BlobRef) -> bool {
    let mut open = vec![from.clone()];
    while let Some(b) = open.pop() {
        for next in b.borrow().live_view.successors.iter() {
            if Arc::ptr_eq(next, to) {
                return true;
            }
            open.push(next.clone());
        }
    }
    false
}

/// `Target.Field := Source` (al-vm `blob_transfer`) gave the field the buffer `new` in the place of `old`: the streams of that
/// field on `old` read `new` (corpus PR 2077, InStreamBeforeBlobWrite.al:511 Rec.Data := Other.Data, :154 FromFieldRef).
pub fn assigned_over(old: &BlobRef, new: &BlobRef) {
    if !Arc::ptr_eq(old, new) {
        let mut old = old.borrow_mut();
        old.live_view.successors.push(new.clone());
        if let Some(stand) = &old.live_view.dotnet {
            new.borrow_mut().live_view.dotnet.get_or_insert_with(|| stand.clone());
        }
    }
}

/// `Clear` of the Temp Blob that holds `old` (InStreamBeforeBlobWrite.al:330): the streams on it read nothing from now on.
pub fn detached(old: &BlobRef) {
    let empty = new_blob();
    let mut old = old.borrow_mut();
    empty.borrow_mut().live_view.dotnet = old.live_view.dotnet.clone();
    old.live_view.detached = Some(empty);
}

/// The record whose field held `old` goes on with `new`; the streams on `old` stay there (assumption
/// `blob-calcfields-by-stored-row`). Marked where that shows: [`look_at_left`] and [`write_to_left`].
pub fn left_for(old: &BlobRef, new: &BlobRef) {
    old.borrow_mut().live_view.left_for = Some(Arc::downgrade(new));
}

/// A look at `b` through something other than the record that left it: the answer differs from a shared buffer's when the content
/// of the buffer the record ended at does, when another buffer took the place of that one, or when it is gone and not known.
pub fn look_at_left(b: &BlobBuf) {
    if let Some(next) = &b.live_view.left_for
        && !ends_at_content(next, &b.bytes)
    {
        assume(Assumption::BlobCalcFieldsByStoredRow);
    }
}

/// Whether the record that went on with `next`, and maybe left that one too, has `bytes` now.
fn ends_at_content(next: &std::sync::Weak<BlobCell>, bytes: &[u8]) -> bool {
    let mut next = next.clone();
    while let Some(b) = next.upgrade() {
        let b = b.borrow();
        match &b.live_view.left_for {
            Some(further) => next = further.clone(),
            None => return !b.live_view.has_replacement() && b.bytes == bytes,
        }
    }
    false
}

/// A write to `b`: the record that left it does not see it.
pub fn write_to_left(b: &BlobRef) {
    if b.borrow().live_view.left_for.is_some() {
        assume(Assumption::BlobCalcFieldsByStoredRow);
    }
}

/// `CalcFields` loaded `bytes` into `buf` in place (InStreamBeforeBlobWrite.al:670): a stream past their end reads freed
/// memory in BC (`refuse_read_past_end`).
pub fn load_bytes(buf: &mut BlobBuf, bytes: Vec<u8>) {
    if buf.bytes != bytes {
        buf.live_view.reloads = buf.live_view.reloads.wrapping_add(1);
        buf.content_written();
    }
    buf.bytes = bytes;
}

/// Before a use of `s`: moves it to the buffer that replaced the one it reads, keeping its position (assumption
/// `instream-live-view`).
pub fn follow(s: &mut InState) {
    settle(s);
    crate::stream_borrowed::used_by_al(s);
}

/// [`follow`] without a use of the stream.
pub(crate) fn settle(s: &mut InState) {
    let Some(buf) = s.live_blob().cloned() else {
        return;
    };
    s.view.note_cut(&buf);
    if let Some(next) = s.view.settle(&buf) {
        look_at_left(&next.borrow());
        s.source = Source::Live(next);
        s.on_blob_field = false;
    } else {
        look_at_left(&buf.borrow());
    }
}

/// [`follow`] for a consumer that reads the rest of the stream (`XmlDocument.ReadFrom`, `Media.ImportStream`, an XMLport import,
/// `CopyStream` into a .NET stream): a read like `ReadText`, so it refuses where `ReadText` does ([`refuse_read_past_end`]).
pub fn follow_for_read(s: &mut InState) -> Result<(), Signal> {
    s.pos.note_use();
    follow(s);
    refuse_read_past_end(s, false)
}

/// All bytes of the stream, for a reader that looks at the content before it reads: no use of the stream.
pub fn look_at_whole(s: &mut InState) -> Vec<u8> {
    settle(s);
    s.with_data(<[u8]>::to_vec)
}

/// Before a write through an `OutStream` on `b`: moves it to the buffer that replaced `b`, at the position it stood at. The write
/// goes over the new content from there, and where the position lies beyond the new content the bytes between are those of
/// the old buffer (InStreamBeforeBlobWriteCells.al:495 `XYllo`, :534 `hellofXY`). A position beyond the old content is not
/// measured and refuses.
pub(crate) fn follow_out(b: &mut BlobRef, view: &mut View) -> Result<(), Signal> {
    let Some(next) = view.settle(b) else {
        write_to_left(b);
        return Ok(());
    };
    write_to_left(&next);
    {
        let old = b.borrow();
        let mut new = next.borrow_mut();
        let at = old.write_pos;
        if at > new.bytes.len() {
            let have = new.bytes.len();
            let Some(stale) = old.bytes.get(have..at) else {
                return unsupported(
                    "a write through an OutStream made before its Blob was replaced, from a position beyond the old content (not measured)",
                );
            };
            new.bytes.extend_from_slice(stale);
        }
        crate::stream_copy_cut::moved_in(&mut new, &old);
        new.write_pos = at;
        new.dotnet_ahead = old.dotnet_ahead;
        new.xml_position = old.xml_position;
        new.live_view.copied_end = old.live_view.copied_end;
    }
    *b = next;
    Ok(())
}

/// Whether a write through the OutStream on `b` with view `view` reaches no buffer a field holds: a `Clear` of the Temp Blob
/// detached it (InStreamBeforeBlobWriteCells.al:604: the write is accepted and the Blob stays as the new OutStream left it).
pub fn writes_nowhere(b: &BlobRef, view: &View) -> bool {
    (view.moved && !view.replaced) || matches!(view.replacement(b), Some(Replacement::Detached(_)))
}

/// A read through `s` (any use but the ones `served` marks: EOS, Length, Position, `ResetPosition` and `Position :=`)
/// refuses when `s` stands past the end of a Blob whose content was replaced under it: BC returns bytes of freed memory
/// there, no value is measured. The refusal sits at the read, where those bytes would enter an AL variable, a copy or an output.
pub(crate) fn refuse_read_past_end(s: &InState, served: bool) -> Result<(), Signal> {
    if s.view.replaced && !served && s.pos.get() > s.len() {
        return unsupported(
            "use of an InStream that stands past the end of a Blob whose content was replaced under it (BC returns bytes of freed memory; only EOS, Length, Position, ResetPosition and Position := are measured)",
        );
    }
    Ok(())
}

#[cfg(test)]
#[path = "stream_live_view_tests.rs"]
mod tests;

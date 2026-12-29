//! Whose position a buffer keeps. BC gives each `OutStream` its own position, the runner keeps one per buffer
//! ([`BlobBuf::write_pos`]). The position rules of assumption `xml-write-declared-encoding` hold only where corpus PR 2976 measured
//! the `OutStream`s of the Blob or the File; this module is the one place that says where that is. Every writer asks it, and in
//! [`StreamState::Unmeasured`] every writer gives main's bytes, main's position and main's refusal.
//!
//! Entry points: [`state`] (which streams), [`documents`] (an XML document into them), [`use_stream`] (before each write).

use crate::native::Signal;
use crate::stream::{BlobBuf, BlobRef};

/// The `OutStream`s of a buffer, as far as the position rules ask.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum StreamState {
    /// One `OutStream`, made on an empty File or a Blob. The writer matrix measured every writer behind every other here.
    #[default]
    Only,
    /// The newest of several `OutStream`s, on whatever content it finds, and no older one was used since (corpus PR 2976,
    /// codeunit 98606 `File_Old200_*`, the `Old200_*` cells of a Blob, and `ExportBehindUtf8Text_WritesNoByteOrderMark` with
    /// two streams made on the empty Blob).
    Newest,
    /// A document stands behind its declaration in a Blob: each `OutStream` writes at its own position (`TwoStreams_Before`,
    /// `TwoStreams_Late`, `SecondOutStreamOpenedBefore`, `SecondOutStreamOpenedAfter`).
    Own,
    /// No cell measures it: main's answer.
    Unmeasured,
}

/// The state of the `OutStream`s of `buf`. A File keeps its own ([`file_out_opened`], [`file_in_opened`], [`file_used`]). An
/// `InStream` of a Blob, opened only, read partly or to the end, does not change where or what the next write writes (corpus PR
/// 3058, codeunit 67438 "WBI Write Behind InStream"; read to the end also corpus:"LT P104 Element"/P104_WriteTo_AllOverloads).
pub fn state(buf: &BlobBuf) -> StreamState {
    if buf.file {
        buf.file_streams.state
    } else if buf.line_breaks.out_opens() <= 1 {
        StreamState::Only
    } else if crate::stream_copy_cut::has_own_positions(buf) {
        StreamState::Own
    } else if !crate::stream_copy_cut::older_used(buf) {
        StreamState::Newest
    } else {
        StreamState::Unmeasured
    }
}

/// Whether the position rules serve the streams of `buf`.
pub(crate) fn measured(buf: &BlobBuf) -> bool {
    state(buf) != StreamState::Unmeasured
}

/// Whether an XML document is written by the position rules: in a [`measured`] state, and as the first write into an empty Blob
/// whatever `OutStream`s are open on it (`SecondOutStreamOpenedBefore`). Behind other content, with several streams made on the
/// empty Blob, only the exports of `ExportBehindUtf8Text_WritesNoByteOrderMark` are measured, no document.
pub(crate) fn documents(buf: &BlobBuf) -> bool {
    if !buf.file && buf.bytes.is_empty() {
        return true;
    }
    match state(buf) {
        StreamState::Only | StreamState::Own => true,
        StreamState::Newest => buf.file || buf.line_breaks.empty_opens <= 1,
        StreamState::Unmeasured => false,
    }
}

/// Whether the stream stands where main does not leave it, in a state that has main's answer: [`use_stream`] moves it.
pub(crate) fn left_the_rules(buf: &BlobBuf) -> bool {
    buf.xml_position && !measured(buf) && !documents(buf)
}

/// Before a write through the `OutStream` stamped `stamp` on `b` ([`crate::stream_copy_cut::used`]). A stream that left the
/// measured states goes where main's write left it; refused where main's bytes are not there.
pub fn use_stream(b: &BlobRef, stamp: Option<u32>) -> Result<(), Signal> {
    crate::stream_copy_cut::used(b, stamp);
    let left = left_the_rules(&b.borrow());
    if left {
        crate::stream_borrowed::to_mains_place(b)?;
    }
    Ok(())
}

/// `File.CreateOutStream` on `buf`; `second`: the File has an `OutStream`, `seeked`: behind `File.Seek(0)`. Without a Seek a second
/// stream has its own position in BC (`File_SecondStream_*`), which the runner does not keep.
pub(crate) fn file_out_opened(buf: &mut BlobBuf, second: bool, seeked: bool) {
    let empty = buf.bytes.is_empty();
    let old = &mut buf.file_streams;
    let saved = !matches!(old.underlying, crate::file_streams::Underlying::Open);
    old.state = if old.state == StreamState::Unmeasured || saved || (second && !seeked) || (seeked && empty) {
        StreamState::Unmeasured
    } else if empty {
        StreamState::Only
    } else {
        StreamState::Newest
    };
}

/// `File.CreateInStream` on `buf`: writing into a File that has an `InStream` is not served, main's answer stays.
pub(crate) fn file_in_opened(buf: &mut BlobBuf) {
    buf.file_streams.state = StreamState::Unmeasured;
}

/// A use of the `OutStream` stamped `stamp` on the File `buf`: only the stream made last is measured, not an older one, an
/// assigned one or a by-value parameter (stamp `None`).
pub(crate) fn file_used(buf: &mut BlobBuf, stamp: Option<u32>) {
    if stamp != Some(buf.file_streams.stream_gen) {
        buf.file_streams.state = StreamState::Unmeasured;
    }
}

#[cfg(test)]
#[path = "stream_state_tests.rs"]
mod tests;

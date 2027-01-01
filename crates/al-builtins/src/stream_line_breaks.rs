//! `Base64Convert.ToBase64(InStream, true[, OutStream])` on BC 28 and 29 (BC 27 has no such native: its System Application
//! converts in .NET): the streams and targets corpus:"B64 LineBreaks InStream", corpus:"STR B64 Blob Holders" and
//! corpus:"STR B64 Blob Stream History" measured, what is measured on a stream after the call, and the refusal of the rest.
//!
//! The rule those cells separate (each cell has a control with the other fact): a stream at its end gives an empty text, which
//! "Base64 Convert Impl." answers itself from `Length` and `EOS`; any other stream gives every byte of the Blob, whatever
//! its position. Neither the record that holds the Blob nor how its bytes were written changes the result.

use crate::native::unsupported;
use crate::native::{Ctx, Signal};
use crate::stream::{BlobBuf, BlobRef, Encoding, InState, out_buf, with_in_unknown_ok};
use crate::value::{LibraryValue, Value};

/// The bytes `ToBase64(InStream, true[, OutStream])` converts: every byte of the Blob buffer the stream reads, whatever its
/// read position (corpus:"STR B64 Blob Stream History"/ToBase64_ReadTextBeforeCall_LineBreaks,
/// corpus:"STR B64 Blob Stream History"/ToBase64_ReadLengthOneLeftBeforeCall_LineBreaks). `out_form`: the OutStream form. The
/// stream is then marked: only what [`refuse_look_after_call`] names and a second call of the InStream form are measured on it.
/// `Ok(None)` when the stream does not read a Blob buffer, or reads a file's; `Err` for a stream no cell measured
/// ([`measured_source`]).
pub fn line_break_source(v: &mut Value, out_form: bool) -> Result<Option<Vec<u8>>, Signal> {
    with_in_unknown_ok(Some(v), |s| {
        let reads_blob = s
            .live_blob()
            .is_some_and(|b| matches!(&*b.borrow(), BlobBuf { file: false, .. }));
        if !reads_blob {
            return Ok(None);
        }
        if out_form && (s.pos.get(), s.after_line_break_call) != (0, false) {
            return unsupported(
                "Base64Convert.ToBase64(InStream, true, OutStream) on a stream not at position 0 or converted before (not measured)",
            );
        }
        if !measured_source(s, out_form) {
            return unsupported(
                "Base64Convert.ToBase64(InStream, true ...) of a stream other than one Blob.CreateInStream made on a record's Blob field that still holds the same content, moved only by ReadText or Read into a Text with a length (not measured)",
            );
        }
        s.after_line_break_call = true;
        if out_form {
            // No cell uses the source of the OutStream form again: its position is no longer the one the reads gave.
            s.text_len_pos = usize::MAX;
        }
        Ok(Some(s.with_data(<[u8]>::to_vec)))
    })
}

/// Whether the corpus measured the conversion of this stream. Each fact with its cells:
/// - `Blob.CreateInStream` made it on the Blob field of a record that lives and holds that buffer now: a Temp Blob
///   (corpus:"B64 LineBreaks InStream"/ToBase64_InStream100Bytes_TwoLines, filled by FromRecord
///   corpus:"STR B64 Blob Holders"/ToBase64_TempBlobFromRecord_LineBreaks), a record of a `TableType = Temporary` table
///   (corpus:"STR B64 Blob Holders"/ToBase64_TempTableLocalNotInserted_LineBreaks and its global, inserted and `var` parameter
///   cells), a temporary variable (corpus:"STR B64 Blob Holders"/ToBase64_TemporaryVariableNotInserted_LineBreaks,
///   corpus:"STR B64 Blob Holders"/ToBase64_TemporaryVariableInserted_LineBreaks) and a database record, not inserted, read back
///   and modified (corpus:"STR B64 Blob Holders"/ToBase64_NormalRecordNotInserted_LineBreaks,
///   corpus:"STR B64 Blob Holders"/ToBase64_NormalRecordInsertedGetCalcFields_LineBreaks,
///   corpus:"STR B64 Blob Holders"/ToBase64_NormalRecordModified_LineBreaks). The row read back holds bytes alone, so how they were
///   written is no fact here; the cells of six writers agree (corpus:"STR B64 Blob Stream History"/ToBase64_TwoWriteTexts_LineBreaks,
///   corpus:"STR B64 Blob Stream History"/ToBase64_CopyStreamFromTempBlob_LineBreaks and those between them).
/// - Nothing wrote the buffer or opened it for writing since the stream was made.
/// - The stream stands where `ReadText(Text, Length)` and `Read(Text, Length)` alone left it
///   (corpus:"STR B64 Blob Stream History"/ToBase64_ReadTextBeforeCall_LineBreaks,
///   corpus:"STR B64 Blob Stream History"/ToBase64_ReadWithLengthBeforeCall_LineBreaks), before its end. A read without a length that
///   stops at a line feed, a read of another type and `ResetPosition` are not measured.
/// - Its encoding is the default one, or UTF-8 on an unread stream in the InStream form
///   (corpus:"STR B64 Blob Stream History"/ToBase64_Utf8InStream_LineBreaks), for its first call alone: the cells of the state
///   after a call read a stream of the default encoding.
///
/// `EOS`, another InStream on the Blob and `InS2 := InS` change nothing
/// (corpus:"STR B64 Blob Stream History"/ToBase64_EosBeforeCall_LineBreaks,
/// corpus:"STR B64 Blob Stream History"/ToBase64_SecondCreateInStream_LineBreaks,
/// corpus:"STR B64 Blob Stream History"/ToBase64_AssignedInStream_LineBreaks).
fn measured_source(s: &InState, out_form: bool) -> bool {
    let Some(b) = s.live_blob() else {
        return false;
    };
    let buf = b.borrow();
    let pos = s.pos.get();
    let made = (s.on_blob_field, s.view.holder_of(b).is_some(), s.created_edits);
    let content = (buf.loaded, buf.file, buf.dotnet_view, buf.dotnet_rewritten);
    let encoding = match s.enc {
        Encoding::MsDos => true,
        Encoding::Utf8 => (pos, out_form, s.after_line_break_call) == (0, false, false),
        Encoding::Windows | Encoding::Utf16 => false,
    };
    made == (true, true, buf.content_edits)
        && content == (true, false, 0, false)
        && (s.text_len_pos, s.moved_by_call) == (pos, false)
        && pos < buf.bytes.len()
        && encoding
}

/// `Read(Text, Length)` moved the stream from `from` (`stream_read_len::single_byte`): [`InState::text_len_pos`] follows it
/// as it follows `ReadText(Text, Length)` (corpus:"STR B64 Blob Stream History"/ToBase64_ReadWithLengthBeforeCall_LineBreaks).
pub(crate) fn note_read_len(s: &mut InState, from: usize) {
    if s.text_len_pos == from {
        s.text_len_pos = s.pos.get();
    }
}

/// `EOS` and `Length` of a stream after `ToBase64(InStream, true)`: the stream is not at its end, and a second call, which asks
/// both first, gives the same text (corpus:"STR B64 Blob Stream History"/ToBase64_SecondCallSameStream_LineBreaks,
/// corpus:"STR B64 Blob Stream History"/ToBase64_SecondCallAfterPartialRead_LineBreaks). Refused after the OutStream form and when
/// the Blob was written since, which no cell measured.
pub(crate) fn refuse_look_after_call(s: &InState) -> Result<(), Signal> {
    if !s.after_line_break_call || measured_source(s, false) {
        return Ok(());
    }
    unsupported(
        "EOS or Length of an InStream after Base64Convert.ToBase64(InStream, true ...) other than the InStream form on a stream of the default encoding and a Blob not written since (not measured)",
    )
}

/// What happened to a Blob buffer since it was made or cleared, as far as `ToBase64(InStream, true[, OutStream])` asks
/// (corpus:"B64 LineBreaks InStream"/FillStream, corpus:"B64 LineBreaks InStream"/ObserveOutStream, corpus:"B64 LineBreaks InStream"/ToBase64_OutStream_ReadBackEmptyAndAppend) and the mark of an assigned copy asks
/// ([`LineBreakHistory::one_text_write`]), and as far as XML `WriteTo(OutStream)` asks (al-builtins
/// `xml/write_to_position.rs` `measured_history`). A copy of the buffer starts again ([`LineBreakHistory::cleared`]),
/// so it is not the measured buffer.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct LineBreakHistory {
    /// [`BlobBuf::content_edits`] when the buffer was made or cleared.
    base_edits: u32,
    /// `CreateOutStream` calls on the buffer.
    out_opens: u32,
    /// Those of them without an encoding (or `TextEncoding::MSDos`) on an empty buffer.
    empty_default_opens: u32,
    /// `WriteText(Text)` calls through an OutStream of the default encoding on the buffer.
    default_text_writes: u32,
    /// `Blob.CreateInStream` calls on the buffer.
    pub in_creates: u32,
    /// Uses of an InStream that reads the buffer (`stream::with_in_core`).
    pub in_uses: u32,
    /// `CreateOutStream` calls on the buffer when it was empty, whatever the encoding.
    pub empty_opens: u32,
    /// `WriteTo(OutStream)` calls of an XML node into the buffer ([`LineBreakHistory::note_xml_write_to`]).
    pub xml_write_tos: u32,
    /// One of them left bytes or a position other than main's write would have left, and no later one put main's position
    /// back (al-builtins `xml/write_to_position.rs` `before_main_write`).
    pub xml_differs_from_main: bool,
    /// The last of them, when it wrote at the stream's position or stopped at a character and kept the bytes up to the value.
    pub xml_last: Option<XmlLastWrite>,
    /// The bytes main's write would have left after the last of them, when it stopped and main's write gives other bytes
    /// (al-builtins `xml/write_to_position.rs` `main_after_stop`).
    pub xml_main_after_stop: Option<Vec<u8>>,
    /// A `WriteTo` stopped where the next write is main's or measured on its own (`stream_after_stop`).
    pub after_stop: Option<Box<crate::stream_after_stop::AfterStop>>,
    /// Where main's write would have left the position while it stands at [`BlobBuf::xml_position`] and the bytes are the ones main
    /// writes, with the [`BlobBuf::content_edits`] right after that write (al-builtins `stream_borrowed::to_mains_place`).
    pub main_end: Option<(u32, u32)>,
    /// The [`BlobBuf::content_edits`] right after the last XML export, while exports alone wrote the content
    /// (al-builtins `stream_borrowed::write_export`).
    pub exports_only: Option<u32>,
    /// The [`BlobBuf::content_edits`] right after the last write, while only writers the writer matrix measured set the stream's
    /// position, from an empty buffer on with one OutStream (al-builtins `stream_borrowed::position_measured`).
    pub measured_place: Option<u32>,
}

/// Replaces the buffer's bytes with `bytes`, the position at their end: a .NET writer rewrote the whole content of the stream
/// it was handed (al-runner issue 8360). It counts as a write from position 0, then the buffer is cut to the new length.
pub fn replace_bytes(b: &BlobRef, bytes: &[u8]) {
    b.borrow_mut().line_breaks.after_stop = None;
    b.borrow_mut().write_pos = 0;
    crate::stream::write_bytes(b, bytes);
    b.borrow_mut().bytes.truncate(bytes.len());
}

/// One XML `WriteTo(OutStream)` that wrote at the stream's position or stopped (al-builtins `xml/write_to_position.rs`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct XmlLastWrite {
    /// What it wrote, as `write_to_position::Written` numbers it.
    pub kind: u8,
    /// It was called on an XmlNode.
    pub node: bool,
    /// It stopped at a character.
    pub stopped: bool,
    /// The buffer was empty and the position 0 before it.
    pub fresh: bool,
    /// Where main's write would have left the position, when main's write gives the same bytes from the same state.
    pub main_pos: Option<u32>,
    /// [`BlobBuf::content_edits`] right after it.
    pub edits: u32,
    /// `default_text_writes` right after it.
    pub texts: u32,
}

impl LineBreakHistory {
    /// The history of a buffer cleared, or copied, when its edit count is `edits`.
    pub fn cleared(edits: u32) -> LineBreakHistory {
        LineBreakHistory {
            base_edits: edits,
            ..LineBreakHistory::default()
        }
    }

    pub(crate) fn note_out_open(&mut self, enc: Encoding, empty: bool) {
        self.out_opens += 1;
        if (enc, empty) == (Encoding::MsDos, true) {
            self.empty_default_opens += 1;
        }
        if empty {
            self.empty_opens += 1;
        }
    }

    /// One XML `WriteTo(OutStream)` into the buffer; `last`: what it wrote at the stream's position, `None` for main's write;
    /// `differs`: it left bytes or a position other than main's write would have left; `main_after_stop`: the bytes main's
    /// write would have left, when it stopped.
    pub(crate) fn note_xml_write_to(
        &mut self,
        last: Option<XmlLastWrite>,
        differs: bool,
        main_after_stop: Option<Vec<u8>>,
    ) {
        self.xml_write_tos += 1;
        self.xml_differs_from_main |= differs;
        self.xml_last = last;
        self.xml_main_after_stop = main_after_stop;
    }

    /// Whether a stream was opened on the buffer.
    pub fn stream_opened(&self) -> bool {
        self.out_opens + self.in_creates > 0
    }

    /// `CreateOutStream` calls on the buffer.
    pub fn out_opens(&self) -> u32 {
        self.out_opens
    }

    /// `WriteText(Text)` calls through an OutStream of the default encoding on the buffer.
    pub fn default_text_writes(&self) -> u32 {
        self.default_text_writes
    }

    pub(crate) fn note_text_write(&mut self, enc: Encoding) {
        if enc == Encoding::MsDos {
            self.default_text_writes += 1;
        }
    }

    /// Appends every field (al-builtins `blob_form`, the bytes form of a Blob buffer); exhaustive, so a new field does not
    /// compile until it is written.
    pub(crate) fn put(&self, out: &mut Vec<u8>) {
        let LineBreakHistory {
            base_edits,
            out_opens,
            empty_default_opens,
            default_text_writes,
            in_creates,
            in_uses,
            empty_opens,
            xml_write_tos,
            xml_differs_from_main,
            xml_last,
            xml_main_after_stop,
            after_stop,
            main_end,
            exports_only,
            measured_place,
        } = self;
        for n in [
            base_edits,
            out_opens,
            empty_default_opens,
            default_text_writes,
            in_creates,
            in_uses,
            empty_opens,
            xml_write_tos,
        ] {
            crate::value_codec::put_u32(out, *n);
        }
        crate::value_codec::put_u8(out, u8::from(*xml_differs_from_main));
        let XmlLastWrite {
            kind,
            node,
            stopped,
            fresh,
            main_pos,
            edits,
            texts,
        } = xml_last.unwrap_or_default();
        let flags = [xml_last.is_some(), node, stopped, fresh, main_pos.is_some()]
            .iter()
            .enumerate()
            .fold(0u8, |f, (i, on)| f | (u8::from(*on) << i));
        crate::value_codec::put_u8(out, flags);
        crate::value_codec::put_u8(out, kind);
        for n in [main_pos.unwrap_or(0), edits, texts] {
            crate::value_codec::put_u32(out, n);
        }
        crate::value_codec::put_u8(out, u8::from(xml_main_after_stop.is_some()));
        crate::value_codec::put_bytes(out, xml_main_after_stop.as_deref().unwrap_or_default());
        crate::stream_after_stop::put(after_stop.as_deref(), out);
        crate::value_codec::put_u8(out, u8::from(main_end.is_some()));
        let (edits, end) = main_end.unwrap_or_default();
        crate::value_codec::put_u32(out, edits);
        crate::value_codec::put_u32(out, end);
        crate::value_codec::put_u8(out, u8::from(exports_only.is_some()));
        crate::value_codec::put_u32(out, exports_only.unwrap_or_default());
        crate::value_codec::put_u8(out, u8::from(measured_place.is_some()));
        crate::value_codec::put_u32(out, measured_place.unwrap_or_default());
    }

    /// The history [`LineBreakHistory::put`] wrote; `None` for bytes it did not write.
    pub(crate) fn read(r: &mut crate::value_codec::Reader) -> Option<LineBreakHistory> {
        Some(LineBreakHistory {
            base_edits: r.u32()?,
            out_opens: r.u32()?,
            empty_default_opens: r.u32()?,
            default_text_writes: r.u32()?,
            in_creates: r.u32()?,
            in_uses: r.u32()?,
            empty_opens: r.u32()?,
            xml_write_tos: r.u32()?,
            xml_differs_from_main: r.u8()? == 1,
            xml_last: {
                let (flags, kind, main_pos, edits, texts) = (r.u8()?, r.u8()?, r.u32()?, r.u32()?, r.u32()?);
                let on = |i: u8| flags & (1 << i) != 0;
                on(0).then_some(XmlLastWrite {
                    kind,
                    node: on(1),
                    stopped: on(2),
                    fresh: on(3),
                    main_pos: on(4).then_some(main_pos),
                    edits,
                    texts,
                })
            },
            xml_main_after_stop: {
                let on = r.u8()? == 1;
                let bytes = r.bytes()?.to_vec();
                on.then_some(bytes)
            },
            after_stop: crate::stream_after_stop::read(r)?,
            main_end: {
                let (on, edits, end) = (r.u8()? == 1, r.u32()?, r.u32()?);
                on.then_some((edits, end))
            },
            exports_only: {
                let (on, edits) = (r.u8()? == 1, r.u32()?);
                on.then_some(edits)
            },
            measured_place: {
                let (on, edits) = (r.u8()? == 1, r.u32()?);
                on.then_some(edits)
            },
        })
    }

    /// [`BlobBuf::content_edits`] when the buffer was made or cleared.
    pub fn cleared_at(&self) -> u32 {
        self.base_edits
    }

    /// The edits of the buffer that are no `CreateOutStream`.
    pub fn edits_but_opens(&self, content_edits: u32) -> u32 {
        content_edits.wrapping_sub(self.out_opens)
    }

    /// Whether the buffer holds what one `WriteText(Text)` through the one `CreateOutStream` of the default encoding on it empty
    /// wrote, and nothing else edited it since it was made or cleared (al-vm `blob_transfer::assigned_write`).
    pub fn one_text_write(&self, content_edits: u32) -> bool {
        self.text_writes(content_edits) == Some(1)
    }

    /// How many `WriteText(Text)` calls (0 or 1) wrote the buffer when every edit of it since it was made or cleared is the one
    /// `CreateOutStream` of the default encoding on it empty and those writes; `None` otherwise.
    fn text_writes(&self, content_edits: u32) -> Option<u32> {
        let edits = content_edits.wrapping_sub(self.base_edits);
        let w = self.default_text_writes;
        ((edits, self.out_opens, self.empty_default_opens) == (1 + w, 1, 1) && w <= 1).then_some(w)
    }
}

/// The state of the Blob field of a temporary record that was never inserted, read or assigned, holding what streams wrote
/// to it: the targets [`refuse_unmeasured_line_break_target`] serves.
fn never_stored_buffer(b: &BlobBuf) -> bool {
    let row = (
        b.db_row,
        b.temp_row,
        b.refetch,
        b.persisted,
        b.inserted,
        b.temp_inserted,
    );
    let copy = (
        b.assigned_unsaved,
        b.unread_content,
        b.utf16_binary,
        b.file,
        b.dotnet_view,
    );
    (b.loaded, row, copy)
        == (
            true,
            (false, false, false, false, false, false),
            (false, false, false, false, 0),
        )
}

/// The target of `ToBase64(InStream, true, OutStream)` as the corpus measured it: the one OutStream of the default encoding on
/// a Blob field other than the source's, of a live record of a `TableType = Temporary` table, a Temp Blob's own
/// (corpus:"B64 LineBreaks InStream"/ToBase64_OutStream57Bytes_OneFullLine,
/// corpus:"STR B64 Blob Stream History"/ToBase64_OutStreamFormToTempBlob_LineBreaks) or the test's
/// (corpus:"STR B64 Blob Stream History"/ToBase64_OutStreamFormToTempTableBlob_LineBreaks), empty or after one `WriteText` of it
/// (`AB`), so it writes at the end; an InStream created on it before is measured only on the empty Blob and unused
/// (corpus:"B64 LineBreaks InStream"/ToBase64_OutStream_ReadBackEmptyAndAppend).
pub fn refuse_unmeasured_line_break_target(ctx: &dyn Ctx, target: &mut Value, source: &Value) -> Result<(), Signal> {
    let (b, enc) = out_buf(Some(target))?;
    let source_blob = match source {
        Value::Library(_, h) => match &*h.borrow() {
            LibraryValue::InStream(s) => s.live_blob().cloned(),
            _ => None,
        },
        _ => None,
    };
    let other_blob = source_blob.is_some_and(|s| !std::sync::Arc::ptr_eq(&s, &b));
    let buf = b.borrow();
    let h = &buf.line_breaks;
    // Empty (:284-286, :380-382), holding `AB` (:385-389), or empty with an InStream created and not used (:364-367).
    let measured_history = matches!(
        (h.text_writes(buf.content_edits), h.in_creates, h.in_uses),
        (Some(0 | 1), 0, 0) | (Some(0), 1, 0)
    );
    if (enc, other_blob, buf.write_pos) == (Encoding::MsDos, true, buf.bytes.len())
        && measured_history
        && never_stored_buffer(&buf)
        && (ctx.held_by_temp_blob_impl(&b) || held_by_temporary_table(ctx, target, &b))
    {
        return Ok(());
    }
    unsupported(
        "Base64Convert.ToBase64(InStream, true, OutStream) into an OutStream other than the one OutStream of the default encoding at the end of a Blob other than the source's, a Temp Blob's or a temporary table record's, empty or after one WriteText, no InStream on it used (not measured)",
    )
}

/// Whether the record field the OutStream `target` was made on is `b` now, in a record of a `TableType = Temporary` table.
fn held_by_temporary_table(ctx: &dyn Ctx, target: &Value, b: &BlobRef) -> bool {
    let Value::Library(_, h) = target else {
        return false;
    };
    match &*h.borrow() {
        LibraryValue::OutStream(.., view) => view
            .holder_of(b)
            .is_some_and(|record| ctx.is_temporary_table(record.borrow().table)),
        _ => false,
    }
}

/// Where a `ToBase64(InStream, true ...)` call leaves the stream is not measured (no cell moves a stream after it).
pub(crate) fn refuse_move_after_call(s: &InState, what: &str) -> Result<(), Signal> {
    if !s.after_line_break_call {
        return Ok(());
    }
    unsupported(format!(
        "InStream.{what} after Base64Convert.ToBase64(InStream, true ...) (where it stands is not measured)"
    ))
}

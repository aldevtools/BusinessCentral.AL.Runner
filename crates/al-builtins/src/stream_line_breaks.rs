//! `Base64Convert.ToBase64(InStream, true[, OutStream])` on BC 28 and 29: the streams and targets
//! corpus:"B64 LineBreaks InStream" measured, and the refusal of every other one.

use crate::native::unsupported;
use crate::native::{Ctx, Signal};
use crate::stream::{BlobBuf, Encoding, InState, out_buf, with_in_unknown_ok};
use crate::value::{LibraryValue, Value};

/// The bytes `ToBase64(InStream, true[, OutStream])` converts: every byte of the Blob buffer the stream reads, whatever its
/// read position (`out_form` false: the InStream form, true: the OutStream form, which is measured only at position 0). The
/// stream is then marked: where it stands is not measured, so every later use of it refuses (a second call too: the stream
/// was used since, :195-198 is not reached). `Ok(None)`
/// when the stream does not read a Blob buffer, or reads a file's; `Err` for a stream or a use of it the pin does not cover
/// (see [`measured_line_break_stream`]). Its one caller cites what it pins.
pub fn line_break_source(ctx: &dyn Ctx, v: &mut Value, out_form: bool) -> Result<Option<Vec<u8>>, Signal> {
    with_in_unknown_ok(Some(v), |s| {
        let reads_blob = s
            .live_blob()
            .is_some_and(|b| matches!(&*b.borrow(), BlobBuf { file: false, .. }));
        if !reads_blob {
            return Ok(None);
        }
        let Some(holder) = measured_line_break_stream(ctx, s, out_form) else {
            return unsupported(
                "Base64Convert.ToBase64(InStream, true ...) of a stream other than the one Blob.CreateInStream made with the default encoding on the Blob a Temp Blob holds, after one WriteText of the default encoding, used only by ReadText with a length, never assigned (not measured)",
            );
        };
        if out_form && s.pos != 0 {
            return unsupported(
                "Base64Convert.ToBase64(InStream, true, OutStream) on a stream not at position 0 (not measured)",
            );
        }
        if holder == MeasuredHolder::TemporaryTableTestLocal {
            crate::assumptions::assume(crate::assumptions::Assumption::BaseConvertLineBreaksTemporaryTableBlob);
        }
        s.after_line_break_call = true;
        Ok(Some(s.with_data(<[u8]>::to_vec)))
    })
}

/// The uses of the stream "Base64 Convert Impl." makes before it calls the native converter: `Length`, `EOS` and `Length`
/// (System Application 28 and 29, Base64ConvertImpl.Codeunit.al:75-78 for the Text form, :84-87 for the OutStream form),
/// and the converter's own.
const IMPL_USES: u32 = 4;

/// Who holds the Blob a measured stream reads ([`measured_line_break_stream`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum MeasuredHolder {
    /// A live "Temp Blob Impl." (corpus:"B64 LineBreaks InStream"/FillStream): pinned.
    TempBlob,
    /// A record of a `TableType = Temporary` table in a local variable of a `[Test]` method, never inserted: the repro of
    /// al-runner issue 9322 (BC 28.4), assumption `base-convert-line-breaks-temporary-table-blob`.
    TemporaryTableTestLocal,
}

/// The stream corpus:"B64 LineBreaks InStream" measured (`FillStream`, corpus:"B64 LineBreaks InStream"/FillStream): `Blob.CreateInStream` without an encoding, the one InStream
/// created on the Blob the temporary record of a live "Temp Blob Impl." holds now, after one `WriteText(Text)` through the one
/// OutStream of the default encoding opened on that Blob since it was made or cleared, and not opened for writing since; used
/// by nothing but `ReadText(Text, Length)` calls (corpus:"B64 LineBreaks InStream"/ToBase64_InStream_EmptyPartReadAndSecondCall reads 10 bytes; the file states that BC 28 and 29 convert the whole
/// stream whatever was read before, the file header of corpus:"B64 LineBreaks InStream") before "Base64 Convert Impl." takes it ([`IMPL_USES`]), never given to another
/// variable by `:=`.
///
/// The same history on the Blob field of a never inserted record of a `TableType = Temporary` table in a local variable of a
/// `[Test]` method, the stream unread (position 0, no `ReadText`), in the InStream form, on BC 28, holding 100 ASCII bytes: the
/// repro of al-runner issue 9322, measured on BC 28.4 with 100 'A' (a CR LF at position 77, 138 characters).
fn measured_line_break_stream(ctx: &dyn Ctx, s: &InState, out_form: bool) -> Option<MeasuredHolder> {
    let b = s.live_blob()?;
    let buf = b.borrow();
    let stream = (
        s.on_blob_field,
        s.enc,
        s.created_edits,
        s.pos,
        s.uses,
        s.shared_by_assign,
    );
    let measured = (
        true,
        Encoding::MsDos,
        buf.content_edits,
        s.text_len_pos,
        s.text_len_reads + IMPL_USES,
        false,
    );
    let history = (
        buf.line_breaks.text_writes(buf.content_edits),
        buf.line_breaks.in_creates,
    );
    if (stream, history) != (measured, (Some(1), 1)) || !never_stored_buffer(&buf) {
        return None;
    }
    if ctx.held_by_temp_blob_impl(b) {
        return Some(MeasuredHolder::TempBlob);
    }
    let issue_9322 = (
        out_form,
        s.pos,
        s.text_len_reads,
        buf.bytes.len(),
        buf.bytes.is_ascii(),
        ctx.held_by_temporary_table_test_local(b),
    );
    // The version last: a version that inherits the answer marks the read only for the measured shape.
    (issue_9322 == (false, 0, 0, 100, true, true) && ctx.temporary_table_blob_line_breaks_measured())
        .then_some(MeasuredHolder::TemporaryTableTestLocal)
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
    /// What main's write would have left after a `WriteTo` that stopped where nothing is measured on the stream after it: every byte, the
    /// position at their end, and [`BlobBuf::content_edits`] right after the stop ([`put_main_back`]).
    pub xml_main_whole: Option<(Vec<u8>, u32)>,
}

/// Before the next use of an OutStream on `buf` after a `WriteTo` that stopped at a character, with
/// XmlWriteOptions or at the namespace of the element written: the buffer
/// holds what main's write left, so whatever is written next keeps main's answer. The corpus reads the stream after such a
/// stop (corpus:"Xml Invalid Chars Paths"/ElemText_u0001_AllPaths, observation `DocOptStream`) and writes nothing more into it.
pub(crate) fn put_main_back(buf: &mut BlobBuf) {
    if let Some((bytes, edits)) = buf.line_breaks.xml_main_whole.take()
        && edits == buf.content_edits
    {
        buf.write_pos = bytes.len();
        crate::stream_self_copy::put_bytes(buf, bytes);
    }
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
            xml_main_whole,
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
        let (bytes, edits) = xml_main_whole.clone().unwrap_or_default();
        crate::value_codec::put_u8(out, u8::from(xml_main_whole.is_some()));
        crate::value_codec::put_bytes(out, &bytes);
        crate::value_codec::put_u32(out, edits);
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
            xml_main_whole: {
                let on = r.u8()? == 1;
                let bytes = r.bytes()?.to_vec();
                let edits = r.u32()?;
                on.then_some((bytes, edits))
            },
        })
    }

    /// [`BlobBuf::content_edits`] when the buffer was made or cleared.
    pub fn cleared_at(&self) -> u32 {
        self.base_edits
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
/// to it: the record inside "Temp Blob Impl." (corpus:"B64 LineBreaks InStream"/FillStream, corpus:"B64 LineBreaks InStream"/ToBase64_OutStream_ReadBackEmptyAndAppend), and the record of the repro of al-runner
/// issue 9322. Who holds the buffer is [`Ctx::held_by_temp_blob_impl`] and [`Ctx::held_by_temporary_table_test_local`].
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

/// The target of `ToBase64(InStream, true, OutStream)` as corpus:"B64 LineBreaks InStream"/ObserveOutStream, corpus:"B64 LineBreaks InStream"/ToBase64_OutStream57Bytes_OneFullLine, corpus:"B64 LineBreaks InStream"/ToBase64_OutStream100Bytes_TwoLines, corpus:"B64 LineBreaks InStream"/ToBase64_OutStream120Bytes_ThreeLines, corpus:"B64 LineBreaks InStream"/ToBase64_OutStream_ReadBackEmptyAndAppend measured it: the one OutStream of the
/// default encoding on the Blob another live Temp Blob holds, empty or after one `WriteText` of it (`AB`), so it writes at the
/// end; an InStream created on it before is measured only on the empty Blob and unused (corpus:"B64 LineBreaks InStream"/ToBase64_OutStream_ReadBackEmptyAndAppend).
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
        && ctx.held_by_temp_blob_impl(&b)
    {
        return Ok(());
    }
    unsupported(
        "Base64Convert.ToBase64(InStream, true, OutStream) into an OutStream other than the one OutStream of the default encoding at the end of another Temp Blob, empty or after one WriteText, no InStream on it used (not measured)",
    )
}

/// Where a `ToBase64(InStream, true ...)` call leaves the stream is not measured (corpus:"B64 LineBreaks InStream" moves no stream after it).
pub(crate) fn refuse_move_after_call(s: &InState, what: &str) -> Result<(), Signal> {
    if !s.after_line_break_call {
        return Ok(());
    }
    unsupported(format!(
        "InStream.{what} after Base64Convert.ToBase64(InStream, true ...) (where it stands is not measured)"
    ))
}

//! `WriteTo` natives.

use super::declared_encoding::{Declared, DeclaredEncoding, measured_declaration, refuse_document, with_references};
use super::first_stops::{self, Target, preserves_whitespace};
use super::write_to_position::{Placed, Receiver};
use super::*;

/// `WriteTo(Text)`.
pub(super) fn write_to_text(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::write_to_text(&r, c.ret_used())?;
    // An unassigned XmlElement raises NotInitialized naming XmlNode (corpus:"LT XmT Element"/Default_Element_Uninitialized Default_Element_Uninitialized `writeto`).
    if unassigned(&r, "XmlElement") {
        return Err(uninitialized("XmlNode"));
    }
    let recv = Receiver::of(&r);
    let h = recv_write_to(r)?;
    if let Some(failed) = space::failed_write(&h, c.ret_used()) {
        return failed;
    }
    // A character XML 1.0 does not allow raises and leaves the Text as it was (XmlWriteToErrors.al:672 State_Text_Variable).
    let written = serialize_checked(&h, true)?.map_err(|bad| {
        lone_halves::write_to(recv, &h, None, None, c.ret_used(), &bad).unwrap_or_else(|| unwritable(&h, &bad))
    })?;
    a[0] = Value::Text(with_references(recv, &h, written)?.into());
    Ok(Value::Boolean(true))
}

/// The error of `WriteTo` for the character `bad` names. Pinned for a document without a declaration whose only child is an
/// element without a namespace, prefix or attributes that holds one text with U+0001 or U+000B (xml/XmlDocReadWrite.al:878,
/// corpus:"LT XmT Doc ReadWrite"/WriteTo_Char_Not_Allowed_In_Xml); every other shape [`serialize_checked`] stops at is assumed
/// (`xml-invalid-chars`).
fn unwritable(h: &Handle, bad: &Unwritable) -> Signal {
    if !(bad.in_text && matches!(bad.c, '\u{1}' | '\u{B}') && is_pinned_document(h)) {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlInvalidChars);
    }
    nav_argument()
}

/// The document of the pin: no declaration, one child, an element without a namespace, prefix or attributes whose only child is
/// a text.
fn is_pinned_document(doc: &Handle) -> bool {
    let (decl, kids) = match with(doc, |d| match d {
        XData::Document { decl, children } => Some((decl.is_none(), children.clone())),
        _ => None,
    }) {
        Some(v) => v,
        None => return false,
    };
    let [root] = kids.as_slice() else { return false };
    let inner = with(root, |d| match d {
        XData::Element {
            prefix,
            ns,
            attrs,
            children,
            ..
        } if prefix.is_empty() && ns.is_empty() && attrs.is_empty() => Some(children.clone()),
        _ => None,
    });
    decl && matches!(inner.as_deref(), Some([t]) if with(t, |d| matches!(d, XData::Text(_))))
}

/// `WriteTo(XmlWriteOptions, var Text)`.
/// - A text, CDATA, comment, processing instruction, document type or declaration is written as by `WriteTo(Text)`, whatever
///   the options say (xml/lt-xml-remaining-node-methods/P104Write{Text,CData,Comment,PI,DocType,Decl}.al:P104_Text_Detached,
///   P104_Text_InDoc `m2`..`m4`; corpus:"LT P104 DocType Create"/P104_Create_WriteTo_Overloads `opt_true`, `opt_false`); an unassigned
///   document type or declaration raises `NotInitialized` naming `XmlNode` (corpus:"LT P104 Write Decl"/P104_WriteTo_Uninitialised `uninit2`).
/// - A document or element with `PreserveWhitespace(true)` is written unindented, as by `WriteTo(XmlWriteOptions, OutStream)`
///   (xml/XmlDocReadWrite.al:392 WriteTo_Options, :418 WriteTo_Options_Whitespace; corpus:"LT P104 Write Node" `v2_m2`).
/// - A character XML 1.0 does not allow raises in the calls of [`first_stops`] and leaves the Text as it was.
/// - An attribute is not pinned (corpus:"LT P97 Attr WriteTo"/WriteTo_TextOptions asserts nothing).
pub(super) fn write_to_text_options(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    write_to_text_options_as(Receiver::Own, c.ret_used(), r, a)
}

/// [`write_to_text_options`] through an XmlNode.
pub(super) fn node_write_to_text_options(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    write_to_text_options_as(Receiver::Node, c.ret_used(), r, a)
}

fn write_to_text_options_as(recv: Receiver, used: bool, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv_write_to(r)?;
    let indent = match &a[0] {
        Value::Library(_, cell) => match &*cell.borrow() {
            LibraryValue::XmlWriteOptions { unindented, .. } => !unindented,
            LibraryValue::Empty => true,
            _ => return unsupported("WriteTo with something that is not an XmlWriteOptions"),
        },
        _ => return unsupported("WriteTo with something that is not an XmlWriteOptions"),
    };
    let untouched = matches!(&a[0], Value::Library(_, cell) if matches!(&*cell.borrow(), LibraryValue::Empty));
    let failed = space::failed_write(&h, used);
    let text = match kind(&h) {
        "XmlAttribute" => return unsupported("XmlAttribute.WriteTo(XmlWriteOptions, Text) (not pinned)"),
        "XmlDocument" | "XmlElement" if untouched => {
            return unsupported(
                "WriteTo(XmlWriteOptions, Text) of a document or element with options never set (not pinned)",
            );
        }
        "XmlDocument" | "XmlElement" => match failed {
            Some(failed) => return failed,
            None => match serialize_checked(&h, indent)? {
                Ok(text) => text,
                Err(bad) => match lone_halves::write_to(recv, &h, Some(&a[0]), None, used, &bad) {
                    Some(stop) => return Err(stop),
                    None if first_stops::row(recv, &h, Some(&a[0]), Target::Text, used, &bad).is_some() => {
                        return Err(nav_argument());
                    }
                    None => serialize_with(&h, indent)?,
                },
            },
        },
        _ => serialize(&h)?,
    };
    a[1] = Value::Text(text.into());
    Ok(Value::Boolean(true))
}

/// `XmlAttribute.WriteTo(OutStream)`: the attribute's text in UTF-8, without a byte order mark
/// (xml/xml/P97AttrWrite.al:150 WriteTo_OutStream `k1`..`k6`: `a="plain"` is 9 bytes, the first
/// character `a`). Into a stream that holds bytes it writes as `write_to_position` says
/// (pinned, XmlWriteToStreamWriters.al:293 codeunit 77584 and XmlWriteToStreamReceivers.al:421 codeunit 77587).
pub(super) fn attribute_write_to_outstream(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    let mut placed = None;
    let result = attribute_write(&h, &mut a[0], &mut placed);
    super::write_to_position::note_write_to(&a[0], placed, None);
    result
}

/// [`attribute_write_to_outstream`] of `h`; `placed`: where it wrote, `None` for main's write.
fn attribute_write(h: &Handle, stream: &mut Value, placed: &mut Option<Placed>) -> NResult {
    crate::stream_borrowed::over_the_copy(stream, || Ok(false))?;
    // A value XML allows writes where `write_to_position` says (77584, 77587); every other keeps main's write.
    match serialize_checked(h, false)? {
        Ok(text) => {
            if let Some(p) = super::write_to_position::write_at_position(Receiver::Own, h, stream, &text, false)? {
                *placed = Some(p);
                return Ok(Value::Boolean(true));
            }
            if super::write_to_position::write_ruled(Receiver::Own, h, stream, &text, (false, true), false, false)? {
                return Ok(Value::Boolean(true));
            }
        }
        // A value with U+0001 writes nothing into the stream 77583 measured and raises.
        Err(bad) => {
            if let Some(stop) = lone_halves::write_to(Receiver::Own, h, None, Some(&mut *stream), false, &bad) {
                return Err(stop);
            }
            if let Some((_, p)) = super::write_to_position::kept_before_value(Receiver::Own, h, stream, &bad)? {
                *placed = Some(p);
                return Err(unwritable(h, &bad));
            }
        }
    }
    super::write_to_position::before_main_write(stream)?;
    let text = serialize(h)?;
    crate::stream::write_raw_bytes_fresh(stream, text.as_bytes())?;
    Ok(Value::Boolean(true))
}

/// `WriteTo([XmlWriteOptions,] OutStream)` of a declaration: an unassigned one raises `NotInitialized` naming `XmlNode`
/// (corpus:"LT P104 Write Decl"/P104_WriteTo_Uninitialised `uninit3`, `uninit4`). What an assigned one writes is one byte longer than its markup
/// (corpus:"LT P104 Write Decl"/P104_Stream_Detached#'v1_m1_len' `v1_m1_len` 56 for 55 characters) and that byte is not pinned.
pub(super) fn declaration_write_to_outstream(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let _ = recv_or_uninit(r, "XmlNode")?;
    unsupported("XmlDeclaration.WriteTo(OutStream): the byte after the markup is not pinned")
}

/// `WriteTo([XmlWriteOptions,] OutStream)`: UTF-8 with a byte order mark, whatever the encoding of the
/// stream, the declaration saying `utf-8`; `PreserveWhitespace(true)` writes the document unindented
/// (corpus:"Probe XmlDoc WriteTo OutStream"). A document without a `utf-8` declaration is written as
/// [`outstream_declaration`] says; another shape is refused.
pub(super) fn write_to_outstream(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    write_to_outstream_as(Receiver::Own, c.ret_used(), r, a)
}

/// [`write_to_outstream`] through an XmlNode.
pub(super) fn node_write_to_outstream(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    write_to_outstream_as(Receiver::Node, c.ret_used(), r, a)
}

/// [`write_to_outstream`] called on the AL type `recv`; the stream records the call
/// ([`super::write_to_position::note_write_to`]).
fn write_to_outstream_as(recv: Receiver, used: bool, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (mut placed, mut whole) = (None, None);
    let result = write_node_to_outstream(recv, used, r, a, &mut placed, &mut whole);
    if let Some(stream) = a.last() {
        super::write_to_position::note_write_to(stream, placed, whole);
    }
    result
}

fn write_node_to_outstream(
    recv: Receiver,
    used: bool,
    r: Option<&mut Value>,
    a: &mut [Value],
    placed: &mut Option<Placed>,
    whole: &mut Option<(String, bool)>,
) -> NResult {
    let h = recv_write_to(r)?;
    let stream = a.len() - 1;
    let options = a[..stream].first();
    // The error of a File's closed stream is measured for XmlDocument.WriteTo(OutStream) alone; every other form keeps the
    // refusal of `file_streams::closed_check`.
    if matches!(recv, Receiver::Own)
        && options.is_none()
        && with(&h, |d| matches!(d, XData::Document { .. }))
        && let Value::Library(_, out) = &a[stream]
        && let LibraryValue::OutStream(blob, ..) = &*out.borrow()
    {
        crate::file_streams::write_mode_check(blob)?;
    }
    let indent = match options {
        None => true,
        Some(Value::Library(_, cell)) => match &*cell.borrow() {
            LibraryValue::XmlWriteOptions { unindented, .. } => !unindented,
            LibraryValue::Empty => true,
            _ => return unsupported("WriteTo with something that is not an XmlWriteOptions"),
        },
        Some(_) => return unsupported("WriteTo with something that is not an XmlWriteOptions"),
    };
    // After a DotNet `GZipStream.CopyTo` a document without a declaration goes over the copied bytes (corpus PR 2641,
    // GZipDotNet_CopyToOutStream_ThenXml); every other node keeps main's write.
    let over_copy = crate::stream_borrowed::over_the_copy(&a[stream], || {
        Ok(matches!(outstream_declaration(&h, options), Some(OutDecl::AddUtf8))
            && with(&h, |d| matches!(d, XData::Document { decl: None, .. }))
            && serialize_checked(&h, indent)?.is_ok())
    })?;
    // `measured_stream`: a receiver and a stream corpus PR 1856 measured after other bytes.
    let measured_stream = options.is_none() && state_measured_kind(&h) && measured_written_stream(&a[stream])?;
    let checked = serialize_checked(&h, indent)?;
    if let Err(bad) = &checked
        && let [options @ .., stream] = &mut *a
        && let Some(stop) = lone_halves::write_to(recv, &h, options.first(), Some(stream), used, bad)
    {
        return Err(stop);
    }
    let options = a[..stream].first();
    // `clean`: the check found no character XML does not allow; only such a text is written at the position.
    let mut clean = false;
    let resets_shared = resets_shared_position(&h, options.is_none());
    let with_options = options.is_some();
    let root_kept = match (&checked, options) {
        (Err(bad), None) if first_stops::in_root_text(recv, &h, used, bad) => {
            super::write_to_position::kept_with_options(&a[stream], bad)?
        }
        _ => None,
    };
    // The row of a call that raises where main did not.
    let mut stop = None;
    let (mut text, mut bad, mut keep) = match options {
        Some(options) => match checked {
            Ok(text) => {
                clean = true;
                (text, None, Keep::Whole)
            }
            Err(bad) => {
                stop = first_stops::row(recv, &h, Some(options), Target::Stream, used, &bad);
                let kept = match stop {
                    Some(_) => super::write_to_position::kept_with_options(&a[stream], &bad)?,
                    None => None,
                };
                match kept {
                    Some(kept) => {
                        *whole = Some((
                            super::write_to_position::says_utf8(&serialize_with(&h, indent)?),
                            resets_shared,
                        ));
                        (kept, Some(bad), Keep::BeforeValue)
                    }
                    None => (serialize_with(&h, indent)?, None, Keep::Whole),
                }
            }
        },
        None => match checked {
            Ok(text) => {
                clean = true;
                (with_references(recv, &h, text)?, None, Keep::Whole)
            }
            // Main writes a bad namespace whole, without an error.
            Err(bad) if matches!(bad.value_start, Some((_, Place::OwnNamespace))) => {
                stop = first_stops::row(recv, &h, None, Target::Stream, used, &bad);
                let kept = match stop {
                    Some(_) => super::write_to_position::kept_before_value(recv, &h, &a[stream], &bad)?,
                    None => None,
                };
                let main = serialize_with(&h, indent)?;
                match kept {
                    Some((kept, _)) => {
                        *whole = Some((super::write_to_position::says_utf8(&main), resets_shared));
                        (kept, Some(bad), Keep::BeforeValue)
                    }
                    None => (main, None, Keep::Whole),
                }
            }
            Err(bad) if root_kept.is_some() => {
                *whole = Some((
                    super::write_to_position::says_utf8(&serialize_with(&h, indent)?),
                    resets_shared,
                ));
                (root_kept.unwrap_or_default(), Some(bad), Keep::BeforeValue)
            }
            Err(bad) => match super::write_to_position::kept_before_value(recv, &h, &a[stream], &bad)? {
                Some((kept, p)) => {
                    *placed = Some(p);
                    (kept, Some(bad), Keep::BeforeValue)
                }
                None => kept_of_unwritable(&h, indent, measured_stream, bad)?,
            },
        },
    };
    let is_doc = with(&h, |d| matches!(d, XData::Document { .. }));
    let (mut utf16, mut latin1, mut pi_first, mut declared) = (false, false, false, false);
    text = if is_doc && !text.starts_with("<?xml version=\"1.0\" encoding=\"utf-8\"") {
        let decl = outstream_declaration(&h, options);
        pi_first = matches!(decl, Some(OutDecl::PiFirst));
        match decl {
            Some(OutDecl::AddUtf8 | OutDecl::PiFirst) => super::write_to_position::says_utf8(&text),
            Some(OutDecl::Keep) => text,
            Some(OutDecl::Latin1) => {
                latin1 = true;
                text
            }
            Some(OutDecl::Utf16) => {
                utf16 = true;
                text
            }
            Some(OutDecl::Declared(d)) if clean => {
                declared = true;
                if d.named {
                    text
                } else {
                    super::write_to_position::says_utf8(&text)
                }
            }
            Some(OutDecl::Declared(_)) | None => return refuse_document(&h, clean, &text),
        }
    } else {
        text
    };
    if let (Keep::BeforeValue, Some(bad)) = (keep, &bad) {
        // A document here has no declaration of its own: its declaration now says `utf-8` (77583 `document`).
        if whole.is_some() {
            // The position the streams of the Blob share is 0 after it (assumed `xml-write-to-after-stop`, 2704 `ReadThenCopy`).
            let (b, _) = crate::stream::out_buf(Some(&mut a[stream]))?;
            crate::stream_self_copy::carry(&b, crate::stream_self_copy::After::Start, || {
                super::write_to_position::write_kept(&h, &mut a[stream], &text)
            })?;
        } else {
            super::write_to_position::write_kept(&h, &mut a[stream], &text)?;
        }
        return Err(match stop {
            Some(row) => {
                if let Some(assumed) = row.assumed {
                    crate::assumptions::assume(assumed);
                }
                nav_argument()
            }
            None => unwritable(&h, bad),
        });
    }
    if bad.is_some() && utf16 {
        // Not measured for a UTF-16 document: written whole, as on main.
        (text, bad, keep) = (serialize_with(&h, indent)?, None, Keep::Whole);
    }
    // A document or element writes after the bytes of the measured stream without a byte order mark (assumed
    // `xml-write-to-outstream-state`, XmlWriteToErrors.al:690 `valid`, 40 and 80 bytes). Every other stream keeps main's mark.
    let appends = !utf16 && !declared && measured_stream && matches!(kind(&h), "XmlDocument" | "XmlElement");
    if appends || keep == Keep::Partial {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlWriteToOutStreamState);
    }
    if let Some(blob) = over_copy {
        let mark = if blob.borrow().write_pos == 0 {
            super::write_to_position::UTF8_MARK
        } else {
            &[]
        };
        let bytes = [mark, text.as_bytes()].concat();
        crate::stream_borrowed::write_routed(&blob, &bytes, crate::stream_borrowed::Route::StaysAfterCopy)?;
        return Ok(Value::Boolean(true));
    }
    if (clean, utf16) == (true, false)
        && super::write_to_position::write_after_stop(recv, &h, with_options, &mut a[stream], &text)?
    {
        return Ok(Value::Boolean(true));
    }
    if (clean, utf16, with_options) == (true, false, false) {
        *placed = super::write_to_position::write_at_position(recv, &h, &mut a[stream], &text, latin1)?;
        if placed.is_some() {
            return Ok(Value::Boolean(true));
        }
    }
    let mains = !(pi_first || latin1 || declared);
    if clean
        && super::write_to_position::write_ruled(
            recv,
            &h,
            &mut a[stream],
            &text,
            (with_options, indent),
            mains,
            appends,
        )?
    {
        return Ok(Value::Boolean(true));
    }
    if !mains {
        // Main refuses them; `write_to_position` serves the measured streams.
        return refuse_document(&h, clean, &text);
    }
    super::write_to_position::before_main_write(&a[stream])?;
    let enc = if utf16 {
        DeclaredEncoding::Utf16
    } else {
        DeclaredEncoding::Utf8
    };
    let mut bytes = enc.encode(&text).unwrap_or_default();
    if !appends && !super::write_to_position::unmarked(&a[stream])? {
        bytes.splice(0..0, enc.mark().iter().copied());
    }
    if let (Some(bad), Keep::Partial) = (&bad, keep) {
        // What was written before the text that holds the character stays in the stream, and the stream's position stays
        // where it was (assumed `xml-write-to-outstream-state`, corpus PR 1856, XmlWriteToErrors.al:690 State_OutStream_Length).
        // An XmlText writes nothing (`stream_unwritable`).
        if !text.is_empty() {
            let (b, _) = crate::stream::out_buf(Some(&mut a[stream]))?;
            let pos = b.borrow().write_pos;
            crate::stream::write_bytes(&b, &bytes);
            b.borrow_mut().write_pos = pos;
        }
        return Err(unwritable(&h, bad));
    }
    // A text, CDATA, comment or processing instruction leaves the stream where it was, as JSON does: a second WriteTo writes over the
    // first one's bytes (corpus:"LT P90 CData Read"/WriteTo_OutStream_TwiceIntoSameStream and its three siblings:
    // one copy, 16 bytes). Pinned for a stream nothing else was written to. A document and an element append, as on main,
    // where `write_to_position` does not write them.
    // A document type is pinned only for a stream nothing was written to (corpus:"LT P104 Write DocType"/P104_Stream_Detached): a second WriteTo
    // into the same stream, or one after other bytes, is refused.
    if with(&h, |d| matches!(d, XData::DocType { .. })) {
        crate::stream::write_raw_bytes_fresh(&mut a[stream], &bytes)?;
    } else if with(&h, |d| !matches!(d, XData::Document { .. } | XData::Element { .. })) {
        crate::stream::write_raw_bytes_rewinding(&mut a[stream], &bytes)?;
    } else {
        super::write_to_position::refuse_append_after_position_write(&a[stream])?;
        let (b, _) = crate::stream::out_buf(Some(&mut a[stream]))?;
        let at_start = b.borrow().write_pos == 0;
        if (
            resets_shared,
            bad.is_none(),
            keep == Keep::Whole,
            appends,
            utf16,
            at_start,
        ) == (true, true, true, false, false, true)
        {
            crate::stream_self_copy::carry(&b, crate::stream_self_copy::After::Start, || {
                crate::stream::write_raw_bytes(&mut a[stream], &bytes)
            })?;
        } else {
            crate::stream::write_raw_bytes(&mut a[stream], &bytes)?;
        }
    }
    match bad {
        Some(bad) => Err(unwritable(&h, &bad)),
        None => Ok(Value::Boolean(true)),
    }
}

/// A document whose `WriteTo(OutStream)`, written whole with a byte order mark from the start of the stream, puts the position
/// the streams of a Blob share back to 0 (`stream_self_copy`; assumed `copystream-same-blob-doubles`, corpus PR 1978
/// ImageHandlerSelfCopy.al OutXmlWriteTo_ThenCopy: `XmlDocument.ReadFrom('<a/>')` without XmlWriteOptions, then a same-Blob
/// copy holds the 48 bytes twice). An element, a document with its own declaration or other children, and a write with
/// options keep main's result.
fn resets_shared_position(h: &Handle, no_options: bool) -> bool {
    let no_decl = with(h, |d| matches!(d, XData::Document { decl: None, .. }));
    let shape: Vec<&str> = children_of(h).iter().map(kind).collect();
    (no_decl, shape.as_slice(), no_options) == (true, &["XmlElement"][..], true)
}

/// How much of the text `WriteTo(OutStream)` writes before it raises.
#[derive(Clone, Copy, PartialEq)]
enum Keep {
    /// All of it (no error, or one raised after main's bytes).
    Whole,
    /// What [`stream_unwritable`] keeps, the position left where it was (corpus PR 1856).
    Partial,
    /// What [`super::write_to_position::kept_before_value`] keeps (XmlWriteToStreamWriters.al:293, codeunit 77584).
    BeforeValue,
}

/// The text `WriteTo(OutStream)` without options writes when [`serialize_checked`] stopped at `bad`, the error it raises after
/// it and how it writes it. `measured_stream`: the stream corpus PR 1856 measured after other bytes.
fn kept_of_unwritable(
    h: &Handle,
    indent: bool,
    measured_stream: bool,
    bad: Unwritable,
) -> Result<(String, Option<Unwritable>, Keep), Signal> {
    Ok(match stream_unwritable(h, &bad) {
        // The error is not measured: written whole, as on main.
        None => (serialize_with(h, indent)?, None, Keep::Whole),
        Some(kept) if measured_stream => (kept, Some(bad), Keep::Partial),
        // The error is measured, the stream after it is not: main's bytes, then the error.
        Some(_) => (serialize_with(h, indent)?, Some(bad), Keep::Whole),
    })
}

/// What `WriteTo(OutStream)` without options keeps of the text when [`serialize_checked`] stopped at `bad`: `Some` when it raises
/// (assumed `xml-invalid-chars`). A document, an element or an XmlNode of one keeps what was written before the text value that
/// holds the character (XmlWriteToErrors.al:690); an XmlText and an XmlComment keep nothing (:428, :446, :501, :690 `xmltext`).
/// `None` for every other shape (a character in another place of a document or element): main's result, no error.
fn stream_unwritable(h: &Handle, bad: &Unwritable) -> Option<String> {
    match kind(h) {
        "XmlDocument" | "XmlElement" if bad.in_text => Some(bad.written.clone()),
        "XmlText" | "XmlComment" => Some(String::new()),
        _ => None,
    }
}

/// The receivers corpus PR 1856 measured the stream after the error of (XmlWriteToErrors.al:690: `element`, `document`, `node`
/// of an element, `xmltext`). An XmlComment is not measured there.
fn state_measured_kind(h: &Handle) -> bool {
    matches!(kind(h), "XmlDocument" | "XmlElement" | "XmlText")
}

/// Whether `stream` is the one corpus PR 1856 measured `WriteTo(OutStream)` into after other bytes (XmlWriteToErrors.al:645-:705
/// `StreamState`): `CreateOutStream` without an encoding on an empty Blob, one `WriteText` of 3 bytes through it, nothing else
/// since. The facts, in order: the OutStream's encoding, that history ([`LineBreakHistory::one_text_write`]), the bytes, the
/// position.
///
/// [`LineBreakHistory::one_text_write`]: crate::stream_line_breaks::LineBreakHistory::one_text_write
fn measured_written_stream(stream: &Value) -> Result<bool, Signal> {
    let (b, enc) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    let buf = b.borrow();
    let facts = (
        enc,
        buf.line_breaks.one_text_write(buf.content_edits),
        buf.bytes.len(),
        buf.write_pos,
    );
    Ok(facts == (crate::stream::Encoding::MsDos, true, 3, 3))
}

/// What `WriteTo(OutStream)` does with the declaration of a document that does not say `utf-8`.
pub(super) enum OutDecl {
    /// No declaration, or one without an encoding: the declaration says `utf-8`.
    AddUtf8,
    /// No declaration, a processing instruction and then the root, no options: the declaration says `utf-8`, written only where
    /// `write_to_position` serves it (pinned, XmlWriteToStreamReceivers.al:380 `document
    /// pi`); every other stream keeps main's refusal.
    PiFirst,
    /// `encoding="UTF-8"`: kept as written.
    Keep,
    /// `encoding="utf-16"`: UTF-16 LE with its byte order mark.
    Utf16,
    /// `XmlDeclaration.Create('1.0', 'iso-8859-1', '')`, no options: ISO-8859-1 bytes without a byte order mark (assumed
    /// pinned, XmlWriteToStreamWriters.al:644-:665 `DeclarationLatin1_*`, `write_to_position`).
    Latin1,
    /// Any other declaration, other nodes beside the root or other options: the bytes of its encoding behind the byte order mark (assumed `xml-write-declared-encoding`, `declared_encoding.rs` `measured_declaration`).
    Declared(Declared),
}

/// The pinned shapes, all of a document with one root element and nothing else:
/// - read by `ReadFrom` from text and written without XmlWriteOptions, with no declaration, a `version="1.0"` declaration
///   without encoding, `encoding="utf-16"` or `encoding="UTF-8"` (corpus:"LT P97 Doc WriteTo"/QZ_WriteTo_OutStream_ReadFromText
///   QZ_WriteTo_OutStream_ReadFromText);
/// - without a declaration, also with XmlWriteOptions that `PreserveWhitespace(true)` set: the declaration says `utf-8`
///   (xml/XmlDocReadWrite.al:442-459 WriteTo_OutStream_Options);
/// - built in code (writer TV, corpus branch al-runtime-rs-staging-tv 8ae7ac0b, corpus:"LT DE Xml Declaration Encoding"
///   TV_WriteToOutStream_*): with a declaration of `XmlDeclaration.Create('1.0', ..)`, `UTF-8` with standalone `yes` or
///   `no` is kept as written (`yes` also with those options), and `utf-16` with standalone empty or `yes`, and an empty
///   encoding with standalone empty, are written in UTF-16 LE with its byte order mark, the declaration as written.
///
/// Next to them, with and without XmlWriteOptions: the documents of [`measured_declaration`] (assumed
/// `xml-write-declared-encoding`).
///
/// Anything else is not pinned.
pub(super) fn outstream_declaration(h: &Handle, options: Option<&Value>) -> Option<OutDecl> {
    let kids = children_of(h);
    let shape: Vec<&str> = kids.iter().map(kind).collect();
    let no_decl = with(h, |d| matches!(d, XData::Document { decl: None, .. }));
    if (shape.as_slice(), no_decl, options.is_none()) == (&["XmlProcessingInstruction", "XmlElement"][..], true, true) {
        return Some(OutDecl::PiFirst);
    }
    let measured = || measured_declaration(h).map(OutDecl::Declared);
    let after_line_feed = match shape.as_slice() {
        ["XmlElement"] => false,
        ["XmlText", "XmlElement"] if with(&kids[0], |d| matches!(d, XData::Text(t) if t == "\n")) => true,
        _ => return measured(),
    };
    // Options: none, or a value that `PreserveWhitespace(true)` set (it writes unindented).
    let preserve = match options {
        None => false,
        Some(options) if preserves_whitespace(options) => true,
        Some(_) => return measured(),
    };
    let decl = with(h, |d| match d {
        XData::Document { decl, .. } => decl.clone(),
        _ => None,
    });
    // No declaration, also with those options: xml/XmlDocReadWrite.al:442-459 WriteTo_OutStream_Options (read from text).
    let Some(decl) = decl else {
        return if after_line_feed {
            measured()
        } else {
            Some(OutDecl::AddUtf8)
        };
    };
    let pinned = with(&decl, |d| match d {
        _ if after_line_feed => None,
        XData::Declaration {
            version,
            encoding,
            standalone,
            explicit: false,
        } if version == "1.0" && standalone.is_empty() && !preserve => match encoding.as_str() {
            "" => Some(OutDecl::AddUtf8),
            "UTF-8" => Some(OutDecl::Keep),
            "utf-16" => Some(OutDecl::Utf16),
            _ => None,
        },
        XData::Declaration {
            version,
            encoding,
            standalone,
            explicit: true,
        } if version == "1.0" => match (encoding.as_str(), standalone.as_str(), preserve) {
            ("UTF-8", "yes", _) | ("UTF-8", "no", false) => {
                // Pinned by corpus:"LT DE Xml Declaration Encoding" TV_WriteToOutStream_BuiltWithoutDeclaration_Options, TV_WriteToOutStream_Utf8Declaration_OtherStreams, TV_WriteToOutStream_Utf16AndNoEncodingDeclarations, TV_XmlWriteOptions_AsContent_DocumentAdd (was assumption `xml-write-to-outstream-built`).
                Some(OutDecl::Keep)
            }
            ("iso-8859-1", "", false) if options.is_none() => Some(OutDecl::Latin1),
            ("utf-16", "" | "yes", false) | ("", "", false) => {
                // Pinned by corpus:"LT DE Xml Declaration Encoding" TV_WriteToOutStream_BuiltWithoutDeclaration_Options, TV_WriteToOutStream_Utf8Declaration_OtherStreams, TV_WriteToOutStream_Utf16AndNoEncodingDeclarations, TV_XmlWriteOptions_AsContent_DocumentAdd (was assumption `xml-write-to-outstream-built`).
                Some(OutDecl::Utf16)
            }
            _ => None,
        },
        _ => None,
    });
    pinned.or_else(measured)
}

/// `XmlWriteOptions.PreserveWhitespace(Value)` (corpus:"Probe XmlDoc WriteTo OutStream").
pub(super) fn write_options_preserve_whitespace(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let Some(Value::Library(_, cell)) = r else {
        return unsupported("PreserveWhitespace on something that is not an XmlWriteOptions");
    };
    let Some(Value::Boolean(on)) = a.first() else {
        return unsupported("PreserveWhitespace with something that is not a Boolean");
    };
    // `PreserveWhitespace(false)` on a new value writes unindented (corpus:"LT P97 Doc WriteTo"/WriteTo_TextOptions_Variants
    // WriteTo_TextOptions_Variants `drop2`..`drop4`), while `true` and then `false` on one value writes indented again
    // (xml/XmlDocReadWrite.al:392 WriteTo_Options `preserve_false`, :418; corpus:"Probe XmlDoc WriteTo OutStream"/WriteToWithOptions_PreserveWhitespace;
    // corpus:"LT P104 Element"/P104_WriteTo_AllOverloads): the setting follows only a change of the flag.
    let (was, unindented) = match &*cell.borrow() {
        LibraryValue::XmlWriteOptions {
            preserve_whitespace,
            unindented,
        } => (*preserve_whitespace, *unindented),
        _ => (false, true),
    };
    let unindented = if *on != was { *on } else { unindented };
    *cell.borrow_mut() = LibraryValue::XmlWriteOptions {
        preserve_whitespace: *on,
        unindented,
    };
    Ok(Value::Null)
}

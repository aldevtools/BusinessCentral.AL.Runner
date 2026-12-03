//! Where `WriteTo(OutStream)` without XmlWriteOptions writes and where it leaves the stream, as corpus PR 1867 measured it
//! (assumed `xml-stream-states`, tests/al-language/xml/xml/XmlWriteToStreamWriters.al, codeunits 77584 "XML WriteTo Written
//! Stream" and 77585 "XML WriteTo Encodings", the same values on BC 27.5, 28.5 and 29.0, through every OutStream encoding):
//! - the bytes go to the stream's position, over what is there, in UTF-8 whatever the OutStream's encoding (ISO-8859-1 for a
//!   document that declares it);
//! - a byte order mark comes first only at position 0, never for an XmlAttribute or an ISO-8859-1 document;
//! - the position does not move, so a later WriteText writes over the XML, except: an XmlAttribute moves it past its bytes,
//!   and a document with a declaration of its own moves it past the mark, the declaration and its line end.
//!
//! Only for the receivers ([`measured_receiver`]) and stream histories ([`measured_history`]) those cells measured; every
//! other WriteTo keeps main's write.

use super::*;
use crate::assumptions::{Assumption, assume};

/// The document declarations 77585 measured: `XmlDeclaration.Create('1.0', 'utf-8', '')` (`DeclarationUtf8_*`) and
/// `XmlDeclaration.Create('1.0', 'iso-8859-1', '')` (`DeclarationLatin1_*`), each over one root element.
fn measured_declaration(h: &Handle) -> Option<bool> {
    let (decl, kids) = with(h, |d| match d {
        XData::Document { decl, children } => Some((decl.clone(), children.clone())),
        _ => None,
    })?;
    let [root] = kids.as_slice() else { return None };
    if !with(root, |d| matches!(d, XData::Element { .. })) {
        return None;
    }
    let Some(decl) = decl else {
        return Some(false);
    };
    with(&decl, |d| match d {
        XData::Declaration {
            version,
            encoding,
            standalone,
            explicit: true,
        } if (version.as_str(), standalone.as_str()) == ("1.0", "")
            && ["utf-8", "iso-8859-1"].contains(&encoding.as_str()) =>
        {
            Some(true)
        }
        _ => None,
    })
}

/// The AL type `WriteTo(OutStream)` is called on: the node's own type, or XmlNode holding it.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Receiver {
    Own,
    Node,
}

/// Whether the pair of the AL type `recv` and the node `h` is a receiver 77583-77585 measured: an XmlElement, XmlText,
/// XmlComment, XmlCData, XmlProcessingInstruction and XmlAttribute through its own type, an element and a text through an
/// XmlNode (forms 3 and 13), or a document of [`measured_declaration`] through its own type. `Some(own_declaration)` for a
/// document.
fn measured_receiver(recv: Receiver, h: &Handle) -> Option<Option<bool>> {
    match (recv, kind(h)) {
        (
            Receiver::Own,
            "XmlElement" | "XmlText" | "XmlComment" | "XmlCData" | "XmlProcessingInstruction" | "XmlAttribute",
        )
        | (Receiver::Node, "XmlElement" | "XmlText") => Some(None),
        (Receiver::Own, "XmlDocument") => measured_declaration(h).map(Some),
        _ => None,
    }
}

/// Whether the buffer behind the OutStream has a history 77583-77585 measured: one `CreateOutStream` on it, when it was empty
/// (a new Temp Blob), then the stream's own writes, and no XML `WriteTo` into it before, or the one 77583 `Cell` made: a
/// `WriteTo` that stopped at U+0001 ([`kept_before_value`], [`write_kept`]), then one `WriteText` of the default encoding
/// (XmlWriteToStreamWriters.al:183), then this one (:185 ` valid=`). For an XmlAttribute (`attribute`) also one XmlAttribute
/// written at the position before (P97AttrWrite.al:236 WriteTo_OutStream_AppendsToStream: `a="1"b="2"`).
fn measured_history(b: &crate::stream::BlobBuf, attribute: bool) -> bool {
    let h = &b.line_breaks;
    let after_stop = h.xml_kept.map(|(edits, texts)| (edits.wrapping_add(1), texts + 1));
    let earlier = match h.xml_write_tos {
        0 => true,
        1 => {
            after_stop == Some((b.content_edits, h.default_text_writes())) || (attribute, h.xml_attributes) == (true, 1)
        }
        _ => false,
    };
    (h.out_opens(), h.empty_opens, earlier) == (1, 1, true)
}

/// Where one `WriteTo(OutStream)` of an XML node wrote ([`note_write_to`]).
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Placed {
    /// Main's write, or it raised before writing.
    Main,
    /// [`write_at_position`] wrote it.
    AtPosition,
    /// [`write_at_position`] wrote an XmlAttribute.
    AttributeAtPosition,
    /// It stopped at a character and [`write_kept`] kept the bytes up to the value.
    Stopped,
}

/// Records one `WriteTo(OutStream)` of an XML node into `stream`, whatever it wrote or raised (every caller, after it ran).
pub(super) fn note_write_to(stream: &Value, placed: Placed) {
    if let Ok((b, _)) = crate::stream::out_buf(Some(&mut stream.clone())) {
        let mut buf = b.borrow_mut();
        let edits = buf.content_edits;
        let kept_at = (placed == Placed::Stopped).then_some(edits);
        let attribute = placed == Placed::AttributeAtPosition;
        buf.line_breaks
            .note_xml_write_to(placed != Placed::Main, attribute, kept_at);
    }
}

/// Main appends a document or an element at the stream's position. After a `WriteTo` that wrote at the position
/// ([`Placed::AtPosition`], [`Placed::Stopped`]) that position is the one corpus PR 1867 measured, not main's, and what a
/// later `WriteTo` does there is not measured: refused.
pub(super) fn refuse_append_after_position_write(stream: &Value) -> Result<(), Signal> {
    let (b, _) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    if b.borrow().line_breaks.xml_at_position {
        return unsupported(
            "WriteTo(OutStream) of a document or element into a stream an earlier WriteTo wrote at its position (not measured)",
        );
    }
    Ok(())
}

/// What `WriteTo(OutStream)` without XmlWriteOptions keeps of `h` when the check stopped at `bad`, for the shapes 77583
/// "XML WriteTo Error Stream" measured (XmlWriteToStreamWriters.al:155-:290, the payload U+0001, a `CreateOutStream` without an
/// encoding on an empty Temp Blob, nothing written yet): what was written up to the start of the value
/// ([`Unwritable::value_start`]), none of it for an XmlAttribute without a namespace or prefix. The caller writes it with
/// [`write_kept`], then raises the error. `None` for every other shape: the caller's result.
pub(super) fn kept_before_value(
    recv: Receiver,
    h: &Handle,
    stream: &Value,
    bad: &Unwritable,
) -> Result<Option<String>, Signal> {
    let (b, enc) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    let fresh = {
        let buf = b.borrow();
        let state = (enc, buf.bytes.len(), buf.write_pos, buf.line_breaks.xml_write_tos);
        state == (crate::stream::Encoding::MsDos, 0, 0, 0) && measured_history(&buf, false)
    };
    if !(fresh && bad.c == '\u{1}') {
        return Ok(None);
    }
    let plain_attribute = with(
        h,
        |d| matches!(d, XData::Attribute { prefix, ns, .. } if (prefix.as_str(), ns.as_str()) == ("", "")),
    );
    let kept = match (measured_receiver(recv, h), kind(h)) {
        (Some(None), "XmlAttribute") if plain_attribute => Some(String::new()),
        // A document without a declaration of its own (77583 `document`, `document attr`, `document comment`, `document cdata`).
        (
            Some(None) | Some(Some(false)),
            "XmlElement" | "XmlText" | "XmlComment" | "XmlCData" | "XmlProcessingInstruction" | "XmlDocument",
        ) => bad.value_start.clone(),
        _ => None,
    };
    if kept.is_some() {
        assume(Assumption::XmlStreamStates);
    }
    Ok(kept)
}

/// Writes `kept`, what [`kept_before_value`] kept (a document's declaration made to say `utf-8` by the caller), into the
/// fresh stream: the byte order mark first, the position stays at 0. Nothing for an empty `kept` (the XmlAttribute).
pub(super) fn write_kept(stream: &mut Value, kept: &str) -> Result<(), Signal> {
    if kept.is_empty() {
        return Ok(());
    }
    let (b, _) = crate::stream::out_buf(Some(stream))?;
    let mut bytes = vec![0xEF, 0xBB, 0xBF];
    bytes.extend_from_slice(kept.as_bytes());
    crate::stream::write_bytes(&b, &bytes);
    b.borrow_mut().write_pos = 0;
    Ok(())
}

/// Writes `text`, the serialised receiver `h`, as the module header says, and answers true; false (nothing written) for a
/// receiver or stream history it does not cover ([`measured_receiver`], [`measured_history`]), which keeps main's write.
/// `latin1`: the document declares ISO-8859-1.
pub(super) fn write_at_position(
    recv: Receiver,
    h: &Handle,
    stream: &mut Value,
    text: &str,
    latin1: bool,
) -> Result<bool, Signal> {
    let Some(own_declaration) = measured_receiver(recv, h) else {
        return Ok(false);
    };
    let (b, _) = crate::stream::out_buf(Some(stream))?;
    if !measured_history(&b.borrow(), kind(h) == "XmlAttribute") {
        return Ok(false);
    }
    let mut bytes = Vec::new();
    if latin1 {
        for c in text.chars() {
            match u8::try_from(u32::from(c)) {
                Ok(b) => bytes.push(b),
                // A character ISO-8859-1 has no byte for: not measured.
                Err(_) => return Ok(false),
            }
        }
    } else {
        bytes.extend_from_slice(text.as_bytes());
    }
    assume(Assumption::XmlStreamStates);
    let pos = b.borrow().write_pos;
    let attribute = kind(h) == "XmlAttribute";
    let mark: &[u8] = if pos == 0 && !attribute && !latin1 {
        &[0xEF, 0xBB, 0xBF]
    } else {
        &[]
    };
    bytes.splice(0..0, mark.iter().copied());
    crate::stream::write_bytes(&b, &bytes);
    let after = if attribute {
        pos + bytes.len()
    } else if own_declaration == Some(true) {
        // Past the mark, the declaration and CR LF (`DeclarationUtf8_Fresh`: WriteText('z') lands at byte 60, after 3 + 55 + 2).
        pos + mark.len() + text.find("?>").map_or(0, |i| i + 2) + 2
    } else {
        pos
    };
    b.borrow_mut().write_pos = after;
    Ok(true)
}

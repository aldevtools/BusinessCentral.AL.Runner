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

/// The documents 77583-77586 measured: one root element, without a declaration (form 2), with `XmlDeclaration.Create('1.0',
/// 'utf-8', '')` (`DeclarationUtf8_*`) or `XmlDeclaration.Create('1.0', 'iso-8859-1', '')` (`DeclarationLatin1_*`); or without
/// a declaration, a processing instruction and then the root element (77586 form 31, XmlWriteToStreamReceivers.al:380).
/// `Some(own declaration)`.
fn measured_declaration(h: &Handle) -> Option<bool> {
    let (decl, kids) = with(h, |d| match d {
        XData::Document { decl, children } => Some((decl.clone(), children.clone())),
        _ => None,
    })?;
    let shape: Vec<&str> = kids.iter().map(kind).collect();
    match (shape.as_slice(), decl) {
        (["XmlElement"], None) | (["XmlProcessingInstruction", "XmlElement"], None) => Some(false),
        (["XmlElement"], Some(decl)) => with(&decl, |d| match d {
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
        }),
        _ => None,
    }
}

/// The AL type `WriteTo(OutStream)` is called on: the node's own type, or XmlNode holding it.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Receiver {
    Own,
    Node,
}

/// Whether the node `h` is a receiver 77583-77586 measured, through its own type or an XmlNode (77586 forms 21-25, 32, 33:
/// an XmlNode gives the bytes and error of the node's own type, XmlWriteToStreamReceivers.al:243-:292): an XmlElement,
/// XmlText, XmlComment, XmlCData, XmlProcessingInstruction or XmlAttribute, or a document of [`measured_declaration`].
/// `Some(own_declaration)` for a document.
fn measured_receiver(recv: Receiver, h: &Handle) -> Option<Option<bool>> {
    match (recv, kind(h)) {
        (
            Receiver::Own | Receiver::Node,
            "XmlElement" | "XmlText" | "XmlComment" | "XmlCData" | "XmlProcessingInstruction" | "XmlAttribute",
        ) => Some(None),
        (Receiver::Own | Receiver::Node, "XmlDocument") => measured_declaration(h).map(Some),
        _ => None,
    }
}

/// What one `WriteTo(OutStream)` wrote at the stream's position, for the pairs 77587 measured ([`MEASURED_PAIRS`]). A document
/// is [`Written::Document`] only without a declaration and with one root element (form 2).
#[derive(Clone, Copy, PartialEq)]
#[repr(u8)]
pub(super) enum Written {
    Element = 1,
    Document,
    OtherDocument,
    Text,
    Comment,
    CData,
    Pi,
    Attribute,
}

fn written(h: &Handle) -> Written {
    match kind(h) {
        "XmlElement" => Written::Element,
        "XmlDocument" if measured_declaration(h) == Some(false) && children_of(h).len() == 1 => Written::Document,
        "XmlText" => Written::Text,
        "XmlComment" => Written::Comment,
        "XmlCData" => Written::CData,
        "XmlProcessingInstruction" => Written::Pi,
        "XmlAttribute" => Written::Attribute,
        _ => Written::OtherDocument,
    }
}

/// The (first, second) pairs of two `WriteTo` calls into one stream that 77587 "XML WriteTo Twice" measured, each valid then
/// valid and valid then with U+0001 (XmlWriteToStreamReceivers.al:468-:586; an XmlNode counts as its node's type).
const MEASURED_PAIRS: &[(Written, Written)] = {
    use Written::*;
    &[
        (Document, Document),
        (Document, Element),
        (Element, Document),
        (Element, Element),
        (Attribute, Attribute),
        (Attribute, Element),
        (Element, Attribute),
        (Comment, Comment),
        (CData, CData),
        (Pi, Pi),
        (Text, Text),
        (Text, Document),
        (Document, Text),
        (Pi, Element),
    ]
};

/// Whether the buffer behind the OutStream has a history 77583-77587 measured for a `WriteTo` of `now` (`stops`: it stops at
/// U+0001): one `CreateOutStream` on it, when it was empty (a new Temp Blob), then the stream's own writes, and
/// - no XML `WriteTo` into it before; or
/// - one `WriteTo` at the position ([`write_at_position`], [`write_kept`]) and nothing written since, of a pair of
///   [`MEASURED_PAIRS`] (77587), the first valid; the first stopped and this one valid (77583 `Cell` without its WriteText,
///   the position measured by it: the stop leaves it where it was); or
/// - one `WriteTo` of the same kind that stopped, then one `WriteText` of the default encoding (XmlWriteToStreamWriters.al:183,
///   XmlWriteToStreamReceivers.al:194), then this one valid (:185, :196 ` valid=`).
fn measured_history(b: &crate::stream::BlobBuf, now: Written, stops: bool) -> bool {
    let h = &b.line_breaks;
    let since = (b.content_edits, h.default_text_writes());
    let earlier = match (h.xml_write_tos, h.xml_last) {
        (0, _) => true,
        (1, Some(l)) => {
            let nothing_since = since == (l.edits, l.texts)
                && MEASURED_PAIRS.contains(&(written_from(l.kind), now))
                && [(false, false), (false, true), (true, false)].contains(&(l.stopped, stops));
            let text_since = since == (l.edits.wrapping_add(1), l.texts + 1)
                && (l.stopped, stops, l.kind) == (true, false, now as u8);
            nothing_since || text_since
        }
        _ => false,
    };
    (h.out_opens(), h.empty_opens, earlier) == (1, 1, true)
}

/// The [`Written`] a history records as `kind`.
fn written_from(kind: u8) -> Written {
    use Written::*;
    [Element, Document, OtherDocument, Text, Comment, CData, Pi, Attribute]
        .into_iter()
        .find(|w| *w as u8 == kind)
        .unwrap_or(OtherDocument)
}

/// Where one `WriteTo(OutStream)` of an XML node wrote ([`note_write_to`]).
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Placed {
    /// Main's write, or it raised before writing.
    Main,
    /// [`write_at_position`] wrote it.
    AtPosition(Written),
    /// It stopped at a character and [`write_kept`] kept the bytes up to the value.
    Stopped(Written),
}

impl Placed {
    pub(super) fn at_position(h: &Handle) -> Placed {
        Placed::AtPosition(written(h))
    }

    pub(super) fn stopped(h: &Handle) -> Placed {
        Placed::Stopped(written(h))
    }
}

/// Records one `WriteTo(OutStream)` of an XML node into `stream`, whatever it wrote or raised (every caller, after it ran).
pub(super) fn note_write_to(stream: &Value, placed: Placed) {
    if let Ok((b, _)) = crate::stream::out_buf(Some(&mut stream.clone())) {
        let mut buf = b.borrow_mut();
        let edits = buf.content_edits;
        let last = match placed {
            Placed::Main => None,
            Placed::AtPosition(w) => Some((w as u8, false)),
            Placed::Stopped(w) => Some((w as u8, true)),
        };
        buf.line_breaks.note_xml_write_to(last, edits);
    }
}

/// Main appends a document or an element at the stream's position. After a `WriteTo` that wrote at the position
/// ([`Placed::AtPosition`], [`Placed::Stopped`]) that position is the one corpus PR 1867 measured, not main's, and what a
/// later `WriteTo` outside [`measured_history`] does there is not measured: refused.
pub(super) fn refuse_append_after_position_write(stream: &Value) -> Result<(), Signal> {
    let (b, _) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    if b.borrow().line_breaks.xml_at_position {
        return unsupported(
            "WriteTo(OutStream) of a document or element into a stream an earlier WriteTo wrote at its position (not measured)",
        );
    }
    Ok(())
}

/// The places of the value with U+0001 77586 measured after `WriteText('abc')` (`prefix bad`, XmlWriteToStreamReceivers.al:211):
/// a comment, CDATA or processing instruction written on its own (through an XmlNode, :246-:276), a processing instruction in
/// a tree (:355, :369, :383, :399, :406), an attribute of the element written or of the root (:305-:341). The text inside an
/// element (:413) keeps the 1856 path of `write_to.rs` (`Keep::Partial`), which keeps the same bytes.
fn measured_after_text(h: &Handle, place: Place) -> bool {
    match place {
        Place::Alone => matches!(kind(h), "XmlComment" | "XmlCData" | "XmlProcessingInstruction"),
        Place::PiInTree | Place::OwnAttribute => true,
        Place::TextInElement | Place::MarkupInElement | Place::NestedAttribute => false,
    }
}

/// What `WriteTo(OutStream)` without XmlWriteOptions keeps of `h` when the check stopped at `bad`, for the shapes corpus PR 1867
/// measured, the payload U+0001, into an OutStream made without an encoding on an empty Temp Blob: what was written up to the
/// start of the value ([`Unwritable::value_start`]), none of it for an XmlAttribute without a namespace or prefix. The streams:
/// - nothing written (77583, XmlWriteToStreamWriters.al:155-:290; 77586 `Cell` (1), XmlWriteToStreamReceivers.al:186);
/// - one `WriteText('abc')` and nothing else, for the places of [`measured_after_text`] (77586 `prefix bad`);
/// - one valid `WriteTo` of a pair of [`MEASURED_PAIRS`] and nothing since, the value a text inside an element or a node
///   written on its own (77587 `bad second`, XmlWriteToStreamReceivers.al:454).
///
/// The caller writes it with [`write_kept`], then raises the error. `None` for every other shape: the caller's result.
pub(super) fn kept_before_value(
    recv: Receiver,
    h: &Handle,
    stream: &Value,
    bad: &Unwritable,
) -> Result<Option<String>, Signal> {
    let plain_attribute = with(
        h,
        |d| matches!(d, XData::Attribute { prefix, ns, .. } if (prefix.as_str(), ns.as_str()) == ("", "")),
    );
    let (value, place) = match (measured_receiver(recv, h), kind(h), &bad.value_start) {
        (Some(None), "XmlAttribute", _) if plain_attribute => (String::new(), Place::Alone),
        // A document without a declaration of its own (77583 `document`, 77586 `document own attr`, `document pi`).
        (
            Some(None) | Some(Some(false)),
            "XmlElement" | "XmlText" | "XmlComment" | "XmlCData" | "XmlProcessingInstruction" | "XmlDocument",
            Some((value, place)),
        ) => (value.clone(), *place),
        _ => return Ok(None),
    };
    let (b, enc) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    let measured = {
        let buf = b.borrow();
        let tos = buf.line_breaks.xml_write_tos;
        let fresh = (buf.bytes.len(), buf.write_pos, tos) == (0, 0, 0);
        let after_text = tos == 0
            && buf.line_breaks.one_text_write(buf.content_edits)
            && (buf.bytes.len(), buf.write_pos) == (3, 3)
            && measured_after_text(h, place);
        let second = tos == 1 && matches!(place, Place::Alone | Place::TextInElement);
        let history = (fresh || after_text || second) && measured_history(&buf, written(h), true);
        (enc, bad.c, history) == (crate::stream::Encoding::MsDos, '\u{1}', true)
    };
    if !measured {
        return Ok(None);
    }
    assume(Assumption::XmlStreamStates);
    Ok(Some(value))
}

/// Writes `kept`, what [`kept_before_value`] kept (a document's declaration made to say `utf-8` by the caller), at the stream's
/// position: the byte order mark first at position 0; the position stays (XmlWriteToStreamReceivers.al:17-:20). Nothing for
/// an empty `kept` (the XmlAttribute).
pub(super) fn write_kept(stream: &mut Value, kept: &str) -> Result<(), Signal> {
    if kept.is_empty() {
        return Ok(());
    }
    let (b, _) = crate::stream::out_buf(Some(stream))?;
    let pos = b.borrow().write_pos;
    let mut bytes = if pos == 0 { vec![0xEF, 0xBB, 0xBF] } else { Vec::new() };
    bytes.extend_from_slice(kept.as_bytes());
    crate::stream::write_bytes(&b, &bytes);
    b.borrow_mut().write_pos = pos;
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
    if !measured_history(&b.borrow(), written(h), false) {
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

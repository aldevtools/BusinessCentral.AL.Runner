//! Where `WriteTo(OutStream)` without XmlWriteOptions writes and where it leaves the stream, as corpus PR 1867 measured it
//! (assumed `xml-stream-states`, tests/al-language/xml/xml/XmlWriteToStreamWriters.al, codeunits 77584 "XML WriteTo Written
//! Stream" and 77585 "XML WriteTo Encodings", the same values on BC 27.5, 28.5 and 29.0, through every OutStream encoding):
//! - the bytes go to the stream's position, over what is there, in UTF-8 whatever the OutStream's encoding (ISO-8859-1 for a
//!   document that declares it);
//! - a byte order mark comes first only at position 0, never for an XmlAttribute or an ISO-8859-1 document;
//! - the position does not move, so a later WriteText writes over the XML, except: an XmlAttribute moves it past its bytes,
//!   and a document with a declaration of its own moves it past the mark, the declaration and its line end.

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

/// Whether `h` is a receiver 77584/77585 measured: an element (also through an XmlNode), an XmlText (also through an
/// XmlNode), an XmlComment, an XmlCData, an XmlProcessingInstruction, an XmlAttribute, or a document of
/// [`measured_declaration`]. `Some(own_declaration)` for a document.
fn measured_receiver(h: &Handle) -> Option<Option<bool>> {
    match kind(h) {
        "XmlElement" | "XmlText" | "XmlComment" | "XmlCData" | "XmlProcessingInstruction" | "XmlAttribute" => {
            Some(None)
        }
        "XmlDocument" => measured_declaration(h).map(Some),
        _ => None,
    }
}

/// What `WriteTo(OutStream)` without XmlWriteOptions keeps of `h` when the check stopped at `bad`, for the shapes 77583
/// "XML WriteTo Error Stream" measured (XmlWriteToStreamWriters.al:155-:290, the payload U+0001, a `CreateOutStream` without an
/// encoding on an empty Temp Blob): what was written up to the start of the value ([`Unwritable::value_start`]), none of it
/// for an XmlAttribute without a namespace or prefix. [`write_at_position`] writes it (the byte order mark first, none for the
/// attribute; the position does not move), then the error is raised. `None` for every other shape: the caller's result.
pub(super) fn kept_before_value(h: &Handle, stream: &Value, bad: &Unwritable) -> Result<Option<String>, Signal> {
    let (b, enc) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    let fresh = (enc, b.borrow().bytes.len(), b.borrow().write_pos) == (crate::stream::Encoding::MsDos, 0, 0);
    if !(fresh && bad.c == '\u{1}') {
        return Ok(None);
    }
    let plain_attribute = with(
        h,
        |d| matches!(d, XData::Attribute { prefix, ns, .. } if (prefix.as_str(), ns.as_str()) == ("", "")),
    );
    let kept = match measured_receiver(h) {
        Some(None) if plain_attribute => Some(String::new()),
        // A document without a declaration of its own (77583 `document`, `document attr`, `document comment`, `document cdata`).
        Some(None) | Some(Some(false))
            if matches!(
                kind(h),
                "XmlElement" | "XmlText" | "XmlComment" | "XmlCData" | "XmlProcessingInstruction" | "XmlDocument"
            ) =>
        {
            bad.value_start.clone()
        }
        _ => None,
    };
    // Each caller raises for a shape answered here (77583), also for the XmlAttribute that writes nothing.
    if kept.is_some() {
        assume(Assumption::XmlStreamStates);
    }
    Ok(kept)
}

/// Writes `text`, the serialised receiver `h`, as the module header says, and answers true; false (nothing written) for a
/// receiver it does not cover, which keeps main's write. `latin1`: the document declares ISO-8859-1.
pub(super) fn write_at_position(h: &Handle, stream: &mut Value, text: &str, latin1: bool) -> Result<bool, Signal> {
    let Some(own_declaration) = measured_receiver(h) else {
        return Ok(false);
    };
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
    let (b, _) = crate::stream::out_buf(Some(stream))?;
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

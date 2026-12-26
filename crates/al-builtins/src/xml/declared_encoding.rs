//! `XmlDocument.WriteTo` without XmlWriteOptions of a document whose declaration names another encoding than the pinned ones:
//! the bytes in the OutStream, and the character references for what the encoding has no byte for, in the Text too. Assumption
//! `xml-write-declared-encoding` (corpus PR 2447, "XML WriteTo Declared Encodings"). Which documents: `write_to.rs`
//! `outstream_declaration`.

use super::write_to_position::{Receiver, UTF8_MARK};
use super::*;
use crate::assumptions::{Assumption, assume};

/// What the declaration of a document names.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum DeclaredEncoding {
    Utf8,
    /// Little endian, as [`DeclaredEncoding::Utf32`].
    Utf16,
    Utf32,
    Iso8859_1,
    Iso8859_15,
    Windows1252,
    Ascii,
}

/// The bytes ISO-8859-15 has another character for than ISO-8859-1.
const ISO_8859_15: [(u8, char); 8] = [
    (0xA4, '\u{20AC}'),
    (0xA6, '\u{160}'),
    (0xA8, '\u{161}'),
    (0xB4, '\u{17D}'),
    (0xB8, '\u{17E}'),
    (0xBC, '\u{152}'),
    (0xBD, '\u{153}'),
    (0xBE, '\u{178}'),
];

impl DeclaredEncoding {
    /// The encoding `name` stands for, in any case (2447 `utf8 mixed`, `utf16 upper`, `Windows-1252`). `None` for a name 2447
    /// did not write. `nope`, which names no encoding, is written as UTF-16 (2447 `P unknown name`); .NET knows names that are
    /// not in this table, so no other name is taken for an unknown one.
    pub(super) fn named(name: &str) -> Option<DeclaredEncoding> {
        use DeclaredEncoding::*;
        if name == "nope" {
            return Some(Utf16);
        }
        match name.to_ascii_lowercase().as_str() {
            "utf-8" => Some(Utf8),
            "utf-16" => Some(Utf16),
            "utf-32" => Some(Utf32),
            "iso-8859-1" | "latin1" => Some(Iso8859_1),
            "iso-8859-15" => Some(Iso8859_15),
            "windows-1252" => Some(Windows1252),
            "us-ascii" => Some(Ascii),
            _ => None,
        }
    }

    /// Whether 2447 wrote a character the encoding has no byte for (as a reference).
    fn references_measured(self) -> bool {
        matches!(self, DeclaredEncoding::Iso8859_1 | DeclaredEncoding::Ascii)
    }

    /// Whether the encoding can write `c`.
    pub(super) fn holds(self, c: char) -> bool {
        use DeclaredEncoding::*;
        matches!(self, Utf8 | Utf16 | Utf32) || self.byte(c).is_some()
    }

    /// The byte of `c` in an encoding of one byte per character.
    fn byte(self, c: char) -> Option<u8> {
        use DeclaredEncoding::*;
        let same = u8::try_from(u32::from(c)).ok();
        match self {
            Utf8 | Utf16 | Utf32 => None,
            Ascii => same.filter(u8::is_ascii),
            Iso8859_1 => same,
            Iso8859_15 => match ISO_8859_15.iter().find(|(_, own)| *own == c) {
                Some((b, _)) => Some(*b),
                None => same.filter(|b| ISO_8859_15.iter().all(|(own, _)| own != b)),
            },
            Windows1252 => crate::stream::cp1252_byte(c),
        }
    }

    /// The byte order mark a document in this encoding starts with at position 0.
    pub(super) fn mark(self) -> &'static [u8] {
        use DeclaredEncoding::*;
        match self {
            Utf8 => UTF8_MARK,
            Utf16 => &[0xFF, 0xFE],
            Utf32 => &[0xFF, 0xFE, 0, 0],
            Iso8859_1 | Iso8859_15 | Windows1252 | Ascii => &[],
        }
    }

    /// The bytes of `text`; `None` when a character has no byte.
    pub(super) fn encode(self, text: &str) -> Option<Vec<u8>> {
        use DeclaredEncoding::*;
        match self {
            Utf8 => Some(text.as_bytes().to_vec()),
            Utf16 => Some(text.encode_utf16().flat_map(u16::to_le_bytes).collect()),
            Utf32 => Some(text.chars().flat_map(|c| u32::from(c).to_le_bytes()).collect()),
            Iso8859_1 | Iso8859_15 | Windows1252 | Ascii => text.chars().map(|c| self.byte(c)).collect(),
        }
    }
}

/// What the declaration of a document says about its bytes in a stream.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) struct Declared {
    pub(super) enc: DeclaredEncoding,
    /// The declaration names an encoding. Without one the document says `utf-8` in the stream.
    pub(super) named: bool,
    /// Standalone is empty. Not empty: 2447 wrote no character the encoding has no byte for.
    pub(super) plain: bool,
}

impl Declared {
    /// No declaration that names an encoding.
    pub(super) const NONE: Declared = Declared {
        enc: DeclaredEncoding::Utf8,
        named: false,
        plain: true,
    };
}

/// The documents whose bytes in a stream and position after it were measured, by what their declaration says: the root element
/// alone, or after one line feed when read from text, version 1.0, and
/// - no declaration (the root alone, `W_N`), or a read one without an encoding (`W_PN`, `W_LN`);
/// - standalone empty and a name [`DeclaredEncoding::named`] knows, read (`W_P_*`, `W_L_*`) or built in code (`W_X_*`);
/// - standalone `yes`, read with windows-1252 (`W_PY_w1252`) or built with iso-8859-1 (`W_XY_iso1upper`; pinned bytes:
///   DeXmlWriteLeads.al:159).
pub(super) fn measured_declaration(h: &Handle) -> Option<Declared> {
    let kids = children_of(h);
    let shape: Vec<&str> = kids.iter().map(kind).collect();
    let after_line_feed = match shape.as_slice() {
        ["XmlElement"] => false,
        ["XmlText", "XmlElement"] if with(&kids[0], |d| matches!(d, XData::Text(t) if t == "\n")) => true,
        _ => return None,
    };
    let decl = with(h, |d| match d {
        XData::Document { decl, .. } => Some(decl.clone()),
        _ => None,
    })?;
    let Some(decl) = decl else {
        return (!after_line_feed).then_some(Declared::NONE);
    };
    with(&decl, |d| match d {
        XData::Declaration {
            version,
            encoding,
            standalone,
            explicit,
        } if version == "1.0" && !(*explicit && after_line_feed) => {
            if (encoding.as_str(), standalone.as_str(), *explicit) == ("", "", false) {
                return Some(Declared::NONE);
            }
            let enc = DeclaredEncoding::named(encoding)?;
            let plain = match (standalone.as_str(), *explicit, after_line_feed, enc) {
                ("", ..) => true,
                ("yes", false, false, DeclaredEncoding::Windows1252) => false,
                ("yes", true, false, DeclaredEncoding::Iso8859_1) => false,
                _ => return None,
            };
            Some(Declared {
                enc,
                named: true,
                plain,
            })
        }
        _ => None,
    })
}

/// Whether the pinned corpus holds the bytes of `text`, the document `h`, in an OutStream of `stream` that writes first into an
/// empty Blob (tests/al-language/xml/DeXmlWriteLeads.al:145 `WriteToOutStream_EncodingNameCasing`, :159
/// `WriteToOutStream_Iso88591_WindowsAndMSDosStreams`, :171 `WriteToOutStream_LoadedIso88591Document`; the content is U+00E4).
pub(super) fn pinned_bytes(h: &Handle, stream: crate::stream::Encoding, text: &str) -> bool {
    use crate::stream::Encoding::{MsDos, Utf8, Windows};
    let latin1 = text.chars().all(|c| matches!(c, '\0'..='\x7F' | '\u{A0}'..='\u{FF}'));
    let decl = with(h, |d| match d {
        XData::Document { decl, .. } => decl.clone(),
        _ => None,
    });
    latin1
        && decl.is_some_and(|decl| {
            with(&decl, |d| match d {
                XData::Declaration {
                    encoding,
                    standalone,
                    explicit,
                    ..
                } => matches!(
                    (*explicit, encoding.as_str(), standalone.as_str(), stream),
                    (true, "ISO-8859-1" | "UTF-8" | "Windows-1252", "", Utf8)
                        | (true, "ISO-8859-1", "yes", Windows | MsDos)
                        | (false, "ISO-8859-1", "", Windows)
                ),
                _ => false,
            })
        })
}

/// `text`, what `WriteTo` without options gives for `h` called on `recv`, with the characters its declared encoding has no
/// byte for as references where they stand in the text of an element (2447 `P iso-8859-1 non-ascii`, `us-ascii`, `latin1`, the
/// same in the Text and in the stream). Every other text comes back as given: a receiver that is not the document itself, an
/// encoding 2447 wrote no such character for, and one that stands elsewhere (an attribute value, a comment, CDATA, a name) or
/// is above U+FFFF.
pub(super) fn with_references(recv: Receiver, h: &Handle, text: String) -> Result<String, Signal> {
    if (recv, kind(h)) != (Receiver::Own, "XmlDocument") {
        return Ok(text);
    }
    let enc = match outstream_declaration(h, None) {
        Some(OutDecl::Declared(d)) if d.plain => d.enc,
        Some(OutDecl::Latin1) => DeclaredEncoding::Iso8859_1,
        _ => return Ok(text),
    };
    let held = |s: &str| s.chars().all(|c| enc.holds(c));
    if !enc.references_measured() || held(&text) {
        return Ok(text);
    }
    let written = serialize_for(h, enc)?;
    if !held(&written) {
        return Ok(text);
    }
    assume(Assumption::XmlWriteDeclaredEncoding);
    Ok(written)
}

#[cfg(test)]
mod tests {
    use super::DeclaredEncoding as E;

    #[test]
    fn a_character_without_a_byte_has_no_encoded_text() {
        assert_eq!(E::Iso8859_1.encode("\u{E4}\u{20AC}"), None);
        assert_eq!(E::Ascii.encode("\u{E4}"), None);
        // 0xA4 is U+20AC in ISO-8859-15, so U+00A4 has no byte.
        assert_eq!(E::Iso8859_15.encode("\u{A4}"), None);
        assert_eq!(E::Iso8859_15.encode("\u{E4}\u{20AC}"), Some(vec![0xE4, 0xA4]));
        // 0x80 is U+20AC in Windows-1252.
        assert_eq!(E::Windows1252.encode("\u{80}"), None);
        assert_eq!(E::Windows1252.encode("\u{E4}\u{20AC}"), Some(vec![0xE4, 0x80]));
    }

    #[test]
    fn names_that_are_not_measured_name_no_encoding() {
        assert_eq!(E::named("nope"), Some(E::Utf16));
        assert_eq!(E::named("LATIN1"), Some(E::Iso8859_1));
        for name in ["", "Nope", "utf8", "windows-1250", "utf-16BE", "x-unknown"] {
            assert_eq!(E::named(name), None, "{name}");
        }
    }
}

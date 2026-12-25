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

    /// The bytes of `text` behind the encoding's byte order mark; `None` when a character has no byte.
    fn encode(self, text: &str) -> Option<Vec<u8>> {
        use DeclaredEncoding::*;
        match self {
            Utf8 => Some([UTF8_MARK, text.as_bytes()].concat()),
            // U+FEFF is the mark.
            Utf16 => Some(utf16_with_mark(text)),
            Utf32 => Some(
                std::iter::once('\u{FEFF}')
                    .chain(text.chars())
                    .flat_map(|c| u32::from(c).to_le_bytes())
                    .collect(),
            ),
            Iso8859_1 | Iso8859_15 | Windows1252 | Ascii => text.chars().map(|c| self.byte(c)).collect(),
        }
    }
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
        Some(OutDecl::Declared { enc, .. }) => enc,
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

/// Writes `text` in `enc` into `stream`, whose Blob is empty. False, and nothing written, when it holds bytes or `enc` has no
/// byte for a character. Where the next write goes was not measured: only an OutStream opened later writes there again
/// (`stream_line_breaks` `xml_next_write_unmeasured`).
pub(super) fn write_declared(stream: &mut Value, enc: DeclaredEncoding, text: &str) -> Result<bool, Signal> {
    let (b, _) = crate::stream::out_buf(Some(stream))?;
    if (b.borrow().bytes.len(), b.borrow().write_pos) != (0, 0) {
        return Ok(false);
    }
    let Some(bytes) = enc.encode(text) else {
        return Ok(false);
    };
    assume(Assumption::XmlWriteDeclaredEncoding);
    crate::stream::write_raw_bytes(stream, &bytes)?;
    let mut buf = b.borrow_mut();
    let edits = buf.content_edits;
    buf.line_breaks.note_xml_write_to(None, false, None);
    buf.line_breaks.xml_next_write_unmeasured = Some(edits);
    Ok(true)
}

/// `text` as little endian UTF-16 behind its byte order mark.
pub(super) fn utf16_with_mark(text: &str) -> Vec<u8> {
    // U+FEFF is the mark.
    std::iter::once(0xFEFF)
        .chain(text.encode_utf16())
        .flat_map(u16::to_le_bytes)
        .collect()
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
    fn a_later_write_through_an_earlier_outstream_is_refused() {
        let mut history = crate::stream_line_breaks::LineBreakHistory::cleared(0);
        history.xml_next_write_unmeasured = Some(3);
        for opened in [None, Some(2), Some(3)] {
            assert!(history.refuse_unmeasured_next_write(opened).is_err(), "{opened:?}");
        }
        assert!(history.refuse_unmeasured_next_write(Some(4)).is_ok());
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

//! A JSON string literal as `ReadFrom` reads it: either quote, the escapes, and the characters of the text as UTF-16 units.

use super::{PResult, ParseError, Parser, Reader};

/// Where a string literal stands: the raw control characters were measured apart for a key, a member value, an array
/// element and a string that is the whole text.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum StringAt {
    Key,
    Member,
    Element,
    Root,
}

/// In which texts a raw control character of a string reads.
enum Kept {
    InAnyText,
    /// Only in a text that is one JSON document from end to end, as every text of the probe (`parse_at` refuses the others).
    InWholeDocument,
    /// A zero byte where a clean corpus case pins it in a whole document; `parse_at` counts it.
    PinnedZero,
    /// Kept only because the stream holds a zero byte.
    ForZeroStream,
}

/// The refusal of a raw control character where the corpus does not measure one.
pub(super) const RAW_CONTROL: &str =
    "a raw control character inside a JSON string where it was not measured (not pinned)";

impl Parser<'_> {
    fn hex4(&mut self) -> PResult<u16> {
        let h = self.s.get(self.i..self.i + 4).ok_or(ParseError::Invalid)?;
        let h = std::str::from_utf8(h).map_err(|_| ParseError::Invalid)?;
        let v = u16::from_str_radix(h, 16).map_err(|_| ParseError::Invalid)?;
        self.i += 4;
        Ok(v)
    }

    /// Whether, and in which texts, `ReadFrom` keeps the raw control character `b` as part of a string at the place the parser stands
    /// (al-runner issue 7812). corpus:"LT JsT ReadFrom" pins, from a Text, codes 1, 8, 9, 10, 12, 13, 27 and 31 in double
    /// quotes (ObjectReadFromRawControlInString .. ValueReadFromRawControlInString) and TAB in a key and in single quotes
    /// (ReadFromRawControlOtherPlaces). corpus:"LT JsT ReadFrom CtlChars" pins every code in the places of the table:
    /// - from a Text, codes 1 to 31 (a Text cannot hold code 0, Text_CharCodeZero_WhatTextKeeps): the values of the root
    ///   in either quote (`*_ReadFromText_DoubleQuotedValue_*`, `*_SingleQuotedValue_*`), a key of the root object in
    ///   double quotes (`*_DoubleQuotedKey_*`), and for a JsonObject a deeper member value or element in double quotes
    ///   (Object_ReadFromText_NestedMemberValue_Codes1To31, Object_ReadFromText_NestedArrayElement_Codes1To31);
    /// - from an InStream, codes 0 to 31: the values of the root in double quotes (`*_ReadFromStream_DoubleQuotedValue_*`).
    ///
    /// `depth` is 1 for the whole text and a key of the root object, 2 for a member value or element of the root.
    fn keeps_raw_control(&self, b: u8, quote: u8, at: StringAt) -> Option<Kept> {
        use super::ReadInto::{Array, Object, Token, Value};
        use Reader::{ReadFromStream, ReadFromText};
        use StringAt::{Element, Key, Member, Root};
        let first_probe = self.reader == ReadFromText
            && if at == Key || quote == b'\'' {
                b == 9
            } else {
                matches!(b, 1 | 8 | 9 | 10 | 12 | 13 | 27 | 31)
            };
        // The nested cells hold an array only as a member value (`{"e":{"s":[{"f":["x?y"]}]}}`).
        let nested = self.depth > 2 && self.arrays_outside_members == 0;
        if first_probe {
            return Some(Kept::InAnyText);
        }
        match (self.reader, self.into, at, self.depth, quote, b) {
            (ReadFromStream, Some(Object | Token), Member, 2, b'"', 0)
            | (ReadFromStream, Some(Array), Element, 2, b'"', 0)
            | (ReadFromStream, Some(Value), Root, 1, b'"', 0) => Some(Kept::PinnedZero),
            (ReadFromText, Some(Object | Token), Member, 2, b'"' | b'\'', 1..=0x1f)
            | (ReadFromText, Some(Object | Token), Key, 1, b'"', 1..=0x1f)
            | (ReadFromText, Some(Array), Element, 2, b'"' | b'\'', 1..=0x1f)
            | (ReadFromText, Some(Value), Root, 1, b'"' | b'\'', 1..=0x1f)
            | (ReadFromStream, Some(Object | Token), Member, 2, b'"', 1..=0x1f)
            | (ReadFromStream, Some(Array), Element, 2, b'"', 1..=0x1f)
            | (ReadFromStream, Some(Value), Root, 1, b'"', 1..=0x1f) => Some(Kept::InAnyText),
            // Every other string of a stream with a zero byte keeps every control character too, in either quote
            // (`Assumption::JsonStreamZeroByte`).
            (ReadFromStream, Some(_), _, _, _, 0..=0x1f) if self.zero_stream => Some(Kept::ForZeroStream),
            (ReadFromText, Some(Object), Member | Element, _, b'"', 1..=0x1f) if nested => Some(Kept::InWholeDocument),
            _ => None,
        }
    }

    pub(super) fn string(&mut self, at: StringAt) -> PResult<String> {
        // Either quote opens a string and the same one closes it (`{'a':1}`, `single_quotes`).
        let quote = self.s[self.i];
        self.i += 1;
        let mut units: Vec<u16> = Vec::new();
        loop {
            let b = *self.s.get(self.i).ok_or(ParseError::Invalid)?;
            match b {
                q if q == quote => {
                    self.i += 1;
                    break;
                }
                b'\\' => {
                    self.i += 1;
                    let e = *self.s.get(self.i).ok_or(ParseError::Invalid)?;
                    self.i += 1;
                    let c = match e {
                        b'"' => '"' as u16,
                        b'\'' => '\'' as u16,
                        b'\\' => '\\' as u16,
                        b'/' => '/' as u16,
                        b'b' => 8,
                        b'f' => 12,
                        b'n' => 10,
                        b'r' => 13,
                        b't' => 9,
                        b'u' => self.hex4()?,
                        _ => return Err(ParseError::Invalid),
                    };
                    units.push(c);
                }
                0..=0x1f => {
                    let kept = self
                        .keeps_raw_control(b, quote, at)
                        .ok_or(ParseError::Unsupported(RAW_CONTROL))?;
                    self.whole_document_only |= matches!(kept, Kept::InWholeDocument);
                    self.zeros_pinned += usize::from(matches!(kept, Kept::PinnedZero));
                    self.zero_form |= matches!(kept, Kept::ForZeroStream);
                    units.push(u16::from(b));
                    self.i += 1;
                }
                _ => {
                    // A UTF-8 sequence copied through as UTF-16.
                    let len = match b {
                        0..=0x7f => 1,
                        0xc0..=0xdf => 2,
                        0xe0..=0xef => 3,
                        _ => 4,
                    };
                    let seq = self.s.get(self.i..self.i + len).ok_or(ParseError::Invalid)?;
                    let ch = std::str::from_utf8(seq)
                        .map_err(|_| ParseError::Invalid)?
                        .chars()
                        .next()
                        .ok_or(ParseError::Invalid)?;
                    let mut buf = [0u16; 2];
                    units.extend_from_slice(ch.encode_utf16(&mut buf));
                    self.i += len;
                }
            }
        }
        // `"\uD800"` alone is half of a surrogate pair. Real BC keeps it; this runtime cannot hold it until ADR-068 is
        // built, and U+FFFD would be a guessed value (hard rule 4).
        String::from_utf16(&units).map_err(|_| {
            ParseError::Unsupported("a JSON \\u escape that ends up with half of a surrogate pair (not pinned)")
        })
    }
}

#[cfg(test)]
mod tests {
    use super::super::{ReadInto, Reader, parse, parse_by, parse_read_from};
    use crate::assumptions::{Assumption, clear_hits, take_hits};
    use crate::native::Signal;

    fn kept(text: &str, reader: Reader, into: ReadInto) -> bool {
        matches!(parse_by(text, reader, Some(into)), Ok(Some(_)))
    }

    fn refused(text: &str, reader: Reader, into: ReadInto) -> bool {
        matches!(&parse_by(text, reader, Some(into)), Err(Signal::Unsupported(w)) if w.contains("raw control character"))
    }

    /// The raw control characters read as part of the string in exactly the places the corpus pins; every other place,
    /// code 0 in a Text and the readers other than ReadFrom are refused, not read as false.
    #[test]
    fn a_raw_control_character_reads_only_where_measured() {
        for c in [1u8, 8, 9, 10, 12, 13, 27, 31] {
            let text = format!("{{\"a\":\"x{}y\"}}", c as char);
            assert!(matches!(parse_read_from(&text, Some("object")), Ok(Some(_))), "{c}");
            // Only ReadFrom was measured.
            assert!(matches!(parse(&text), Err(Signal::Unsupported(_))), "{c}");
        }
        use ReadInto::{Array, Object, Token, Value};
        use Reader::{ReadFromStream as S, ReadFromText as T};
        for c in [2u8, 7, 11, 14, 21, 26, 30] {
            let c = c as char;
            for (text, reader, into) in [
                (format!("{{\"a\":\"x{c}y\"}}"), T, Object),
                (format!("{{\"a\":\"x{c}y\"}}"), T, Token),
                (format!("[\"x{c}y\"]"), T, Array),
                (format!("\"x{c}y\""), T, Value),
                (format!("{{\"k{c}z\":\"v\"}}"), T, Object),
                (format!("{{\"k{c}z\":\"v\"}}"), T, Token),
                (format!("{{'a':'x{c}y'}}"), T, Object),
                (format!("{{'a':'x{c}y'}}"), T, Token),
                (format!("['x{c}y']"), T, Array),
                (format!("'x{c}y'"), T, Value),
                (format!("{{\"a\":\"x{c}y\"}}"), S, Object),
                (format!("{{\"a\":\"x{c}y\"}}"), S, Token),
                (format!("[\"x{c}y\"]"), S, Array),
                (format!("\"x{c}y\""), S, Value),
                // Deeper than the root's own values: a JsonObject reading a Text only.
                (format!("{{\"o\":{{\"a\":\"x{c}y\"}}}}"), T, Object),
                (format!("{{\"a\":[\"x{c}y\"]}}"), T, Object),
                (format!("{{\"e\":{{\"s\":[{{\"f\":[\"x{c}y\"]}}]}}}}"), T, Object),
                (format!("{{\"n\":[[1]],\"a\":[\"x{c}y\"]}}"), T, Object),
            ] {
                assert!(kept(&text, reader, into), "{text:?} {reader:?} {into:?}");
                assert!(matches!(parse(&text), Err(Signal::Unsupported(_))), "{text:?}");
            }
            // Places the probe did not measure.
            for (text, reader, into) in [
                (format!("{{'k{c}z':'v'}}"), T, Object),
                (format!("[{{\"k{c}z\":1}}]"), T, Array),
                (format!("{{\"o\":{{\"k{c}z\":1}}}}"), T, Token),
                (format!("{{\"o\":{{\"k{c}z\":1}}}}"), T, Object),
                (format!("{{\"o\":{{\"a\":\"x{c}y\"}}}}"), T, Token),
                (format!("{{\"a\":[\"x{c}y\"]}}"), T, Token),
                (format!("{{\"o\":{{'a':'x{c}y'}}}}"), T, Object),
                (format!("{{\"a\":[[\"x{c}y\"]]}}"), T, Object),
                (format!("{{\"a\":[[{{\"b\":\"x{c}y\"}}]]}}"), T, Object),
                (format!("[{{\"a\":\"x{c}y\"}}]"), T, Object),
                (format!("[{{\"a\":\"x{c}y\"}}]"), T, Array),
                (format!("{{\"o\":{{\"a\":\"x{c}y\"}}}}"), S, Object),
                (format!("[[\"x{c}y\"]]"), S, Array),
                (format!("[\"x{c}y\"]"), T, Token),
                (format!("\"x{c}y\""), T, Token),
                (format!("{{\"a\":\"x{c}y\"}}"), T, Array),
                (format!("{{\"k{c}z\":\"v\"}}"), S, Object),
                (format!("{{'a':'x{c}y'}}"), S, Object),
            ] {
                assert!(refused(&text, reader, into), "{text:?} {reader:?} {into:?}");
            }
        }
        // Code 0: a Text cannot hold it in BC (corpus:"LT JsT ReadFrom CtlChars"/Text_CharCodeZero_WhatTextKeeps).
        assert!(refused("{\"a\":\"x\u{0}y\"}", T, Object));
        // Between tokens a form feed is a blank and character 1 is not JSON (corpus:"LT JsT ReadFrom" ReadFromRawControlOtherPlaces).
        assert!(matches!(
            parse_read_from("{\"a\":\u{c}\"v\"}", Some("object")),
            Ok(Some(_))
        ));
        assert!(matches!(
            parse_read_from("{\"a\":\u{1}\"v\"}", Some("object")),
            Ok(None)
        ));
    }

    /// A zero byte of a stream is a blank between tokens and a character of a string in either quote, at any place
    /// (`Assumption::JsonStreamZeroByte`); each text here is a cell BC 28 read so.
    #[test]
    fn a_zero_byte_of_a_stream_is_a_blank_or_a_string_character() {
        use ReadInto::{Array, Object, Token, Value};
        use Reader::ReadFromStream as S;
        for (text, into) in [
            ("{\"a\":\"x\0y\"}", Object),
            ("{\"a\":\"x\0y\"}", Token),
            ("[\"x\0y\"]", Array),
            ("\"x\0y\"", Value),
            ("\"x\0y\"", Token),
            ("[\u{0}1\0]\0", Array),
            ("\0[\u{0}1\0]", Array),
            ("[1]\0", Array),
            ("{\0\"a\":1}", Object),
            ("{\"a\":\"x\0y\"}\0", Object),
            ("{\"a\":\"x\0y\",/*\0*/\"b\":1}", Object),
            ("\"\0x\0\"\0", Value),
            ("{\"k\0z\":1}", Object),
            ("{\"o\":{\"a\":\"x\0y\"}}", Object),
            ("{\"a\":\"x\0y\"} more", Object),
            ("{\"a\":\"x\0y\"} more", Token),
            ("[\"x\0y\"] more", Array),
            ("\"x\0y\" more", Value),
            ("{\"a\":\"x\0y\"}\r\n", Object),
            ("{'a':'x\0y'}", Object),
            ("{'k\0z':1}", Object),
            ("['x\0y']", Array),
            ("'x\0y'", Value),
            ("{\"o\":{\"a\":\"x\n\0y\"}}", Object),
            ("{\"k\u{1}\0z\":1}", Object),
            ("{'a':'x\u{1f}\0y'}", Object),
            ("{a\0:1}", Object),
            ("{\0a:1}", Token),
            ("{\"o\":{a\0:1}}", Object),
        ] {
            assert!(kept(text, S, into), "{text:?} {into:?}");
        }
        for (text, into) in [
            ("{\"a\":\"x\0y\"", Object),
            ("{\"a\":\"x\0y\"", Token),
            ("[\"x\0y\"", Array),
            ("\"x\0y", Value),
            ("{\"a\":\"x\0y\",\"b\" 1}", Object),
            ("[\"x\0y\" 1]", Array),
            ("{/\0**/\"a\":1}", Object),
            ("{a\0b:1}", Object),
            ("{,\"a\":1}\0", Object),
        ] {
            assert!(matches!(parse_by(text, S, Some(into)), Ok(None)), "{text:?} {into:?}");
        }
    }

    /// The shapes a stream with a zero byte takes. A stream without one is read by the other rule: `{"a":.5}` and `[,1]` read
    /// there too (corpus PR 2797, AyJsonReadFromTolerant.al `o-leading-point`; `Assumption::JsonReadFromAlike`).
    #[test]
    fn a_stream_with_a_zero_byte_takes_the_shapes_bc_read_from_one() {
        use ReadInto::{Array, Object, Token, Value};
        use Reader::ReadFromStream as S;
        for (text, into) in [
            ("{\"a\":1.\0}", Object),
            ("{\"a\":.5}\0", Object),
            ("[5.]\0", Array),
            ("0x10\0", Value),
            ("{\"a\":-Infinity}\0", Token),
            ("[undefined]\0", Array),
            ("undefined\0", Value),
            ("{\"o\":{\"a\":[.5]}}\0", Object),
            ("[,1]\0", Token),
            ("{\"a\":[,1]}\0", Object),
            (",1\0", Value),
            (",1\0", Token),
            (",1\0", Object),
            ("\0,1", Array),
            ("{\"a\":Infinity}\0", Object),
            ("-.5\0", Value),
            ("[-5.]\0", Array),
        ] {
            assert!(
                matches!(parse_by(text, S, Some(into)), Ok(Some(_))),
                "{text:?} {into:?}"
            );
        }
        for (text, into) in [("{\"a\":.5}", Object), ("[,1]", Token)] {
            clear_hits();
            assert!(kept(text, S, into), "{text:?}");
            assert_eq!(take_hits(), [Assumption::JsonReadFromAlike], "{text:?}");
        }
        for text in ["-0x10\0", "+1\0", "[-0x10]\0"] {
            assert!(matches!(parse_by(text, S, Some(Value)), Ok(None)), "{text:?}");
        }
        assert!(matches!(
            parse_by("[new Date(1)]\0", S, Some(Array)),
            Err(Signal::Unsupported(_))
        ));
    }

    /// What `ReadFrom` takes from a text without a zero byte was not measured in a stream with one: that stream keeps the
    /// answer of its own rule, and `Assumption::JsonReadFromAlike` marks none of its reads.
    #[test]
    fn a_stream_with_a_zero_byte_takes_no_shape_of_the_other_texts() {
        use Reader::ReadFromStream as S;
        let read = |text: &str| {
            clear_hits();
            let answer = parse_by(text, S, Some(ReadInto::Object));
            (answer, take_hits().contains(&Assumption::JsonReadFromAlike))
        };
        for text in [
            "{\"a\":1,\"a\":2}",
            "{\"a\":1,\"b\":2,\"a\":3}",
            "{\"a\":-01.5}",
            "{\"a\":-01e2}",
            "{\"a\":-1e400}",
            "{\"a\":0xffffffffffffffff}",
        ] {
            assert!(matches!(read(text), (Ok(Some(_)), true)), "{text:?}");
            let zero = format!("{text}\0");
            assert!(matches!(read(&zero), (Err(Signal::Unsupported(_)), false)), "{text:?}");
        }
        for text in ["{\"a\":5.e1}", "{\u{a0}\"a\":1}", "{1a:1}", "{a$:1}", "{\"a\":0X10}"] {
            assert!(matches!(read(text), (Ok(Some(_)), true)), "{text:?}");
            assert!(matches!(read(&format!("{text}\0")), (Ok(None), false)), "{text:?}");
        }
        for (text, written) in [("{\"a\":010}", "{\"a\":8}"), ("{\"a\":010}\0", "{\"a\":10}")] {
            let mut out = String::new();
            super::super::write(&read(text).0.unwrap().unwrap(), &mut out).unwrap();
            assert_eq!(out, written, "{text:?}");
        }
    }

    /// What only a stream with a zero byte takes carries the assumption, also where every zero byte of the text stands in a
    /// pinned string; a text that reads so without it stays a clean read.
    #[test]
    fn a_form_only_a_zero_byte_stream_takes_is_flagged() {
        use ReadInto::{Array, Object};
        use Reader::ReadFromStream as S;
        let flagged = |text: &str, into| {
            clear_hits();
            assert!(kept(text, S, into), "{text:?}");
            take_hits().contains(&Assumption::JsonStreamZeroByte)
        };
        for tail in [
            ".5",
            "5.",
            "-.5",
            "0x10",
            "Infinity",
            "-Infinity",
            "undefined",
            "[,1]",
            "{\"c\":\"u\tv\"}",
            "{\"c\":'u\u{1}v'}",
            "{\"k\tz\":1}",
            "'u\tv'",
        ] {
            let text = format!("{{\"a\":\"x\0y\",\"b\":{tail}}}");
            assert!(flagged(&text, Object), "{text:?}");
        }
        for tail in [".5", ",1", "[\"u\tv\"]", "'u\tv'"] {
            let text = format!("[\"x\0y\",{tail}]");
            assert!(flagged(&text, Array), "{text:?}");
        }
        assert!(flagged("{\"a\":\"x\0y\",\"k\tz\":1}", Object));
        for tail in ["1.5", "\"u\tv\"", "[1]"] {
            let text = format!("{{\"a\":\"x\0y\",\"b\":{tail}}}");
            assert!(!flagged(&text, Object), "{text:?}");
        }
    }

    /// A code read only deeper than the root's own values is measured in a text that is one JSON document from end to end.
    /// The codes `main` read there before keep their answer for every text.
    #[test]
    fn a_nested_raw_control_character_reads_only_in_a_whole_document() {
        use ReadInto::Object;
        use Reader::ReadFromText as T;
        for tail in ["}", " more", "}} more", ",\"b\" 1}}"] {
            let text = |c: char| format!("{{\"o\":{{\"a\":\"x{c}y\"{tail}");
            assert!(refused(&text('\u{15}'), T, Object), "{tail:?}");
            assert!(parse_by(&text('\t'), T, Some(Object)).is_ok(), "{tail:?}");
        }
        assert!(kept("{\"o\":{\"a\":\"x\u{15}y\"}}\r\n", T, Object));
        // A value of the root answered for every text before: false for one that is not JSON.
        assert!(matches!(parse_by("{\"a\":\"x\u{15}y\"", T, Some(Object)), Ok(None)));
    }
}

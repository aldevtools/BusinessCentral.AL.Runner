//! The bookmark of a record's primary key: the `bookmark=` part of `GetUrl` (escaped there) and `Format(RecordId, 0, 10)`
//! (unescaped), read back by `Evaluate(RecordId, Text, 10)`. The text is `<size>;<base64>`: the table number (4 bytes, little
//! endian), then per key field a Code as `02 7b <marker>` and its UTF-16 characters ended by two zero bytes, an Enum or Option
//! as `00 8b` and its number, an Integer as `00 87` and its number, a Guid (GetUrl only) as `00 91` and its 16 bytes; zero bytes at the end are dropped. `<size>` counts 6, then
//! 5 plus 2 per character for a Code, 6 for a number and 18 for a Guid.

use crate::value::{RtType, Value};

/// The key shapes whose bookmark GetUrl pins: one Code[10], Code[20] or Code[50] field, one Integer field, a Code[20] and an
/// Integer field, two Code[20] fields (corpus:"LT T GetUrl Tests"/GetUrl_Web_BookmarkOfCodeKeys GetUrl_Web_BookmarkOfCodeKeys), an Enum or
/// Option field and a Code[20] field (corpus:"LT SC GetUrl Enum Key"), or one Enum field.
pub fn url_shape_pinned(shape: &[&RtType]) -> bool {
    matches!(
        shape,
        [RtType::Code(Some(10 | 20 | 50))]
            | [RtType::Integer]
            | [RtType::Code(Some(20)), RtType::Integer]
            | [RtType::Code(Some(20)), RtType::Code(Some(20))]
            | [RtType::Enum(_) | RtType::Option(_), RtType::Code(Some(20))]
            | [RtType::Enum(_)]
    )
}

/// The keys whose bookmark GetUrl writes: every key field is a Code, an Integer, an Enum, an Option or a Guid. Each field is one
/// transfer, written the same way next to any other (corpus PR 2365, `GetUrlGuidCodeValues.al`: a Guid and a Code of length
/// 10, 20, 50 or 250 in both orders; corpus PR 2098, `GetUrlGuidKeyBookmark.al`: a Guid alone and with a Code; the keys of
/// [`url_shape_pinned`] by main's pins; assumption `geturl-guid-key-bookmark`). A key that is not [`url_shape_pinned`] is a
/// flagged pass. Not part of `url_shape_pinned`, so `Format(RecordId)` does not take it.
pub fn url_key_served(shape: &[&RtType]) -> bool {
    // A key of one Option field keeps main's refusal (hostvalues test `geturl_bookmarks_a_digit_code_key_and_an_enum_only_key`: no cell has one).
    !shape.is_empty()
        && !matches!(shape, [RtType::Option(_)])
        && shape.iter().all(|t| {
            matches!(
                t,
                RtType::Code(_) | RtType::Integer | RtType::Enum(_) | RtType::Option(_) | RtType::Guid
            )
        })
}

/// The marker byte of a Code value of a key of `shape`, which depends on the value only: the empty Code 0x00 (alone, in a key of two fields with a Code, an
/// Enum, an Option or a Guid, or next to a Guid), any other Code 0xff unless it starts with a digit. A Code that starts with a digit:
/// the digit count for digits only, 0xff for digits and letters (a key of one Code[20] field: also for other characters), as
/// main pins them (corpus:"LT Y6 GetUrl Digit Code", corpus:"LT SC GetUrl Enum Key"); next to a Guid no digit-first Code is
/// measured (GetUrlGuidCodeValues.al has none), it refuses.
fn code_marker(s: &str, shape: &[&RtType]) -> Result<u8, String> {
    let one_code20 = matches!(shape, [RtType::Code(Some(20))]);
    let has_guid = shape.iter().any(|t| matches!(t, RtType::Guid));
    let with_marker = shape
        .iter()
        .filter(|t| matches!(t, RtType::Code(_) | RtType::Enum(_) | RtType::Option(_) | RtType::Guid))
        .count();
    if s.is_empty() {
        // An empty Code after an Enum or Option field is pinned (corpus:"LT SC GetUrl Enum Key"/EnumAndCodeKey_OwnTable,
        // corpus:"LT SC GetUrl Enum Key"/PurchaseHeader_DocumentTypeAndNo), next to a Code (corpus:"LT T GetUrl Tests"/GetUrl_Web_BookmarkOfCodeKeys
        // `two second empty`, `two first empty`) and next to a Guid (corpus PR 2098, GuidAndCode `blank`).
        return if shape.len() == 1 || with_marker >= 2 && (shape.len() == 2 || has_guid) {
            Ok(0x00)
        } else {
            Err("GetUrl bookmark of an empty Code in a key that is no two fields of a Code, Enum, Option or Guid (not pinned)".into())
        };
    }
    if !s.starts_with(|c: char| c.is_ascii_digit()) {
        return Ok(0xff);
    }
    let digits = s.bytes().all(|b| b.is_ascii_digit());
    // A digit count above 254 does not fit the marker byte.
    if has_guid || (digits && s.len() > 254) {
        return Err("GetUrl bookmark of a Code that starts with a digit next to a Guid (not measured)".into());
    }
    if digits {
        // `1` 0x01, `007` 0x03, 20 digits 0x14 (corpus:"LT Y6 GetUrl Digit Code"/CodeKey_AllDigits_Lengths); `106001` 0x06, `1234567`
        // 0x07 (corpus:"LT SC GetUrl Enum Key"/PurchaseHeader_DocumentTypeAndNo, GetUrl_PurchaseHeader_SevenDigits_UsesCompositeBookmark).
        Ok(s.len() as u8)
    } else if one_code20 || s.bytes().all(|b| b.is_ascii_alphanumeric()) {
        // `1A`, `12345A`, `1-2`, `1 2` in a key of one Code[20] field (corpus:"LT Y6 GetUrl Digit Code"/CodeKey_DigitsThenLetters);
        // digits and letters `1A`, `1A2` in a composite key (corpus:"LT SC GetUrl Enum Key"/EnumAndCodeKey_OwnTable_NumericAndMixedCodes).
        Ok(0xff)
    } else {
        Err("GetUrl bookmark of a Code that starts with a digit followed by another character in a composite key (not pinned)".into())
    }
}

/// The key shapes `Format(RecordId, 0, 10)` and `Evaluate(RecordId, Text, 10)` take: those of GetUrl (the text is the same,
/// corpus:"LT Y49 RecordId Format10"/RecIdFormat10_Shapes `A-1` and `A-1 url`) and an Option, a Code[20] and an
/// Integer field (corpus:"LT Y49 RecordId Format10"/RecIdFormat10_Shapes `B line`).
pub fn record_id_shape_pinned(shape: &[&RtType]) -> bool {
    url_shape_pinned(shape) || matches!(shape, [RtType::Option(_), RtType::Code(Some(20)), RtType::Integer])
}

/// Which characters of a Code value [`encode`] writes: `Any` for GetUrl (every character is two UTF-16 little endian bytes,
/// taken after the upper-case conversion of the Code field: `Ä`, `Ā`, `ÿ`, `€`, `Ω` and a surrogate pair next to a Guid and in
/// a key of one Code[20] field, corpus PR 2365 probe cells M2, `GetUrlMissingIdsAndStates.al` of the probe branch, local corpus
/// commit d65e697d0; assumption `geturl-guid-key-bookmark`), `Ascii` for `Format(RecordId)`, which no cell measures with another one.
#[derive(Clone, Copy, PartialEq, Eq)]
pub enum CodeChars {
    Any,
    Ascii,
}

/// Whether a key value is a Code with a character that is not ASCII, which no pinned key of main holds ([`CodeChars::Any`]).
pub fn has_non_ascii_code(values: &[&Value]) -> bool {
    values
        .iter()
        .any(|v| matches!(v, Value::Code(c) if !c.as_str().is_ascii()))
}

/// The size and the bytes (zero bytes at the end dropped) of the bookmark of table `table_id` with the key `values` of the
/// types `shape` (see [`url_key_served`]); `Err` names a key value whose form is not pinned.
pub fn encode(
    table_id: u32,
    shape: &[&RtType],
    values: &[&Value],
    code_chars: CodeChars,
) -> Result<(usize, Vec<u8>), String> {
    let mut data: Vec<u8> = table_id.to_le_bytes().to_vec();
    let mut size = 6usize;
    for v in values {
        match v {
            Value::Code(c) => {
                // A Code holds no leading or trailing space (` A` and `A ` give the bookmark of `A`, corpus PR 2365, GetUrlGuidCodeValues.al).
                let s = c.as_str().trim_matches(' ');
                if code_chars == CodeChars::Ascii && !s.is_ascii() {
                    return Err("a bookmark of a Code value with a non-ASCII character (not pinned)".into());
                }
                // A non-empty Code is marked 0xff, an empty one 0x00 (corpus:"LT T GetUrl Tests"/GetUrl_Web_BookmarkOfCodeKeys `two second empty`,
                // `two first empty`); a Code that starts with a digit: see `code_marker`.
                let marker = code_marker(s, shape)?;
                data.extend_from_slice(&[0x02, 0x7b, marker]);
                // UTF-16 characters, two bytes each (an umlaut is one character, `Ä1` is `c4 00 31 00`, corpus PR 2365).
                let units: Vec<u16> = s.encode_utf16().collect();
                for u in &units {
                    data.extend_from_slice(&u.to_le_bytes());
                }
                data.extend_from_slice(&[0, 0]);
                size += 5 + 2 * units.len();
            }
            // An Enum field is marked 0x8b and carries the value's number, an Option field its ordinal
            // (corpus:"LT SC GetUrl Enum Key"/EnumAndCodeKey_OwnTable `fifth A1` = 5, corpus:"LT SC GetUrl Enum Key"/OptionAndCodeKey_OwnTable `fifth A1` = 2). An Enum as the only key field: its
            // zero bytes at the end are dropped like any (`pWQBAACL` for 0, `...AQ==` for 1; corpus:"LT Y6 GetUrl Digit Code"/EnumOnlyKey,
            // corpus master).
            Value::Enum(_, n) | Value::Option(n, _) => {
                data.extend_from_slice(&[0x00, 0x8b]);
                data.extend_from_slice(&n.to_le_bytes());
                size += 6;
            }
            // A Guid is marked 0x91 and carries its 16 bytes in .NET order, the first three groups little endian
            // (corpus PR 2098, GetUrlGuidKeyBookmark.al GuidValues: `{01020304-0506-0708-090A-0B0C0D0E0F10}` gives
            // `BAMCAQYFCAcJCgsMDQ4PEA`); zero bytes at the end are dropped like any.
            Value::Guid(g) => {
                data.extend_from_slice(&[0x00, 0x91]);
                data.extend_from_slice(&[g[3], g[2], g[1], g[0], g[5], g[4], g[7], g[6]]);
                data.extend_from_slice(&g[8..]);
                size += 18;
            }
            Value::Integer(n) => {
                data.extend_from_slice(&[0x00, 0x87]);
                data.extend_from_slice(&n.to_le_bytes());
                size += 6;
            }
            other => {
                return Err(format!(
                    "GetUrl bookmark of a key value {}",
                    crate::describe::Describe::describe(*other)
                ));
            }
        }
    }
    while data.last() == Some(&0) {
        data.pop();
    }
    Ok((size, data))
}

/// What `Evaluate(RecordId, Text, 10)` reads from a text.
pub enum Read {
    /// The text has no `;`: it is no bookmark (corpus:"LT Y49 RecordId Format10"/RecIdEvaluate10_OtherTexts `garbage`, `format0 text`).
    NotABookmark,
    /// The table number and the bytes after it, padded with zero bytes as far as a key could reach.
    Bookmark { table_id: u32, rest: Vec<u8> },
    /// A form that is not pinned.
    Refused(String),
}

/// Splits a bookmark text. The size before the `;` is not checked (`17;D2sBAAJ7`, a size that does not fit, reads; :236).
pub fn read(text: &str) -> Read {
    let Some((size, b64)) = text.split_once(';') else {
        return Read::NotABookmark;
    };
    if size.is_empty() || !size.bytes().all(|b| b.is_ascii_digit()) {
        return Read::Refused("Evaluate of a bookmark text whose size is no number (not pinned)".into());
    }
    let Ok(mut bytes) = crate::platform_native::b64_decode(b64) else {
        return Read::Refused("Evaluate of a bookmark text that is no base64 (not pinned)".into());
    };
    if bytes.len() < 4 {
        return Read::Refused("Evaluate of a bookmark text without a table number (not pinned)".into());
    }
    let rest = bytes.split_off(4);
    Read::Bookmark {
        table_id: u32::from_le_bytes(bytes.try_into().expect("4 bytes")),
        rest,
    }
}

/// The key values of `shape` the bytes after the table number hold (`Some`), or `None` when they do not match the key.
/// Missing bytes are zero: a Code whose characters are cut off is empty (corpus:"LT Y49 RecordId Format10"/RecIdEvaluate10_OtherTexts `bookmark with wrong
/// length` reads `LT Y49 Bm Code Row: ""`).
pub fn decode_key(shape: &[&RtType], rest: &[u8]) -> Option<Vec<Value>> {
    let mut at = 0usize;
    let byte = |i: usize| rest.get(i).copied().unwrap_or(0);
    let mut key = Vec::new();
    for ty in shape {
        match ty {
            RtType::Code(_) => {
                if (byte(at), byte(at + 1)) != (0x02, 0x7b) {
                    return None;
                }
                at += 3;
                let mut s = String::new();
                loop {
                    let (lo, hi) = (byte(at), byte(at + 1));
                    at += 2;
                    if (lo, hi) == (0, 0) {
                        break;
                    }
                    if hi != 0 || !lo.is_ascii() {
                        return None;
                    }
                    s.push(lo as char);
                }
                key.push(Value::Code(s.into()));
            }
            RtType::Option(_) | RtType::Enum(_) | RtType::Integer => {
                let tag = if matches!(ty, RtType::Integer) { 0x87 } else { 0x8b };
                if (byte(at), byte(at + 1)) != (0x00, tag) {
                    return None;
                }
                let n = i32::from_le_bytes([byte(at + 2), byte(at + 3), byte(at + 4), byte(at + 5)]);
                at += 6;
                key.push(match ty {
                    RtType::Option(names) => Value::Option(n, names.clone()),
                    RtType::Enum(id) => Value::Enum(*id, n),
                    _ => Value::Integer(n),
                });
            }
            _ => return None,
        }
    }
    (at >= rest.len()).then_some(key)
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The Guid of the cells of corpus PR 2365, `GetUrlGuidCodeValues.al`: {01020304-0506-0708-090A-0B0C0D0E0F10}.
    const G1: [u8; 16] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16];

    fn wide(first: &RtType, code: &str, table: u32, guid_first: bool) -> (usize, Vec<u8>) {
        let code_ty = RtType::Code(Some(10));
        let (guid, code) = (Value::Guid(G1), Value::Code(code.into()));
        let (shape, values): (Vec<&RtType>, Vec<&Value>) = if guid_first {
            (vec![first, &code_ty], vec![&guid, &code])
        } else {
            (vec![&code_ty, first], vec![&code, &guid])
        };
        encode(table, &shape, &values, CodeChars::Any).expect("a measured Code")
    }

    fn corpus(b64: &str) -> Vec<u8> {
        crate::platform_native::b64_decode(b64).expect("base64")
    }

    #[test]
    fn a_code_next_to_a_guid_is_written_as_the_cells_of_corpus_pr_2365_show() {
        let guid = RtType::Guid;
        // GetUrlGuidCodeValues.al, table "GUV GC10" (83651), the Guid first: `g1 A-1`, `g1 Ä1`, `g1  A` (a leading space).
        let cells = [
            ("A-1", 35, "w0YBAACRBAMCAQYFCAcJCgsMDQ4PEAJ7/0EALQAx"),
            ("Ä1", 33, "w0YBAACRBAMCAQYFCAcJCgsMDQ4PEAJ7/8QAMQ=="),
            (" A", 31, "w0YBAACRBAMCAQYFCAcJCgsMDQ4PEAJ7/0E="),
            ("a1", 33, "w0YBAACRBAMCAQYFCAcJCgsMDQ4PEAJ7/0EAMQ=="),
        ];
        for (code, size, b64) in cells {
            let (got_size, data) = wide(&guid, if code == "a1" { "A1" } else { code }, 83651, true);
            assert_eq!((got_size, data), (size, corpus(b64)), "Code {code:?}");
        }
        // The Code first, table "GUV CG10" (83655): `g1 A` and `g1 A1`.
        assert_eq!(
            wide(&guid, "A", 83655, false),
            (31, corpus("x0YBAAJ7/0EAAAAAkQQDAgEGBQgHCQoLDA0ODxA="))
        );
        assert_eq!(
            wide(&guid, "A1", 83655, false),
            (33, corpus("x0YBAAJ7/0EAMQAAAACRBAMCAQYFCAcJCgsMDQ4PEA=="))
        );
    }

    #[test]
    fn a_code_value_next_to_a_guid_is_written_by_its_class() {
        let guid = RtType::Guid;
        // Symbols at the end, repeated and next to each other are bytes like any (the marker is 0xff), the cells have no list.
        for code in ["A*B", "A\"B", "A--", "AB-", "ZZZ", "\u{d6}1"] {
            let (size, data) = wide(&guid, code, 83651, true);
            assert_eq!(size, 6 + 18 + 5 + 2 * code.chars().count(), "Code {code:?}");
            assert_eq!(data[22..25], [0x02, 0x7b, 0xff], "Code {code:?}");
        }
    }

    #[test]
    fn a_code_that_starts_with_a_digit_next_to_a_guid_refuses() {
        // Not in the cells of corpus PR 2365 or 2098: the marker rule is not measured with a Guid.
        let guid = RtType::Guid;
        let code_ty = RtType::Code(Some(10));
        for code in ["1", "1A", "12"] {
            let (g, c) = (Value::Guid(G1), Value::Code(code.into()));
            assert!(
                encode(83651, &[&guid, &code_ty], &[&g, &c], CodeChars::Any).is_err(),
                "Code {code:?}"
            );
        }
    }

    #[test]
    fn a_character_from_u0100_on_is_two_utf16_bytes_as_the_cells_of_probe_m2_show() {
        let guid = RtType::Guid;
        // The probe cells M2 (`A€1` = 41 00 ac 20 31 00, `AΩ` = a9 03, `A😀` = 3d d8 00 de), after the marker at 22..25.
        for (code, bytes) in [
            ("A\u{20ac}1", &[0x41, 0, 0xac, 0x20, 0x31, 0][..]),
            ("A\u{3a9}", &[0x41, 0, 0xa9, 0x03][..]),
            ("A\u{1f600}", &[0x41, 0, 0x3d, 0xd8, 0, 0xde][..]),
            ("\u{100}1", &[0, 1, 0x31, 0][..]),
        ] {
            let (_, data) = wide(&guid, code, 83651, true);
            // Zero bytes at the end of a bookmark are dropped.
            let kept = bytes.iter().rposition(|&b| b != 0).map_or(0, |i| i + 1);
            assert_eq!(&data[25..], &bytes[..kept], "Code {code:?}");
        }
    }

    #[test]
    fn format_recordid_takes_no_non_ascii_code() {
        let code_ty = RtType::Code(Some(20));
        let c = Value::Code("\u{c4}1".into());
        assert!(encode(83651, &[&code_ty], &[&c], CodeChars::Ascii).is_err());
        assert!(encode(83651, &[&code_ty], &[&c], CodeChars::Any).is_ok());
    }
}

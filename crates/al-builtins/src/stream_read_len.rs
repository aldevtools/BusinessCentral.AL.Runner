//! `InStream.Read(Text, Length)`: what one read takes from the stream, per encoding (al-runner issue 7113).

use crate::native::{Signal, unsupported};
use crate::stream::{Encoding, InState};

/// What one `Read(Text, Length)` gave: the text and the count the call answers.
pub(crate) struct LenRead {
    pub text: String,
    pub count: usize,
}

/// "Invalid data encountered in stream, unable to read text." (InvalidStreamData), the stream data error of every read.
pub(crate) fn invalid_data() -> Signal {
    Signal::Error(Box::new(crate::native::AlError {
        message: "Invalid data encountered in stream, unable to read text.".into(),
        code: "InvalidStreamData".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// How many bytes later reads of the rest of the stream are checked for being UTF-8 (see [`utf8`]).
const RESTCHECK: usize = 1024;

/// A UTF-8 stream: Length counts characters, a surrogate pair once (corpus:"W7 Stream Read"/ReadTextWithLength_Utf8Sequences ReadTextWithLength_Utf8Sequences;
/// corpus:"LT Stream Utf8 Chars"/Utf8_Emoji_ReadVariants, corpus:"LT Stream Utf8 Chars"/Utf8_CjkRun_ThreeChars_LengthArguments Utf8_Emoji_ReadVariants `Read(Text,1)`, corpus:"LT Stream Utf8 Chars"/Utf8_CjkRun_ThreeChars_LengthArguments
/// Utf8_CjkRun_ThreeChars_LengthArguments). The count is the bytes of the text plus one, also for Length 0 and at the end
/// (corpus:"W7 Stream Read"/ReadTextWithLength_AsciiAndZeroByte, corpus:"W7 Stream Read"/ReadTextWithLength_Utf8_WhatIsConsumed, corpus:"W7 Stream Read"/ReadTextWithLength_Utf16_WhatIsConsumed; corpus:"LT TF Stream Read Matrix"/Matrix_Abc#'u8 len 0' `u8 len 0`, corpus:"LT TF Stream Read Matrix"/Matrix_Abc#'u8 len 3' `u8 len 3`). The position moves by the bytes of
/// the characters read (corpus:"W7 Stream Read"/ReadTextWithLength_Utf8_WhatIsConsumed, corpus:"W7 Stream Read"/ReadTextWithLength_Utf16_WhatIsConsumed ReadTextWithLength_Utf8_WhatIsConsumed).
/// - A zero byte stops the read and is consumed (corpus:"W7 Stream Read"/ReadTextWithLength_AsciiAndZeroByte; corpus:"LT TF Stream Read Matrix"/Matrix_Utf16Ab#'u8 len 3' Matrix_Utf16Ab `u8 len 3`: the rest
///   reads `b`); one after the last character is left (corpus:"LT TF Stream Read Matrix"/Matrix_AbcZero#'u8 len 3' Matrix_AbcZero `u8 len 3`, `eos No rest 1 []`).
/// - A byte order mark at the start is skipped and not counted (corpus:"LT TF Stream Read Matrix"/Matrix_Utf16Bom Matrix_Utf8Bom `u8 len 3`); with Length 0 the stream answers
///   '' and 1 and the next read skips it (corpus:"LT TF Stream Read Matrix"/Matrix_Utf16Bom `u8 len 0`), so only the Position in between is not pinned.
/// - A lead byte left alone at the end is dropped (corpus:"LT TF Stream Read Matrix"/Matrix_TruncatedUtf8#'u8 len 3' Matrix_TruncatedUtf8 `u8 len 3`, corpus:"LT TF Stream Read Matrix"/Matrix_EacuteLatin1#'u8 len 3' Matrix_EacuteLatin1); the byte FF
///   raises (corpus:"LT TF Stream Read Matrix"/Matrix_ByteFF Matrix_ByteFF `u8 len 3`).
///
/// Not pinned, refused: a negative Length, other bytes that are not UTF-8, a cut sequence with continuation bytes, and invalid bytes
/// in the rest of the stream after what was read (the tier decodes ahead, so they might raise in this read).
pub(crate) fn utf8(s: &mut InState, n: i32) -> Result<LenRead, Signal> {
    let Ok(n) = usize::try_from(n) else {
        return unsupported("InStream.Read(Text, Length) with a negative length on a UTF-8 stream (not pinned)");
    };
    let rest = s.rest();
    let mark = s.pos() == 0 && rest.starts_with(&[0xEF, 0xBB, 0xBF]);
    if mark && n == 0 {
        s.len0_over_mark = true;
        return Ok(LenRead {
            text: String::new(),
            count: 1,
        });
    }
    let start = if mark { 3 } else { 0 };
    let body = &rest[start..];
    let (mut i, mut chars, mut extra) = (0, 0, 0);
    while chars < n && i < body.len() {
        let need = match body[i] {
            0 => {
                extra = 1;
                break;
            }
            0x01..=0x7F => 1,
            0xC2..=0xDF => 2,
            0xE0..=0xEF => 3,
            0xF0..=0xF4 => 4,
            // A byte that cannot start a character raises: FF (corpus:"LT TF Stream Read Matrix"/Matrix_ByteFF Matrix_ByteFF), FC and a continuation
            // byte 80 alone (corpus:"LT P175 Stream Raw" P175_Raw_UUml_Read and P175_Raw_Euro_Read `single utf8`).
            0x80..=0xBF | 0xF5..=0xFF => return Err(invalid_data()),
            _ => {
                return unsupported(
                    "InStream.Read(Text, Length) of a byte that cannot start a UTF-8 character (not pinned)",
                );
            }
        };
        if i + need > body.len() {
            if i + 1 == body.len() {
                extra = 1;
                break;
            }
            // A lead byte whose missing bytes run past the end and that a byte other than a continuation byte follows raises:
            // 61 F0 9F 62 (corpus:"LT P175 Stream Raw" P175_Raw_Emoji_Read `trunc utf8` InvalidStreamData).
            if body[i + 1..].iter().any(|b| !(0x80..=0xBF).contains(b)) {
                return Err(invalid_data());
            }
            return unsupported(
                "InStream.Read(Text, Length) of a UTF-8 character cut at the end of the stream (not pinned)",
            );
        }
        if std::str::from_utf8(&body[i..i + need]).is_err() {
            return unsupported("InStream.Read(Text, Length) of bytes that are not UTF-8 (not pinned)");
        }
        i += need;
        chars += 1;
    }
    let after = &body[i + extra..];
    let window = &after[..after.len().min(RESTCHECK)];
    // With Length 0 bytes after the read do not raise (corpus:"LT TF Stream Read Matrix"/Matrix_ByteFF#'u8 len 0' Matrix_ByteFF `u8 len 0`, `1 [] eos No rest error`).
    if n > 0
        && let Err(e) = std::str::from_utf8(window)
        // A window that ends inside a character is fine; anything else is not pinned.
        && (e.error_len().is_some() || window.len() == after.len())
    {
        return unsupported(
            "InStream.Read(Text, Length) on a UTF-8 stream whose rest holds bytes that are not UTF-8 (not pinned)",
        );
    }
    let text = String::from_utf8_lossy(&body[..i]).into_owned();
    s.set_pos(s.cursor() + start + i + extra);
    Ok(LenRead { text, count: i + 1 })
}

/// A Windows or MS-DOS stream: Length bytes, one character each (corpus:"Probe XmlDoc WriteTo OutStream"/LeadingBytes), the
/// count the bytes consumed (corpus:"W7 Stream Read"/ReadTextWithLength_BytesFrom128To159 ReadTextWithLength_BytesFrom128To159, also past the end: `Windows 100 bytes` 8;
/// corpus:"W7 Stream Read"/ReadTextWithLength_Utf8Sequences). A zero byte where the read stops, met before Length bytes or right after them, is consumed and counted
/// (corpus:"W7 Stream Read"/ReadTextWithLength_AsciiAndZeroByte `Windows 5 bytes with a zero byte` 3 and 97 98; corpus:"LT TF Stream Read Matrix"/Matrix_AbcZero#'win len 3' Matrix_AbcZero `win len 3`
/// `4 ... eos Yes`, corpus:"LT TF Stream Read Matrix"/Matrix_AbcZeroDef#'win len 3' Matrix_AbcZeroDef `win len 3` with the rest `def`, corpus:"LT TF Stream Read Matrix"/Matrix_TwoZeros Matrix_TwoZeros `win len 0` and `win len 3`,
/// corpus:"LT TF Stream Read Matrix"/Matrix_AbcZero, corpus:"LT TF Stream Read Matrix"/Matrix_AbcZeroDef, corpus:"LT TF Stream Read Matrix"/Matrix_TwoZeros the same on MS-DOS). Bytes 128 to 159 read through code page 1252 on Windows (corpus:"W7 Stream Read"/ReadTextWithLength_BytesFrom128To159).
pub(crate) fn single_byte(s: &mut InState, n: i32) -> Result<LenRead, Signal> {
    let Ok(n) = usize::try_from(n) else {
        return unsupported("InStream.Read(Text, Length) with a negative length (not pinned)");
    };
    let rest = s.rest();
    let i = rest.iter().take(n).position(|b| *b == 0).unwrap_or(n.min(rest.len()));
    let taken = &rest[..i];
    if !s.decode_pinned(taken) {
        return unsupported("InStream.Read(Text, Length) of MS-DOS bytes whose character is not pinned");
    }
    let consumed = i + usize::from(rest.get(i) == Some(&0));
    let text = s.decode(taken);
    let from = s.pos();
    s.set_pos(s.cursor() + consumed);
    crate::stream_line_breaks::note_read_len(s, from);
    debug_assert!(matches!(s.enc, Encoding::Windows | Encoding::MsDos));
    Ok(LenRead { text, count: consumed })
}

/// A UTF-16 stream (little endian), for `Read(Text)` (`n` None) and `Read(Text, Length)`: corpus:"LT TF Stream Read Matrix", every `u16` line.
/// - The count is two bytes per character read plus two, whatever ends the read: the zero unit (corpus:"LT TF Stream Read Matrix"/Matrix_AbcZero, corpus:"LT TF Stream Read Matrix"/Matrix_TwoZeros Matrix_TwoZeros `2 []`),
///   the end of the stream, a stream that is empty or at its end (corpus:"LT TF Stream Read Matrix"/Matrix_Empty, `rest 2 []` at corpus:"LT TF Stream Read Matrix"/Matrix_AbcZeroDef), or Length (corpus:"LT TF Stream Read Matrix"/Matrix_AbcZeroDef
///   Matrix_AbcZeroDef `u16 len 3` `8`). Read(Text, 0) reads nothing and answers 2 (corpus:"LT TF Stream Read Matrix"/Matrix_TwoZeros `eos No rest 2 []`).
/// - A zero unit ends the read and is consumed (corpus:"LT TF Stream Read Matrix"/Matrix_TwoZeros `eos Yes`). A byte left alone at the end is dropped and consumed when the read
///   reaches it (corpus:"LT TF Stream Read Matrix"/Matrix_Abc Matrix_Abc `4 [25185] eos Yes`, corpus:"LT TF Stream Read Matrix"/Matrix_Utf16Odd Matrix_Utf16Odd), and left when Length stopped the read before it (corpus:"LT TF Stream Read Matrix"/Matrix_AbcZeroDef).
/// - Every other unit is its character, also above 127 (corpus:"LT TF Stream Read Matrix"/Matrix_EacuteUtf8 `43459`, corpus:"LT TF Stream Read Matrix"/Matrix_EuroUtf8 `33506 25260`; corpus:"W7 Stream Read"/ReadTextWithLength_BytesFrom128To159,
///   corpus:"W7 Stream Read"/ReadTextWithLength_Utf16_WhatIsConsumed; session-system/Y18NavAppResourceEncodings.al:73).
/// - A byte order mark FF FE at the start is skipped and not counted (:539-541 Matrix_Utf16Bom `4 [97]`).
///
/// Not pinned, refused: a surrogate alone and a surrogate pair with a Length (a pair without one is pinned, see the loop), a mark followed by a zero unit, a zero unit right after Length characters (UTF-8 leaves it, the
/// single-byte encodings take it), a negative Length, and bytes a Write of a value other than a Text put through a UTF-16
/// OutStream (`BlobBuf::utf16_binary`).
pub(crate) fn utf16(s: &mut InState, n: Option<i32>) -> Result<LenRead, Signal> {
    let n = match n.map(usize::try_from) {
        None => usize::MAX,
        Some(Ok(n)) => n,
        Some(Err(_)) => {
            return unsupported("InStream.Read(Text, Length) with a negative length on a UTF-16 stream (not pinned)");
        }
    };
    if s.utf16_binary() {
        return unsupported(
            "InStream.Read into a Text on a UTF-16 stream of bytes a Write of a Byte or another non-Text value put there through a UTF-16 OutStream (not pinned)",
        );
    }
    if n == 0 {
        return Ok(LenRead {
            text: String::new(),
            count: 2,
        });
    }
    let rest = s.rest();
    let start = if s.pos() == 0 && rest.starts_with(&[0xFF, 0xFE]) {
        2
    } else {
        0
    };
    let body = &rest[start..];
    let mut units = Vec::new();
    let mut consumed = 0;
    let mut terminated = false;
    let unit_at = |i: usize| body.get(i..i + 2).map(|p| u16::from_le_bytes([p[0], p[1]]));
    let mut low_due = false;
    while let Some(u) = unit_at(consumed) {
        if units.len() == n {
            break;
        }
        consumed += 2;
        if u == 0 {
            terminated = true;
            break;
        }
        // A surrogate pair read without a Length is its two units, two characters of the count (streams/instream-outstream/
        // corpus:"LT P175 Stream Raw" P175_Raw_Emoji_Read `utf16 utf16` `ret=10;len=4;codes=97,55357,56832,98`). A surrogate alone and a
        // pair with a Length are not pinned.
        let pair_starts = (0xD800..=0xDBFF).contains(&u)
            && n == usize::MAX
            && unit_at(consumed).is_some_and(|l| (0xDC00..=0xDFFF).contains(&l));
        if (0xD800..=0xDFFF).contains(&u) && !pair_starts && !low_due {
            return unsupported("InStream.Read into a Text of a surrogate on a UTF-16 stream (not pinned)");
        }
        low_due = pair_starts;
        units.push(u);
    }
    let after = &body[consumed..];
    if terminated && start > 0 {
        return unsupported(
            "InStream.Read into a Text on a UTF-16 stream of a byte order mark and a zero unit (not pinned)",
        );
    }
    if !terminated && units.len() == n {
        if after.first() == Some(&0) && after.get(1).is_none_or(|b| *b == 0) {
            return unsupported(
                "InStream.Read(Text, Length) on a UTF-16 stream with a zero unit right after the characters (not pinned)",
            );
        }
    } else if !terminated {
        // Only a byte alone is left.
        consumed += after.len();
    }
    s.set_pos(s.cursor() + start + consumed);
    Ok(LenRead {
        text: String::from_utf16_lossy(&units),
        count: units.len() * 2 + 2,
    })
}

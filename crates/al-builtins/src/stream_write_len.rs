//! `OutStream.Write(Text, Length)`: the bytes one write gives, per encoding (al-runner issue 11695).

use crate::assumptions::{Assumption, assume};
use crate::native::{Signal, unsupported};
use crate::stream::{BlobRef, Encoding, write_best_fit, write_bytes};
use crate::value::Value;

/// `Write(Text, Length)` writes the first Length characters (all of a shorter text) and the zero byte
/// (corpus:"PA Stream Contracts"/WriteText_NonAscii_Char_Byte_Length, `write_text_len3`, `write_text_len5_over`).
/// A UTF-8 and a UTF-16 stream, and a character of two UTF-16 units elsewhere: [`first`].
pub(crate) fn text(b: &BlobRef, enc: Encoding, report_event: bool, a: &[Value]) -> Result<Value, Signal> {
    let (Some(t), Value::Integer(n)) = (crate::native::text_of(&a[0]), &a[1]) else {
        return unsupported("OutStream.Write with a length of something else than a Text and an Integer (not pinned)");
    };
    // A negative length writes the whole text (corpus:"LT P102 Write TextLike"/P102_Text `lenneg_ret`).
    // A Code ignores the length and writes the whole text (:P102_Code `len2_ret` is 5).
    let length = match usize::try_from(*n) {
        Ok(n) if !matches!(a[0], Value::Code(_)) => n,
        _ => usize::MAX,
    };
    // Two shapes keep the first Length characters:
    // - The stream a report event hands to its subscriber. BC cuts there, also where this runtime says UTF-8: it is a stream of
    //   the default encoding (corpus PR 2832, "LT P89 Stream Events"/*_CutsAtLength). Text outside ASCII is known to be wrong
    //   on it, with a Length and without one (*_NonAscii_DefaultEncoding).
    // - A Char, which is no text for BC. Its answer is known to be wrong on a UTF-8, a UTF-16 and a Windows stream: BC writes one
    //   code unit (one byte on Windows) without a terminator and raises for a Length other than 1 (corpus PR 2832,
    //   "LT P89 Stream Text"/OutStream_WriteChar_*; a Char in a Variant raises always, so the two need telling apart first).
    let by_characters = first_characters(&t, length);
    let cut = if report_event || matches!(a[0], Value::Char(_)) {
        by_characters
    } else {
        first(&t, length, enc)
    };
    // Non-ASCII characters are written as the text without a length writes them (corpus:"LT Q Stream Len Oth"
    // Text_WriteLength_NonAscii, corpus PR 1248: `¶` is 14, `é` 82, `€` B1, then the terminator; al-runner issue 7387).
    let fit = write_best_fit(enc, cut.text);
    if !cut.text.is_ascii() && !enc.write_text_pinned(&fit) {
        return unsupported("OutStream.Write(Text, Length) of non-ASCII characters (not pinned)");
    }
    let mut v = enc.encode(&fit);
    if cut.half {
        // Such a character is one `?` for each of its two units: the second one is behind the Length.
        v.pop();
    }
    v.extend(std::iter::repeat_n(0, enc.unit()));
    if cut != by_characters && !t.has_lone() {
        assume(Assumption::OutstreamWriteLength);
    }
    write_bytes(b, &v);
    Ok(Value::Integer(v.len() as i32))
}

/// The part of a text a write takes.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct Cut<'t> {
    text: &'t str,
    /// The Length ends between the two UTF-16 units of the last character of `text`.
    half: bool,
}

/// The first `length` characters of `t`, a character of two UTF-16 units counted once.
fn first_characters(t: &str, length: usize) -> Cut<'_> {
    let end = t.char_indices().nth(length).map_or(t.len(), |(at, _)| at);
    Cut {
        text: &t[..end],
        half: false,
    }
}

/// What BC writes of `t` (assumption `outstream-write-length`): a UTF-8 and a UTF-16 stream take the whole text, and the other
/// encodings its first `length` UTF-16 units. The assumption is read only where that is not [`first_characters`].
fn first(t: &str, length: usize, enc: Encoding) -> Cut<'_> {
    if matches!(enc, Encoding::Utf8 | Encoding::Utf16) {
        return Cut { text: t, half: false };
    }
    let mut units = 0;
    let end = t
        .char_indices()
        .find(|(_, c)| {
            let past = units >= length;
            if !past {
                units += c.len_utf16();
            }
            past
        })
        .map_or(t.len(), |(at, _)| at);
    Cut {
        text: &t[..end],
        half: units > length,
    }
}

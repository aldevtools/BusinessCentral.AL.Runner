//! U+0301 (combining acute accent) that `OutStream.WriteText` writes to an MS-DOS (default) stream.
//!
//! BC writes it as one byte from 0x80 up: `ReadFromYaml` of the stream reads it as U+FFFD, on an InStream of the default and
//! of the UTF-8 encoding alike (corpus tests/al-language/json/JsonYamlUtf8.al:836-850, `default-default` and `default-utf8`:
//! `e<U+FFFD>`, length 21). Which byte it is, the corpus does not pin. So:
//! - the write puts [`PLACEHOLDER`] (a byte that is never UTF-8) in its place and marks the buffer with [`MARK`]
//!   (`BlobBuf::render_pending`, ADR-040): every other look at the buffer refuses, as for any mark, and copies keep it;
//!   `Blob.HasValue` reads no byte and answers as for any written content ([`has_value`]);
//! - `ReadFromYaml` of an InStream on the buffer reads the bytes ([`yaml_rest`]): any byte from 0x80 up between two ASCII
//!   bytes reads as one U+FFFD, whichever it is.
//!
//! Only the pinned context is written: the character before and the one after U+0301 in the written text are ASCII (`e` and
//! a space in the pin). Any other context, and a write to a buffer that holds another mark, refuses.

use crate::native::{Signal, unsupported};
use crate::stream::{BlobRef, Encoding};
use crate::value::Value;

/// The mark on a buffer that holds the byte of a U+0301 an MS-DOS stream wrote.
pub const MARK: &str = "OutStream.WriteText of U+0301 to an MS-DOS stream";

/// The byte written in place of BC's unknown one: 0xFF is never part of UTF-8, so `ReadFromYaml` reads it as one U+FFFD.
const PLACEHOLDER: u8 = 0xFF;

const ACUTE: char = '\u{301}';

/// Whether `OutStream.WriteText` of `text` on a stream of `enc` takes this path.
pub(crate) fn applies(enc: Encoding, text: &str) -> bool {
    enc == Encoding::MsDos && text.contains(ACUTE)
}

/// The bytes `OutStream.WriteText` writes for `text` ([`applies`]): `encode` of the parts between the U+0301s, joined by
/// [`PLACEHOLDER`]. Refused unless each U+0301 has an ASCII character before and after it in the text.
pub(crate) fn encode(text: &str, encode: impl Fn(&str) -> Vec<u8>) -> Result<Vec<u8>, Signal> {
    let chars: Vec<char> = text.chars().collect();
    let pinned = chars
        .iter()
        .enumerate()
        .filter(|(_, c)| **c == ACUTE)
        .all(|(i, _)| i > 0 && chars[i - 1].is_ascii() && chars.get(i + 1).is_some_and(char::is_ascii));
    if !pinned {
        return unsupported(
            "OutStream.WriteText of U+0301 to an MS-DOS stream next to a character that is not ASCII or at an end of the \
             text (its byte is not pinned)",
        );
    }
    Ok(text.split(ACUTE).map(encode).collect::<Vec<_>>().join(&PLACEHOLDER))
}

/// Marks `b` after the write of [`encode`]'s bytes. A buffer that holds another mark refuses: what the two together hold is
/// not pinned.
pub(crate) fn mark(b: &BlobRef) -> Result<(), Signal> {
    let mut buf = b.borrow_mut();
    match buf.render_pending.as_deref() {
        None => {
            buf.render_pending = Some(MARK.into());
            Ok(())
        }
        Some(MARK) => Ok(()),
        Some(_) => {
            unsupported("OutStream.WriteText of U+0301 to an MS-DOS stream on a Blob that holds unpinned content")
        }
    }
}

/// `Blob.HasValue` of a buffer marked [`MARK`]: written content is not empty, whichever byte BC wrote
/// (streams/TestInOutStream.al:149 InOutStream_WriteText_BlobHasValue). `None` for any other buffer.
pub(crate) fn has_value(pending: Option<&str>, bytes: &[u8]) -> Option<bool> {
    (pending == Some(MARK)).then_some(!bytes.is_empty())
}

/// The refusal for any other look at a marked buffer.
pub(crate) fn refusal() -> Signal {
    Signal::Unsupported(
        "the bytes of a Blob an MS-DOS stream wrote U+0301 to (BC writes one byte from 0x80 up, which one is not pinned; \
         only ReadFromYaml reads them)"
            .into(),
    )
}

/// For `ReadFromYaml`: the encoding, the read position and the bytes from there of an InStream on a marked buffer, `None` for
/// any other stream (it is read as any stream is).
pub(crate) fn yaml_stream(stream: &mut Value) -> Result<Option<(Encoding, usize, Vec<u8>)>, Signal> {
    crate::stream::in_stream_marked(stream, MARK)
}

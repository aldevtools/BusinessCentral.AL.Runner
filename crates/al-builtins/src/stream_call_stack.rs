//! The call stack text of an error in a stream (al-runner issue 6853). The runtime's call stack text is the tracked frames, one
//! per line, and the mark `native::CALL_STACK_MARK` for the untracked frames below them: their text, their length and their line
//! breaks are not known. The corpus pins, for the call stack of a collected error and of the last error on the default, UTF-8,
//! UTF-16, Windows and MS-DOS encodings (corpus:"LT WD Call Stack Write Text", BC 27, 28, 29):
//! - `OutStream.WriteText` and `OutStream.Write` are never refused (corpus:"LT WD Call Stack Write Text"/RoundTrip); the stream then holds StrLen bytes of the text,
//!   2 x StrLen on UTF-16, and Write adds a line break (corpus:"LT WD Call Stack Write Text"/RoundTrip);
//! - `InStream.ReadText` returns the first line and the stream is not at its end after it (corpus:"LT WD Call Stack Write Text"/RoundTrip, corpus:"LT WD Call Stack Write Text"/WD_ReporterShapes);
//! - `InStream.Read` into a Text returns the whole text (corpus:"LT WD Call Stack Write Text"/RoundTrip);
//! - a ReadText loop to EOS returns the lines of the text, how many depends on the untracked frames (corpus:"LT WD Call Stack Write Text"/RoundTrip: 3 on Windows,
//!   9 on Linux);
//! - a JSON text of the call stack has no line break of its own and ReadText reads it back equal (:518-530).
//!
//! What depends on the untracked frames is refused here: a stream length, a byte count, and EOS, Position or a read once the
//! read position may be inside them.
//!
//! Binary content can hold the bytes of the mark by chance (al-runner issue 9584), so the bytes alone never decide: the
//! content remembers that a call stack text was written into it (`BlobBuf::call_stack_text`). A write of a Text decides from the
//! Text alone: it sets it when the Text holds the mark, so binary data read as text on a single-byte encoding and written on
//! sets nothing. A write of bytes sets it when they read as such a text ([`text_holds_mark`]: a serialized document, decoded
//! Base64). A copy of the buffer keeps it, and `CopyStream` carries it from its source ([`carry`]).

use crate::native::{CALL_STACK_MARK, Signal};
use crate::stream::{BlobRef, Encoding, InState, Source};

/// Whether `t` holds the mark of untracked call stack frames.
pub(crate) fn holds_mark(t: &str) -> bool {
    t.contains(CALL_STACK_MARK)
}

/// Whether `b`, as a whole, is text that holds the mark: it holds the mark ([`bytes_hold_mark`]) and no control character
/// that binary data has and a text written by AL code has not (every one below U+0020 but NUL, the terminator `Write` adds,
/// tab, line feed and carriage return). One byte or a few bytes of binary data written on their own never qualify.
pub(crate) fn text_holds_mark(b: &[u8]) -> bool {
    let binary = |u: u16| matches!(u, 0x01..=0x08 | 0x0B | 0x0C | 0x0E..=0x1F);
    if holds_utf8_mark(b) {
        return !b.iter().any(|&x| binary(u16::from(x)));
    }
    bytes_hold_mark(b) && !b.chunks_exact(2).any(|p| binary(u16::from_le_bytes([p[0], p[1]])))
}

fn holds_utf8_mark(b: &[u8]) -> bool {
    let utf8 = Encoding::Utf8.encode(&CALL_STACK_MARK.to_string());
    b.windows(utf8.len()).any(|w| w == utf8.as_slice())
}

impl InState {
    /// Whether a call stack text was written into the content the stream reads. A stream over bytes of its own (no Blob
    /// buffer) has only its bytes to go by.
    pub(crate) fn holds_call_stack_text(&self) -> bool {
        match &self.source {
            Source::Live(b) => b.borrow().call_stack_text,
            Source::Snapshot(d) => text_holds_mark(d),
        }
    }

    /// The text of bytes read from the stream. The mark's bytes are the mark only in content a call stack text was written
    /// into; in other content a single-byte encoding reads them as the three characters they are.
    pub(crate) fn decode(&self, b: &[u8]) -> String {
        self.enc.decode_content(b, self.holds_call_stack_text())
    }
}

/// Whether stream bytes hold the mark: its UTF-8 bytes (what a UTF-8, Windows and MS-DOS stream write for it, see
/// `Encoding::encode`), or the bytes are UTF-16 text that holds it. Asked only of content a call stack text was written into
/// ([`refuse_length`]): a buffer whose content was replaced since no longer holds the mark.
fn bytes_hold_mark(b: &[u8]) -> bool {
    if holds_utf8_mark(b) {
        return true;
    }
    b.len() % 2 == 0 && {
        let units = b.chunks_exact(2).map(|p| u16::from_le_bytes([p[0], p[1]]));
        let mut has = false;
        char::decode_utf16(units).all(|c| {
            has |= c == Ok(CALL_STACK_MARK);
            c.is_ok()
        }) && has
    }
}

/// `CopyStream` of bytes from a source a call stack text was written into: the target is such content too, whatever the
/// copied bytes look like on their own.
pub(crate) fn carry(out: &BlobRef, from_call_stack_text: bool, copied: &[u8]) {
    if from_call_stack_text && !copied.is_empty() {
        out.borrow_mut().call_stack_text = true;
    }
}

/// `Blob.Length` and `InStream.Length` of content that holds the mark: StrLen of the untracked frames is not known.
pub(crate) fn refuse_length(call_stack_text: bool, b: &[u8], what: &str) -> Result<(), Signal> {
    if call_stack_text && bytes_hold_mark(b) {
        return Err(Signal::unsupported(format!(
            "{what} of a stream that holds a call stack text (the length of its untracked frames is not known)"
        )));
    }
    Ok(())
}

/// The byte count a stream function returns for a text that holds the mark.
pub(crate) fn refuse_count(what: &str) -> Result<(), Signal> {
    Err(Signal::unsupported(format!(
        "the byte count {what} returns for a call stack text (the length of its untracked frames is not known)"
    )))
}

/// Whether the read position of `s` may be inside the untracked frames of a call stack text: a ReadText already returned
/// the mark, or the rest of the stream is the mark alone (the untracked frames may be empty, so EOS is not known).
pub(crate) fn position_unknown(s: &InState) -> bool {
    s.past_call_stack_mark || (s.holds_call_stack_text() && s.rest() == s.enc.encode(&CALL_STACK_MARK.to_string()))
}

/// EOS, Position, ReadText and Read where `position_unknown`.
pub(crate) fn refuse_position(s: &InState, what: &str) -> Result<(), Signal> {
    if position_unknown(s) {
        return Err(Signal::unsupported(format!(
            "InStream.{what} at the untracked frames of a call stack text (how many lines they hold is not known)"
        )));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::stream::{copy_blob, copy_for_assignment, new_blob, write_bytes};

    fn written(chunks: &[&[u8]]) -> bool {
        let b = new_blob();
        for c in chunks {
            write_bytes(&b, c);
        }
        b.borrow().call_stack_text
    }

    // al-runner issue 9584: binary content that holds the bytes of the mark is no call stack text.
    #[test]
    fn binary_writes_never_mark() {
        assert!(!written(&[&[1], &[2], &[0xEF], &[0xB7], &[0x90], &[3]]));
        assert!(!written(&[&[1, 2, 0xEF, 0xB7, 0x90, 3]]));
        assert!(!written(&[&[65], &[0], &[0xD0], &[0xFD]]));
    }

    #[test]
    fn a_text_with_the_mark_marks_in_every_encoding_and_copies_keep_it() {
        let text = format!("\"A\"(CodeUnit 1).B line 2\r\n{CALL_STACK_MARK}");
        for enc in [Encoding::Utf8, Encoding::Utf16, Encoding::Windows, Encoding::MsDos] {
            let mut bytes = enc.encode(&text);
            bytes.extend([0, 0]);
            let b = new_blob();
            write_bytes(&b, &bytes);
            assert!(b.borrow().call_stack_text, "{enc:?}");
            assert!(copy_blob(&b, true).borrow().call_stack_text);
            assert!(copy_for_assignment(&b).borrow().call_stack_text);
            // A shorter write from the start leaves the mark at the end; one over all of it replaces the content.
            b.borrow_mut().write_pos = 0;
            write_bytes(&b, b"x");
            assert!(b.borrow().call_stack_text);
            b.borrow_mut().write_pos = 0;
            write_bytes(&b, &vec![b'x'; bytes.len()]);
            assert!(!b.borrow().call_stack_text);
        }
    }
}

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
//! Binary content can hold the bytes of the mark by chance (al-runner issue 9584), so the bytes alone never decide. Content
//! holds a call stack text ([`content_holds_mark`], the one rule) when its bytes hold the mark (UTF-8, or as UTF-16 text) AND
//! either a Text with the mark was written into it (`BlobBuf::call_stack_text`) or a mark stands where the runtime puts one.
//! That second half reads the bytes before the mark on its own line, so it serves every route that carries the bytes alone:
//! a byte copy, a file, `Blob.Import`, a .NET write.
//!
//! What the runtime puts before the mark, at every place that builds it:
//! - a collected call stack (`al-vm` `callstack.rs`): the tracked frame lines, CR LF after each, or nothing;
//! - the last error's call stack (`native/error_fns.rs`): the frame lines, `\` after each, or nothing;
//! - `Exception.ToString` (`al-vm` `dotnet/last_error.rs`): a line feed and `   at `;
//! - any of them in a JSON string: the line breaks and `\` are escapes, which hold a `\`.
//!
//! So from the last line feed or `\` before the mark (or the start of the content) to the mark there is no binary control
//! character, whatever stands elsewhere in the content. What follows the mark is not fixed (AL code appends to the text).
//! A mark with no frame before it at the start of the content, or after text alone, cannot be told from binary data that
//! holds the bytes by chance: it counts as a call stack text.
//! A write of a Text decides from the Text alone ([`write_over`]); a copy of the buffer keeps the flag, and `CopyStream`
//! carries it from its source ([`carry`]).

use crate::native::{CALL_STACK_MARK, Signal};
use crate::stream::{BlobBuf, BlobRef, CALL_STACK_MARK_BYTES, InState, Source};

/// Whether `t` holds the mark of untracked call stack frames.
pub(crate) fn holds_mark(t: &str) -> bool {
    t.contains(CALL_STACK_MARK)
}

/// Whether content `b` holds a call stack text: its bytes hold the mark (the UTF-8 bytes a UTF-8, Windows and MS-DOS stream
/// write for it, see `Encoding::encode`, or `b` is UTF-16 text that holds it), and a Text with the mark was written into it
/// (`remembered`) or one of the marks stands where the runtime puts one ([`holds`]).
pub(crate) fn content_holds_mark(remembered: bool, b: &[u8]) -> bool {
    #[cfg(test)]
    tests::SCANS.set(tests::SCANS.get() + 1);
    holds(b, CALL_STACK_MARK_BYTES, remembered)
        || utf16_units_with_mark(b).is_some_and(|u| holds(&u, &[CALL_STACK_MARK as u16], remembered))
}

/// Whether `units` hold `mark`; without `anywhere`, only a mark with no binary control character before it on its own line
/// (the module header: a line ends at a line feed or a `\`). The bytes below 0x20 that are no binary control are NUL (the
/// terminator `Write` adds), tab, line feed and carriage return.
fn holds<T: Copy + PartialEq + Into<u16>>(units: &[T], mark: &[T], anywhere: bool) -> bool {
    let mut text_line = true;
    units.iter().enumerate().any(|(i, &u)| {
        if (anywhere || text_line) && units[i..].starts_with(mark) {
            return true;
        }
        match u.into() {
            0x0A | 0x5C => text_line = true,
            0x01..=0x08 | 0x0B | 0x0C | 0x0E..=0x1F => text_line = false,
            _ => {}
        }
        false
    })
}

/// The code units of `b`, if it is UTF-16 text that holds the mark.
fn utf16_units_with_mark(b: &[u8]) -> Option<Vec<u16>> {
    let mark = (CALL_STACK_MARK as u16).to_le_bytes();
    if b.len() % 2 != 0 || !b.chunks_exact(2).any(|p| p == mark) {
        return None;
    }
    let units: Vec<u16> = b.chunks_exact(2).map(|p| u16::from_le_bytes([p[0], p[1]])).collect();
    char::decode_utf16(units.iter().copied())
        .all(|c| c.is_ok())
        .then_some(units)
}

/// Writes `chunk` at byte `at` of `buf` (over what is there, then past the end; `at` is at most the length) and keeps the
/// remembered mark with the bytes. `text` is the Text the chunk was encoded from, `None` for a write of bytes.
pub fn write_over(buf: &mut BlobBuf, at: usize, chunk: &[u8], text: Option<&str>) {
    // A write over all of the old content replaces it, and the mark it may have held with it.
    let keeps = buf.call_stack_text && (at > 0 || chunk.len() < buf.bytes.len());
    buf.call_stack_text = keeps || text.is_some_and(holds_mark);
    let overlap = chunk.len().min(buf.bytes.len() - at);
    buf.bytes[at..at + overlap].copy_from_slice(&chunk[..overlap]);
    buf.bytes.extend_from_slice(&chunk[overlap..]);
}

fn holds_utf8_mark(b: &[u8]) -> bool {
    b.windows(CALL_STACK_MARK_BYTES.len())
        .any(|w| w == CALL_STACK_MARK_BYTES)
}

impl InState {
    /// Whether the content the stream reads holds a call stack text ([`content_holds_mark`]). A stream over bytes of its own
    /// (no Blob buffer) has only its bytes to go by. It scans the content: ask it after a cheaper condition.
    pub(crate) fn holds_call_stack_text(&self) -> bool {
        match &self.source {
            Source::Live(b) => {
                let b = b.borrow();
                content_holds_mark(b.call_stack_text, &b.bytes)
            }
            Source::Snapshot(d) => content_holds_mark(false, d),
        }
    }

    /// Whether a Text with the mark was written into the content the stream reads (`BlobBuf::call_stack_text`). It scans
    /// nothing: what the bytes alone say, the content that receives them says as well.
    pub(crate) fn remembers_call_stack_text(&self) -> bool {
        matches!(&self.source, Source::Live(b) if b.borrow().call_stack_text)
    }

    /// The text of bytes read from the stream. The mark's bytes are the mark only in content that holds a call stack text;
    /// in other content a single-byte encoding reads them as the three characters they are.
    pub(crate) fn decode(&self, b: &[u8]) -> String {
        self.enc
            .decode_content(b, holds_utf8_mark(b) && self.holds_call_stack_text())
    }

    /// [`Encoding::decode_pinned`] of bytes read from the stream: in a call stack text the mark's bytes read as the mark
    /// (`decode`), whatever code page 437 would make of them.
    pub(crate) fn decode_pinned(&self, b: &[u8]) -> bool {
        if !(holds_utf8_mark(b) && self.holds_call_stack_text()) {
            return self.enc.decode_pinned(b);
        }
        let mut rest = b;
        let mut plain = Vec::with_capacity(b.len());
        while let Some((&x, tail)) = rest.split_first() {
            rest = rest.strip_prefix(CALL_STACK_MARK_BYTES).unwrap_or_else(|| {
                plain.push(x);
                tail
            });
        }
        self.enc.decode_pinned(&plain)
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
    if content_holds_mark(call_stack_text, b) {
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
    s.past_call_stack_mark || (s.rest() == s.enc.encode(&CALL_STACK_MARK.to_string()) && s.holds_call_stack_text())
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
    use crate::library_kind::LibraryKind;
    use crate::native::tests::TestCtx;
    use crate::stream::{Encoding, copy_blob, copy_for_assignment, new_blob, write_bytes};
    use crate::value::{LibraryValue, Value};

    std::thread_local! {
        /// How often this thread searched whole content for a call stack text.
        pub(super) static SCANS: std::cell::Cell<usize> = const { std::cell::Cell::new(0) };
    }

    /// `CopyStream(OutStream, InStream, 3)` from `source` until it is used up, as a counted copy loop.
    fn copy_in_chunks(source: &BlobRef) -> BlobRef {
        let target = new_blob();
        let library = |kind, v| Value::Library(kind, std::rc::Rc::new(std::cell::RefCell::new(v)));
        let out = LibraryValue::out_stream(target.clone(), Encoding::Utf8);
        let input = LibraryValue::InStream(InState::live(source.clone(), Encoding::Utf8));
        let mut a = [
            library(LibraryKind::OutStream, out),
            library(LibraryKind::InStream, input),
            Value::Integer(3),
        ];
        let chunks = source.borrow().bytes.len() / 3;
        for _ in 0..chunks {
            crate::stream_copy::copy_stream(&mut TestCtx::default(), None, &mut a).expect("copies");
        }
        target
    }

    // A counted copy loop searches no content, so it is linear in the source; the copy answers for itself, also where a chunk
    // ends inside the mark.
    #[test]
    fn a_counted_copy_loop_searches_no_content() {
        for (bytes, held) in [
            (&b"ab\r\nx\xEF\xB7\x90y"[..], true),
            (&b"\x01b\x02c\xEF\xB7\x90bc"[..], false),
        ] {
            let source = new_blob();
            write_bytes(&source, bytes);
            SCANS.set(0);
            let target = copy_in_chunks(&source);
            assert_eq!(SCANS.get(), 0, "{bytes:?}");
            let target = target.borrow();
            assert_eq!(target.bytes, source.borrow().bytes);
            assert_eq!(
                content_holds_mark(target.call_stack_text, &target.bytes),
                held,
                "{bytes:?}"
            );
        }
    }

    #[test]
    fn a_text_with_the_mark_marks_in_every_encoding_and_copies_keep_it() {
        let text = format!("\"A\"(CodeUnit 1).B line 2\r\n{CALL_STACK_MARK}");
        for enc in [Encoding::Utf8, Encoding::Utf16, Encoding::Windows, Encoding::MsDos] {
            let mut bytes = enc.encode(&text);
            bytes.extend([0, 0]);
            let b = new_blob();
            write_over(&mut b.borrow_mut(), 0, &bytes, Some(&text));
            assert!(b.borrow().call_stack_text, "{enc:?}");
            // The bytes alone say so too, for a route that carries only them.
            assert!(content_holds_mark(false, &bytes), "{enc:?}");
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

    #[test]
    fn content_holds_a_call_stack_text_when_remembered_or_the_line_of_a_mark_is_text() {
        // A binary control character on the line of the mark, in the single-byte and the UTF-16 form.
        let binary: [&[u8]; 3] = [
            &[1, 2, 0xEF, 0xB7, 0x90, 3],
            &[b'a', 10, 1, 0xEF, 0xB7, 0x90],
            &[1, 0, 0xD0, 0xFD],
        ];
        for b in binary {
            assert!(!content_holds_mark(false, b), "{b:?}");
            assert!(content_holds_mark(true, b), "{b:?}");
        }
        // Every shape the runtime puts before the mark, after and before a control character; the mark at the start.
        let mark = CALL_STACK_MARK;
        for text in [
            format!("\u{1}\"A\"(CodeUnit 1).B line 2\r\n{mark}\u{1}"),
            format!("\u{1}A(CodeUnit 1).B line 2\\{mark}\\"),
            format!("\u{1}\n   at {mark}"),
            format!("[\"\u{1}\", {{\"Callstack\":\"a\\r\\n{mark}\"}}]"),
            format!("{mark}\u{1}"),
            format!("Stack: {mark}"),
        ] {
            for enc in [Encoding::Utf8, Encoding::Utf16] {
                assert!(content_holds_mark(false, &enc.encode(&text)), "{enc:?} {text:?}");
            }
        }
        // A later mark counts when an earlier one does not.
        assert!(content_holds_mark(false, &[1, 0xEF, 0xB7, 0x90, 10, 0xEF, 0xB7, 0x90]));
        assert!(!content_holds_mark(true, b"no mark"));
    }
}

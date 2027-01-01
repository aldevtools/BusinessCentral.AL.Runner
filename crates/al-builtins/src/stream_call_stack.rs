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
//! one of:
//! - a Text with the mark was written into it (`BlobBuf::call_stack_text`);
//! - a mark stands where the runtime puts one. This reads the bytes directly before the mark, so it serves every route
//!   that carries the bytes alone: a byte copy, a file, `Blob.Import`, a .NET write;
//! - in the single-byte form, the content as a whole reads as text ([`reads_as_text`]): AL code can put any text before the
//!   mark (`'Stack: ' + CallStack`, a call stack with replaced line breaks).
//!
//! What the runtime puts before the mark, at every place that builds it ([`BEFORE_MARK`]):
//! - a collected call stack (`al-vm` `callstack.rs`): the tracked frame lines, CR LF after each, or nothing;
//! - the last error's call stack (`native/error_fns.rs`): the frame lines, `\` after each, or nothing;
//! - `Exception.ToString` (`al-vm` `dotnet/last_error.rs`): a line feed and `   at `;
//! - any of them as a JSON string: `"`, or the escaped line break `\n` or `\\`.
//!
//! What follows the mark is not fixed (AL code appends to the text). A mark at the start of the content, with no frame before
//! it, cannot be told from binary data that starts with the bytes: it counts as a call stack text. Not told from binary
//! data, so only the written Text remembers it: other text directly before the mark in content with a binary control byte,
//! and in the UTF-16 form (the reporter's `41 00 D0 FD` is `A` and the mark).
//! A write of a Text decides from the Text alone ([`write_over`]); a copy of the buffer keeps the flag, and `CopyStream`
//! carries it from its source ([`InState::copies_call_stack_text`], [`carry`]).

use crate::native::{CALL_STACK_MARK, Signal};
use crate::stream::{BlobBuf, BlobRef, CALL_STACK_MARK_BYTES, InState, Source};

/// Whether `t` holds the mark of untracked call stack frames.
pub(crate) fn holds_mark(t: &str) -> bool {
    t.contains(CALL_STACK_MARK)
}

/// Whether content `b` holds a call stack text: its bytes hold the mark (the UTF-8 bytes a UTF-8, Windows and MS-DOS stream
/// write for it, see `Encoding::encode`, or `b` is UTF-16 text that holds it), and a Text with the mark was written into it
/// (`remembered`), or one of the marks stands where the runtime puts one ([`BEFORE_MARK`]), or the single-byte form reads
/// as text ([`reads_as_text`]).
pub(crate) fn content_holds_mark(remembered: bool, b: &[u8]) -> bool {
    #[cfg(test)]
    tests::SCANS.set(tests::SCANS.get() + 1);
    // The substring search first: content without the mark (megabytes, at each `Blob.Length`) is not walked byte by byte.
    (holds_utf8_mark(b) && (holds(b, CALL_STACK_MARK_BYTES, remembered) || reads_as_text(b)))
        || utf16_units_with_mark(b).is_some_and(|u| holds(&u, &[CALL_STACK_MARK as u16], remembered))
}

/// What the runtime writes directly before the mark, if anything is before it (the module header).
const BEFORE_MARK: [&str; 5] = ["\n", "\\", "\"", "\\n", "\n   at "];

/// Whether `units` hold `mark`; without `anywhere`, only a mark at the start or directly after one of [`BEFORE_MARK`].
fn holds<T: Copy + PartialEq + Into<u16>>(units: &[T], mark: &[T], anywhere: bool) -> bool {
    let after = |i: usize, p: &str| {
        i >= p.len()
            && units[i - p.len()..i]
                .iter()
                .zip(p.bytes())
                .all(|(&u, c)| u.into() == u16::from(c))
    };
    units
        .windows(mark.len())
        .enumerate()
        // The first unit before the slice: a slice comparison at every place is a call each.
        .any(|(i, w)| w[0] == mark[0] && w == mark && (anywhere || i == 0 || BEFORE_MARK.iter().any(|p| after(i, p))))
}

/// Whether `b` has no control byte that binary data has and a text written by AL code has not. These are the bytes below
/// 0x20 but NUL (the terminator `Write` adds), tab, line feed, carriage return, and 0x14 and 0x15, which an MS-DOS stream
/// writes for the paragraph and the section sign (corpus:"LT Q Stream Len Oth"/Char_WriteReadLength_High_1). A Windows or
/// MS-DOS stream need not be valid UTF-8, so no decoding is asked.
fn reads_as_text(b: &[u8]) -> bool {
    !b.iter()
        .any(|x| matches!(x, 0x01..=0x08 | 0x0B | 0x0C | 0x0E..=0x13 | 0x16..=0x1F))
}

/// Whether a mark in `d` has a byte among the `len` bytes from `from`.
fn copies_mark_bytes(d: &[u8], from: usize, len: usize) -> bool {
    let overlaps = |mark: &[u8]| {
        let edge = mark.len() - 1;
        d[from.saturating_sub(edge)..(from + len + edge).min(d.len())]
            .windows(mark.len())
            .any(|w| w == mark)
    };
    len > 0 && (overlaps(CALL_STACK_MARK_BYTES) || overlaps(&(CALL_STACK_MARK as u16).to_le_bytes()))
}

/// The code units of `b`, if it is UTF-16 text that holds the mark.
fn utf16_units_with_mark(b: &[u8]) -> Option<Vec<u16>> {
    let mark = (CALL_STACK_MARK as u16).to_le_bytes();
    // The two bytes of the mark differ, so two occurrences never overlap and `find_iter` gives each of them.
    if b.len() % 2 != 0 || !memchr::memmem::find_iter(b, &mark).any(|i| i % 2 == 0) {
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
    memchr::memmem::find(b, CALL_STACK_MARK_BYTES).is_some()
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

    /// Whether a copy of the `len` bytes from byte `from` of the content carries a call stack text to the target: a Text
    /// with the mark was written into the content, or the copied bytes are bytes of a mark and the content holds a call
    /// stack text. The receiving content cannot tell the second case on its own: other bytes can stand before the mark
    /// there. The whole content is scanned only for a copy that takes bytes of a mark.
    pub(crate) fn copies_call_stack_text(&self, from: usize, len: usize) -> bool {
        matches!(&self.source, Source::Live(b) if b.borrow().call_stack_text)
            || (self.with_data(|d| copies_mark_bytes(d, from, len)) && self.holds_call_stack_text())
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

/// `CopyStream` of bytes that carry a call stack text ([`InState::copies_call_stack_text`]): the target is such content too,
/// whatever the copied bytes look like behind what it holds.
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

    // A counted copy loop searches the content only for the chunks that take bytes of a mark, so it stays linear in the
    // source; the copy answers for itself, also where a chunk ends inside the mark.
    #[test]
    fn a_counted_copy_loop_searches_content_only_for_chunks_with_bytes_of_a_mark() {
        // The mark at bytes 7 to 9 is taken by two of the 3-byte chunks.
        for (bytes, held) in [
            (&b"ab\r\ncd\n\xEF\xB7\x90xy"[..], true),
            (&b"\x01b\x02cdef\xEF\xB7\x90bc"[..], false),
        ] {
            let source = new_blob();
            write_bytes(&source, bytes);
            SCANS.set(0);
            let target = copy_in_chunks(&source);
            assert_eq!(SCANS.get(), 2, "{bytes:?}");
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
    fn content_holds_a_call_stack_text_when_remembered_or_its_bytes_read_as_one() {
        // Other bytes before the mark, in the single-byte and the UTF-16 form; the last is the reporter's `A` and the mark.
        let binary: [&[u8]; 4] = [
            &[1, 2, 0xEF, 0xB7, 0x90, 3],
            &[b'a', 10, 1, 0xEF, 0xB7, 0x90],
            &[1, 0, 0xD0, 0xFD],
            &[65, 0, 0xD0, 0xFD],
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
        ] {
            for enc in [Encoding::Utf8, Encoding::Utf16] {
                assert!(content_holds_mark(false, &enc.encode(&text)), "{enc:?} {text:?}");
            }
        }
        // Other text before the mark: the single-byte form reads as text as a whole, also with the signs MS-DOS writes as
        // control bytes; the UTF-16 form keeps to what stands before the mark.
        for text in [
            format!("Stack: {mark}"),
            format!("\u{14}\u{15}A(CodeUnit 1).B line 2 | {mark}"),
        ] {
            assert!(content_holds_mark(false, &Encoding::Utf8.encode(&text)), "{text:?}");
            assert!(!content_holds_mark(false, &Encoding::Utf16.encode(&text)), "{text:?}");
        }
        // A later mark counts when an earlier one does not.
        assert!(content_holds_mark(false, &[1, 0xEF, 0xB7, 0x90, 10, 0xEF, 0xB7, 0x90]));
        assert!(!content_holds_mark(true, b"no mark"));
    }

    /// The substring search finds the UTF-8 mark at every place a walk over the bytes finds it, and the UTF-16 mark only on a
    /// whole code unit, also behind one that lies across two units.
    #[test]
    fn the_substring_search_finds_what_a_walk_finds() {
        let utf16_mark = (CALL_STACK_MARK as u16).to_le_bytes();
        for n in 0..70 {
            for tail in [
                &b""[..],
                b"\xEF\xB7",
                b"\xEF\xB7\x90",
                b"\xD0",
                b"\xD0\xFD",
                b"\xD0\xFDA\xD0\xFD",
            ] {
                for fill in [b'a', 0xEF, 0xB7, 0xD0] {
                    let b = [&vec![fill; n][..], tail, b"z"].concat();
                    assert_eq!(holds_utf8_mark(&b), holds(&b, CALL_STACK_MARK_BYTES, true), "{b:x?}");
                    let units: Vec<u16> = b.chunks_exact(2).map(|p| u16::from_le_bytes([p[0], p[1]])).collect();
                    let walked = b.len() % 2 == 0
                        && b.chunks_exact(2).any(|p| p == utf16_mark)
                        && char::decode_utf16(units.iter().copied()).all(|c| c.is_ok());
                    assert_eq!(utf16_units_with_mark(&b), walked.then_some(units), "{b:x?}");
                }
            }
        }
    }
}

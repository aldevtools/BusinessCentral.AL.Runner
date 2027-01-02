//! The Unicode decoder an InStream variable keeps from its first text read (`TextReader`, `InState::read_text_as`).
//!
//! `ReadText`, `Read(Text)` and `Read(Text, Length)` of a UTF-8 or UTF-16 stream on a Blob remember that
//! encoding on the variable. A later `CreateInStream` of the same variable with the other of the two reads with the
//! remembered decoder and counts in the new encoding (assumption `instream-unicode-reader-kept`, whose entry lists the
//! measured shapes). `InState::measured` is the allowlist; where it does not hold, the stream decodes as it says.

use crate::native::Signal;
use crate::stream::{Encoding, InState};
use crate::value::{LibraryValue, Value};

/// What the variable behind a stream remembers of its text reads.
#[derive(Clone, Copy, Default, Debug, PartialEq, Eq)]
pub enum TextReader {
    /// No text read yet through a UTF-8 or UTF-16 stream.
    #[default]
    Unset,
    Of(Encoding),
    /// Which decoder the variable keeps is not followed: each stream decodes as it says.
    Unknown,
}

fn unicode(enc: Encoding) -> bool {
    matches!(enc, Encoding::Utf8 | Encoding::Utf16)
}

/// Whether the decoding of `data` with `enc` is measured: not with a byte order mark, a UTF-8 character cut off by the
/// end, or half a surrogate pair.
fn measured_bytes(enc: Encoding, data: &[u8]) -> bool {
    if data.starts_with(&[0xEF, 0xBB, 0xBF]) || data.starts_with(&[0xFF, 0xFE]) {
        return false;
    }
    if enc == Encoding::Utf16 {
        let units = data.chunks_exact(2).map(|u| u16::from_le_bytes([u[0], u[1]]));
        return char::decode_utf16(units).all(|c| c.is_ok());
    }
    let cut_off = |n: usize| {
        let tail = &data[data.len().saturating_sub(n)..];
        std::str::from_utf8(tail).is_err_and(|e| e.valid_up_to() == 0 && e.error_len().is_none())
    };
    !(1..=3).any(cut_off)
}

/// How far a read that raised on `rest` moves: past the byte the UTF-8 decoder stopped on.
fn past_invalid_utf8(rest: &[u8]) -> usize {
    let Err(e) = std::str::from_utf8(rest) else {
        return 0;
    };
    let lead = e.valid_up_to();
    // A byte that starts no character stops the decoder itself; after a lead byte the next one that does not fit does.
    let starts_character = matches!(rest[lead], 0xC2..=0xF4);
    let stop = lead + e.error_len().unwrap_or(0) + usize::from(starts_character);
    stop.min(rest.len())
}

/// What the stream that replaces `old` on a variable starts with. `Clear` leaves another variable state than a variable that
/// never held a stream.
pub(crate) fn carried(old: &LibraryValue) -> TextReader {
    match old {
        LibraryValue::Empty => TextReader::Unset,
        LibraryValue::InStream(s) if s.on_blob_field && !s.shared_by_assign => s.reader,
        _ => TextReader::Unknown,
    }
}

/// The next read of `stream` is into a variable that is declared as a Text (`text`) or not. The value of the variable does
/// not tell: `ReadText` and `Read` with a length leave a Text in a Code.
pub fn note_target(stream: &Value, text: bool) {
    if let Value::Library(_, h) = stream
        && let LibraryValue::InStream(s) = &mut *h.borrow_mut()
    {
        s.into_text = text;
    }
}

/// The variable that holds `stream` is not followed any more: this stream and the next ones decode as they say.
pub fn stop_following(stream: &Value) {
    if let Value::Library(_, h) = stream
        && let LibraryValue::InStream(s) = &mut *h.borrow_mut()
    {
        s.reader = TextReader::Unknown;
    }
}

/// For an exit of a text read that answers or raises without [`InState::read_text_as`]: no case measures the decoder
/// after it, so on a UTF-8 or UTF-16 stream the variable is not followed. The other encodings do not drop the decoder.
pub(crate) fn unmeasured_text_read(stream: Option<&Value>) {
    if let Some(Value::Library(_, h)) = stream
        && let LibraryValue::InStream(s) = &mut *h.borrow_mut()
        && unicode(s.enc)
    {
        s.reader = TextReader::Unknown;
    }
}

impl InState {
    /// A stream whose decoder is followed: on a Blob, moved by reads only.
    fn followed(&self) -> bool {
        self.on_blob_field && !self.shared_by_assign && !self.moved_by_call && !self.utf16_binary()
    }

    /// Whether the text read that starts here is one whose decoder `enc` is measured.
    fn measured(&self, enc: Encoding) -> bool {
        let pos = self.pos.get();
        // BC raises on a UTF-16 read that starts between the halves of a surrogate pair; the runner's decoder does not.
        self.followed()
            && self.with_data(|d| {
                pos < d.len() && measured_bytes(enc, d) && (enc != Encoding::Utf16 || measured_bytes(enc, &d[pos..]))
            })
    }

    /// `Read(Text)` with a kept decoder is measured on data without a zero byte only.
    pub(crate) fn no_zero_byte_left(&self) -> bool {
        self.with_data(|d| !d[self.pos.get().min(d.len())..].contains(&0))
    }

    /// Whether the data of a `Read` without a length is measured: no zero byte. Where a variable that keeps UTF-16 reads
    /// into a Text through UTF-16, a zero byte is half of a character and only a zero character counts
    /// (corpus:"LT P175 Stream Written"/P175_Written_Utf16).
    pub(crate) fn whole_read_measured(&self) -> bool {
        let kept_utf16 =
            self.into_text && self.enc == Encoding::Utf16 && self.reader == TextReader::Of(Encoding::Utf16);
        self.no_zero_byte_left()
            || (kept_utf16
                && self.with_data(|d| {
                    d[self.pos.get().min(d.len())..]
                        .chunks(2)
                        .all(|u| u.len() == 2 && u != [0, 0])
                }))
    }

    /// The other Unicode decoder, when the variable keeps one and the stream's encoding is UTF-8 or UTF-16.
    fn switched_from(&self) -> Option<Encoding> {
        match self.reader {
            TextReader::Of(kept) if unicode(self.enc) && kept != self.enc => Some(kept),
            _ => None,
        }
    }

    /// One ASCII character as UTF-16 is the same text with both decoders.
    fn same_text(&self) -> bool {
        self.with_data(|d| matches!(d.get(self.pos.get()..), Some([1..=0x7F, 0])))
    }

    /// Both Unicode decoders give the same answer for the text read that starts here: at the end of the data, and on one
    /// ASCII character as UTF-16.
    fn decoders_agree(&self) -> bool {
        let pos = self.pos.get();
        self.followed() && (self.same_text() || (pos > 0 && self.with_data(|d| pos == d.len())))
    }

    /// Where no decoder is kept for a `ReadText` after a switch and both give the same answer, the switch refusal is lifted:
    /// the measured chains hold such reads. Only a read that would be refused is marked.
    pub(crate) fn lift_switch_refusal(&self, refusal: Signal) -> Result<(), Signal> {
        if self.switched_from().is_none() || !self.decoders_agree() {
            return Err(refusal);
        }
        crate::assumptions::assume(crate::assumptions::Assumption::InstreamUnicodeReaderKept);
        Ok(())
    }

    /// The decoder of an earlier read that a text read takes instead of the stream's own encoding.
    fn kept_decoder(&self) -> Option<Encoding> {
        self.switched_from()
            .filter(|&kept| self.measured(kept) && !self.same_text())
    }

    /// Runs the text read `read` with the decoder the variable keeps, and remembers the decoder of a first read. `call_measured`
    /// says whether the method, its length and the data it meets are measured together. `read` is told whether a kept decoder serves it. Answers the read's
    /// result and, when a kept decoder served it, the stream's own encoding, which counts the bytes.
    ///
    /// A UTF-8 or UTF-16 read that no kept decoder serves keeps the decoder only when it is measured: where both decoders
    /// agree, or on measured data in the kept encoding. After any other one the variable is not followed.
    pub(crate) fn read_text_as<T>(
        &mut self,
        call_measured: bool,
        mut read: impl FnMut(&mut InState, bool) -> Result<T, Signal>,
    ) -> Result<(T, Option<Encoding>), Signal> {
        if call_measured && let Some(kept) = self.kept_decoder() {
            let (own, pos, hit_end) = (self.enc, self.pos.get(), self.hit_end);
            self.enc = kept;
            let got = read(self, true);
            self.enc = own;
            // A read the kept decoder refuses keeps the stream's own answer.
            if !matches!(got, Err(Signal::Unsupported(_))) {
                crate::assumptions::assume(crate::assumptions::Assumption::InstreamUnicodeReaderKept);
                // Every read method leaves the stream at the same place.
                if got.is_err() && kept == Encoding::Utf8 {
                    let stop = self.with_data(|d| past_invalid_utf8(&d[pos.min(d.len())..]));
                    if stop > 0 {
                        self.pos.set(pos + stop);
                    }
                }
                return got.map(|v| (v, Some(own)));
            }
            self.pos.set(pos);
            self.hit_end = hit_end;
        }
        let later = unicode(self.enc) && matches!(self.reader, TextReader::Of(_));
        let keeps = !later
            || call_measured
                && (self.decoders_agree() || (self.reader == TextReader::Of(self.enc) && self.measured(self.enc)));
        if unicode(self.enc) && self.reader == TextReader::Unset {
            self.reader = if call_measured && self.measured(self.enc) {
                TextReader::Of(self.enc)
            } else {
                TextReader::Unknown
            };
        }
        // `read` still sees the kept decoder: the lifted switch refusal asks it.
        let got = read(self, false);
        // Where BC leaves the stream after a later read that raises is not measured.
        if !keeps || (later && got.is_err()) {
            self.reader = TextReader::Unknown;
        }
        got.map(|v| (v, None))
    }

    /// [`InState::read_text_as`] for `Read` into a Text or, with `code`, a Code, whose `read` answers the text and its count.
    pub(crate) fn read_counted_as(
        &mut self,
        call_measured: bool,
        code: bool,
        mut read: impl FnMut(&mut InState) -> Result<(String, usize), Signal>,
    ) -> Result<(String, usize), Signal> {
        // BC upper-cases and counts the Code; this read does neither, so no kept decoder serves a Code. A first read
        // into one still decides the decoder.
        let call_measured = call_measured && !(code && self.switched_from().is_some());
        let ((text, count), own) = self.read_text_as(call_measured, |s, _| read(s))?;
        // Two bytes per UTF-16 unit, or the UTF-8 bytes, plus the terminator's.
        let count = match own {
            None => count,
            Some(Encoding::Utf16) => text.encode_utf16().count() * 2 + 2,
            Some(_) => text.len() + 1,
        };
        Ok((text, count))
    }
}

#[cfg(test)]
#[path = "stream_text_reader_tests.rs"]
mod tests;

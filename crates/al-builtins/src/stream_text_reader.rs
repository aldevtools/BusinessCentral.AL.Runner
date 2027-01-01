//! The Unicode decoder an InStream variable keeps from its first text read (`TextReader`, `InState::kept_decoder`).
//!
//! `ReadText`, `Read(Text)`, `Read(Text, Length)` and `BigText.Read` of a UTF-8 or UTF-16 stream on a Blob remember that
//! encoding on the variable. A later `CreateInStream` of the same variable with the other of the two reads with the
//! remembered decoder and counts in the new encoding (assumption `instream-unicode-reader-kept`).
//! Not kept, so that the stream decodes as it says: `Read(Byte)`, `CopyStream`, the single-byte encodings, a variable
//! shared by `:=`, data that starts with a byte order mark, and a read the kept decoder would refuse.

use crate::native::Signal;
use crate::stream::{Encoding, InState};

/// What the variable behind a stream remembers of its text reads.
#[derive(Clone, Copy, Default, Debug, PartialEq, Eq)]
pub enum TextReader {
    #[default]
    Unset,
    Of(Encoding),
    /// `:=` shared the variable's stream: whose decoder a later read takes is not followed.
    Shared,
}

fn unicode(enc: Encoding) -> bool {
    matches!(enc, Encoding::Utf8 | Encoding::Utf16)
}

impl InState {
    /// What the stream that replaces `self` on a variable starts with.
    pub(crate) fn carried_reader(&self) -> TextReader {
        if self.shared_by_assign {
            TextReader::Shared
        } else {
            self.reader
        }
    }

    /// The decoder of an earlier read that a text read of this stream takes instead of the stream's own encoding.
    pub(crate) fn kept_decoder(&self) -> Option<Encoding> {
        let TextReader::Of(kept) = self.reader else {
            return None;
        };
        let applies = self.on_blob_field
            && unicode(self.enc)
            && kept != self.enc
            && !self.rest().is_empty()
            && !self.with_data(|d| d.starts_with(&[0xEF, 0xBB, 0xBF]) || d.starts_with(&[0xFF, 0xFE]));
        applies.then_some(kept)
    }

    /// Runs the text read `read` with the decoder the variable keeps, and remembers the decoder of a first read. Answers
    /// the read's result and, when a kept decoder served it, the stream's own encoding, which counts the bytes.
    pub(crate) fn read_text_as<T>(
        &mut self,
        mut read: impl FnMut(&mut InState) -> Result<T, Signal>,
    ) -> Result<(T, Option<Encoding>), Signal> {
        if let Some(kept) = self.kept_decoder() {
            let (own, pos) = (self.enc, self.pos.get());
            self.enc = kept;
            let got = read(self);
            self.enc = own;
            // A read the kept decoder refuses keeps the stream's own answer.
            if !matches!(got, Err(Signal::Unsupported(_))) {
                crate::assumptions::hit(crate::assumptions::Assumption::InstreamUnicodeReaderKept);
                return got.map(|v| (v, Some(own)));
            }
            self.pos.set(pos);
        }
        if self.on_blob_field && unicode(self.enc) && self.reader == TextReader::Unset {
            self.reader = TextReader::Of(self.enc);
        }
        read(self).map(|v| (v, None))
    }
}

/// The count `Read(Text)` answers in `own` for `text`: two bytes per UTF-16 unit, or the UTF-8 bytes, plus the terminator's.
pub(crate) fn read_count(own: Encoding, text: &str) -> usize {
    if own == Encoding::Utf16 {
        text.encode_utf16().count() * 2 + 2
    } else {
        text.len() + 1
    }
}

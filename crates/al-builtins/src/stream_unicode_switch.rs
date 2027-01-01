//! The refusal of a `ReadText` through the other of UTF-8 and UTF-16 than an earlier `ReadText` on the same written Blob used
//! (`InState::refuse_unicode_switch`, `BlobBuf::unicode_read`). Split from `stream.rs` to keep it under its size cap.

use crate::native::{Signal, unsupported};
use crate::stream::{Encoding, InState, Source};

impl InState {
    /// Remembers the encoding of a `ReadText` through a UTF-8 or UTF-16 stream on a Blob a stream wrote since it was last saved
    /// or fetched, and refuses one through the other of the two encodings after it. BC then does not decode as the new stream says: on the 7 bytes of a text written with no
    /// encoding, `ReadText` through a UTF-16 stream raises InvalidStreamData after one through a UTF-8 stream raised
    /// (corpus:"LT P175 Stream Written"/P175_Written_None P175_Written_None), where the same kind of bytes on a Blob read
    /// only as UTF-16 decode with the odd byte dropped (corpus:"LT StT Encodings" CrossEncodingWindowsToOthers
    /// `windows-as-utf16`); 13 UTF-8 bytes read through a UTF-16 stream after a UTF-8 one give the UTF-8 text
    /// (corpus:"LT P175 Stream Written"/P175_Written_Utf8), and 14 UTF-16 bytes through a UTF-8 stream after a UTF-16 one the UTF-16 text (corpus:"LT P175 Stream Written"/P175_Written_Utf16).
    /// Where the variable keeps the decoder of its first text read, `stream_text_reader` serves the read instead
    /// (assumption `instream-unicode-reader-kept`); for a fresh variable, and whether the write's encoding counts, not pinned.
    pub(crate) fn refuse_unicode_switch(&self) -> Result<(), Signal> {
        let Source::Live(b) = &self.source else {
            return Ok(());
        };
        if !matches!(self.enc, Encoding::Utf8 | Encoding::Utf16) {
            return Ok(());
        }
        let mut buf = b.borrow_mut();
        // Once the content was saved or fetched, each stream decodes as it says: E9 00 68 00 reads `éh` through a UTF-16 stream
        // after a UTF-8 one raised (corpus:"LT Y68 Small Tests" Q6_ReadText_Utf8_OfUtf16Bytes `e-acute utf16`, after Insert and CalcFields).
        if !buf.written {
            return Ok(());
        }
        match buf.unicode_read {
            Some(e) if e != self.enc => unsupported(
                "InStream.ReadText through a UTF-8 or UTF-16 stream on a Blob that an earlier ReadText read with the other of the two encodings (not pinned)",
            ),
            Some(_) => Ok(()),
            None => {
                buf.unicode_read = Some(self.enc);
                Ok(())
            }
        }
    }
}

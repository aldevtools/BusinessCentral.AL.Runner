//! `BigText.Read(InStream)` and `BigText.Write(OutStream)`: the whole text in the encoding of the stream.

use crate::native::{Signal, unsupported};
use crate::stream::{Encoding, InState, out_buf, with_in, write_best_fit, write_text_bytes};
use crate::value::Value;

/// `BigText.Read(InStream)`: the rest of the stream as text, in the stream's encoding, and the stream
/// is drained (corpus:"PE BigText Probe", probed on BC 27.5). A UTF-8 stream drops a
/// byte order mark (EF BB BF), a UTF-16 stream is little endian and drops FF FE, a Windows stream, and
/// a stream created without an encoding (MS-DOS, code page 437) keep a mark as characters.
/// A stream read part way, invalid UTF-8 and an odd UTF-16 length are not pinned.
pub(crate) fn read_all_text(stream: &mut Value) -> Result<String, Signal> {
    let read = |s: &mut InState, _| {
        let (enc, pos, len) = (s.enc, s.pos.get(), s.len());
        if pos != 0 && pos < len {
            return unsupported("BigText.Read of a stream that was read part way (not pinned)");
        }
        let bytes = s.drain();
        // .NET stands behind the first zero byte then (corpus PR 2641, GZipDotNet_CopyToOutStream_AfterBigTextUpToAZeroByte: the default
        // and a Windows stream).
        if matches!(enc, Encoding::MsDos | Encoding::Windows)
            && let Some(zero) = bytes.iter().position(|b| *b == 0)
        {
            crate::stream_borrowed::read_up_to(s, pos + zero + 1);
        }
        let body: &[u8] = match enc {
            Encoding::Utf8 if bytes.starts_with(&[0xEF, 0xBB, 0xBF]) => &bytes[3..],
            Encoding::Utf16 if bytes.starts_with(&[0xFF, 0xFE]) => &bytes[2..],
            // The text of a stream created without an encoding ends at the first NUL byte: the UTF-16 bytes `E4 00 AC 20 16 04`
            // read as one character (corpus:"LT BTW Tests"/Write_NonAscii_ExplicitEncodings, utf16.readlen).
            Encoding::MsDos => bytes.split(|b| *b == 0).next().unwrap_or(&[]),
            _ => &bytes[..],
        };
        match enc {
            // Bytes that are no UTF-8 raise the stream data error, as ReadText does (corpus pages/pages-xmlports-upload-members/
            // corpus:"LT P112 Xml Tests"/P112_Export_TriggerOrder, af379: the UTF-16 bytes of an export read through a UTF-8 stream).
            Encoding::Utf8 if std::str::from_utf8(body).is_err() => Err(crate::stream_read_len::invalid_data()),
            Encoding::Utf16 if body.len() % 2 != 0 => {
                unsupported("BigText.Read of a UTF-16 stream with an odd number of bytes (not pinned)")
            }
            // Every MS-DOS byte reads as `decode` gives (corpus:"STR ReadText MsDos High Bytes", corpus branch al-runtime-rs-staging-r6963).
            _ => Ok(s.decode(body)),
        }
    };
    with_in(Some(stream), |s| {
        let (text, _) = s.read_text_as(s.no_zero_byte_left(), read)?;
        Ok(text)
    })
}

/// `BigText.Write(OutStream)`: the text in the stream's encoding, appended at the stream's position like `WriteText`, so a stream
/// written to before takes the text after it and a later `WriteText` or `Write` goes after it
/// (corpus:"LT BTW Tests"/Write_AfterWriteText_SameStream, WriteText_AfterBigTextWrite_SameStream;
/// corpus:"LT StT BigText"/WriteToStreamAndRead, corpus:"LT StT BigText"/WriteReadLargeText). Pinned bytes: ASCII; for a default or MS-DOS stream
/// `84 B1 3F` for a-umlaut, euro sign and the Cyrillic zhe, for Windows `E4 80 3F`, for UTF-8 and UTF-16 the plain encoding of
/// the same three (corpus:"LT BTW Tests" Write_NonAscii_*). A character beyond those and the characters the other stream writes
/// pin (`Encoding::encode_pinned`) is refused.
pub(crate) fn write_bigtext(stream: &mut Value, text: &str) -> Result<(), Signal> {
    let (b, enc) = out_buf(Some(stream))?;
    // The characters `OutStream.Write(Text)` pins are written the same way, best fit included: é, ß, “, Ω, 中, a surrogate pair
    // and a no-break space on a default, MS-DOS, Windows and UTF-16 stream (corpus:"LT AU Edge Tests"/OtherChars, corpus:"LT AU Edge Tests"/BigText_Write_OtherChars_DefaultStream, corpus:"LT AU Edge Tests"/BigText_Write_OtherChars_WindowsStream, corpus:"LT AU Edge Tests"/BigText_Write_OtherChars_MSDosAndUtf16Stream,
    // BigText_Write_OtherChars_*).
    let text = write_best_fit(enc, text);
    if !enc.write_text_pinned(&text) {
        return unsupported("BigText.Write of a character whose bytes in this encoding are not pinned");
    }
    write_text_bytes(&b, &enc.encode(&text), &text);
    Ok(())
}

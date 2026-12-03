//! The decoder behind a decompressing `GZipStream` (`CopyTo`, Data Compression's `GZipDecompress`): what
//! .NET 8's `DeflateStream` gives and raises over zlib's gzip inflate (window bits 31), call by call. The bytes a caller
//! keeps are the output of every `Inflater.Inflate` call before the one that raises; the raising call's output is lost.
//! Each call gets the caller's buffer as output space and the bytes the stream read so far as input, so what is kept
//! follows from the deflate block layout and the buffer sizes, never from the kind of corruption.
//!
//! Pinned by tests/al-language/types/PZGzip.al (round trips, an empty stream, text that is not gzip, a stream cut in half),
//! tests/al-language/streams/blob-tempblob/GZipShortAndJoined.al (streams of 1 to 10 bytes, a corrupt first block, method
//! 99, a flipped byte, two members, bytes after a member) and GZipTrailerMismatch.al, GZipTrailerText1MB.al,
//! GZipTrailerSizes.al (the same folder): a wrong CRC32 or ISIZE keeps nothing up to 131072 decoded bytes, 131072 for
//! 131073 to 262143 (GZipTrailerSizes.al:191-205, :219-236), 917504 for 1 MB (GZipTrailerText1MB.al:189); stored blocks keep
//! the plain bytes inside the first 131072 or 1048576 input bytes (GZipTrailerSizes.al:269-270, GZipTrailerMismatch.al:318);
//! a corrupt byte in the middle (GZipTrailerText1MB.al:211, GZipTrailerMismatch.al:319); header fields and header errors
//! (GZipTrailerMismatch.al:440-446, :553-555, :604-607, :650-656); cut trailers (:507-511); two members (:360-362,
//! GZipTrailerSizes.al:303-304).
//!
//! The assumption `gzip-decompress-shapes` (corpus PR 1888, GZipHeaderShapes.al and GZipDotNetHeaderShapes.al) marks what
//! only that probe measures: streams of 1 to 9 bytes the pinned corpus does not list, and raises before the member gave
//! output that the pinned cells above do not cover (`raise_pin`). A raise after the member gave output in a member without
//! a plain header, in a second or later member, or of a header kind no cell measured, is refused.
//!
//! What a decompressing `GZipStream` decodes and raises, by .NET 8's `DeflateStream` call pattern over zlib's gzip
//! inflate. Entry point: `copy_to`.

use al_builtins::native::{Signal, unsupported};
use flate2::{Decompress, FlushDecompress, Status};

/// zlib's window bits for a gzip-only stream are 16 + 15 (.NET's `GZip_DefaultWindowBits`, 31).
const WINDOW_BITS: u8 = 15;
/// The gzip header without its optional fields.
const HEADER_LEN: usize = 10;
/// What a `GZipStream` decoded before it ended or raised.
#[derive(Debug, PartialEq, Eq)]
pub(super) struct Decoded {
    /// The output of every `Inflate` call that did not raise, in order.
    pub(super) bytes: Vec<u8>,
    /// The last call raised InvalidData (zlib's `Z_DATA_ERROR`).
    pub(super) raised: bool,
}

/// The error of `GZipStream.CopyTo` over data zlib rejects (PZGzip.al:201-205, GZipShortAndJoined.al:174, :234-236,
/// GZipTrailerMismatch.al:240).
pub(super) fn invalid_data<T>() -> Result<T, Signal> {
    al_builtins::native::raise(
        "A call to System.IO.Compression.GZipStream.CopyTo failed with this message: The archive entry was compressed using an unsupported compression method.",
        "DotNetInvoke:InvalidData",
    )
}

/// zlib's `Z_DATA_ERROR`: .NET raises InvalidData "The archive entry was compressed using an unsupported compression method."
struct DataError;

/// .NET 8's `System.IO.Compression.Inflater` over one gzip stream: the input it holds, whether it finished, and the members
/// it started after the first.
struct Inflater<'a> {
    z: Decompress,
    input: &'a [u8],
    finished: bool,
    member: usize,
    calls_in_member: usize,
    /// What the member being decoded gave before the last `Inflate` call.
    out_before: u64,
    /// Stream bytes zlib used so far, over every member.
    used: usize,
    /// Where the member being decoded starts in the stream.
    member_start: usize,
}

impl<'a> Inflater<'a> {
    fn new() -> Self {
        Inflater {
            z: Decompress::new_gzip(WINDOW_BITS),
            input: &[],
            finished: false,
            member: 1,
            calls_in_member: 0,
            out_before: 0,
            used: 0,
            member_start: 0,
        }
    }

    /// `NeedsInput`: zlib holds no input.
    fn needs_input(&self) -> bool {
        self.input.is_empty()
    }

    /// `SetInput`: an empty chunk changes nothing; any other clears `Finished`.
    fn set_input(&mut self, chunk: &'a [u8]) {
        if !chunk.is_empty() {
            self.input = chunk;
            self.finished = false;
        }
    }

    /// One `Inflate` call with `space` bytes of output: the bytes it gives. At the end of a member with input left that
    /// starts `1F` (and `8B` when there is a second byte), zlib starts over on it (`ResetStreamForLeftoverInput`); other
    /// input left over is ignored.
    fn inflate(&mut self, space: usize) -> Result<Vec<u8>, DataError> {
        let mut out = vec![0; space];
        let (in_before, out_before) = (self.z.total_in(), self.z.total_out());
        self.calls_in_member += 1;
        self.out_before = out_before;
        let status = self.z.decompress(self.input, &mut out, FlushDecompress::None);
        let used = (self.z.total_in() - in_before) as usize;
        self.input = &self.input[used..];
        self.used += used;
        out.truncate((self.z.total_out() - out_before) as usize);
        if status.map_err(|_| DataError)? == Status::StreamEnd {
            self.finished = self.needs_input() || !self.starts_member();
            if !self.finished {
                self.z = Decompress::new_gzip(WINDOW_BITS);
                self.member += 1;
                self.calls_in_member = 0;
                self.member_start = self.used;
            }
        }
        Ok(out)
    }

    fn starts_member(&self) -> bool {
        self.input[0] == 0x1f && self.input.get(1).is_none_or(|b| *b == 0x8b)
    }
}

fn plain_header(bytes: &[u8]) -> bool {
    bytes.len() >= HEADER_LEN && bytes[..4] == [0x1f, 0x8b, 8, 0]
}

/// The evidence behind an answer of the decoder.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Pin {
    /// A cell of the pinned corpus.
    Corpus,
    /// Only the cells of corpus PR 1888: the answer marks `gzip-decompress-shapes`.
    Probe,
}

/// The streams shorter than a gzip header that the pinned corpus measures: GZipShortAndJoined.al:115-175 and
/// GZipTrailerMismatch.al:612-656.
const PINNED_SHORT: [&[u8]; 13] = [
    &[0x1f],
    &[0x41],
    &[0x1f, 0x8b],
    &[0x1f, 0x8b, 8, 0, 0],
    &[1, 2, 3, 4, 5],
    &[0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0],
    &[0x1f, 0x8b, 8],
    &[0x1f, 0x8b, 99],
    &[0x1f, 0x8b, 0],
    &[0x1f, 0x8b, 8, 0],
    &[0x1f, 0x8b, 99, 0],
    &[0x1f, 0x8b, 8, 8],
    &[0x1f, 0x8b, 8, 0xe0],
];

/// The flag bytes of the members with one named field whose wrong trailer GZipTrailerMismatch.al:410-446 measures in an
/// 83-byte member: FEXTRA, FNAME, FCOMMENT.
const ONE_FIELD_FLAGS: [u8; 3] = [0x04, 0x08, 0x10];

/// `GZipStream.CopyTo` with a buffer of `buffer` bytes (what `ArrayPool<byte>.Shared.Rent` gave for the size asked):
/// the wrapped stream is read `buffer` bytes at a time, and each chunk is inflated into the buffer until zlib needs input
/// or the stream finished (`DeflateStream.CopyToStream.Write`).
pub(super) fn copy_to(stream: &[u8], buffer: usize) -> Result<Decoded, Signal> {
    let mut inf = Inflater::new();
    let mut bytes = Vec::new();
    for chunk in stream.chunks(buffer) {
        inf.set_input(chunk);
        while !inf.finished {
            let out = match inf.inflate(buffer) {
                Ok(out) => out,
                Err(DataError) => {
                    let Some(pin) = raise_pin(&inf, stream, buffer) else {
                        return unsupported(
                            "GZipStream decompression that raises after the member gave output in a member without a plain header or in a later member, or at a header no probe measured: what BC keeps before its error is not pinned",
                        );
                    };
                    mark(pin);
                    return Ok(Decoded { bytes, raised: true });
                }
            };
            if !out.is_empty() {
                bytes.extend(out);
            } else if inf.needs_input() {
                break;
            }
        }
    }
    if (1..HEADER_LEN).contains(&stream.len()) {
        mark(short_pin(stream));
    }
    Ok(Decoded { bytes, raised: false })
}

fn mark(pin: Pin) {
    if pin == Pin::Probe {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GZipDecompressShapes);
    }
}

/// A stream shorter than a gzip header: pinned when the corpus lists it; every other one GZipHeaderShapes.al:115-175
/// (corpus PR 1888) measures by kind: not `1F 8B`, a header prefix, a rejected method or flag byte.
fn short_pin(stream: &[u8]) -> Pin {
    if PINNED_SHORT.contains(&stream) { Pin::Corpus } else { Pin::Probe }
}

/// What covers the raise of the call `inf` just made over `stream`, read `buffer` bytes at a time; `None` when no cell
/// measures it. A raise before the member gave output keeps the members before it at any stream length: the first call
/// reads only the start of the member (GZipHeaderShapes.al:37-82, :244-293).
fn raise_pin(inf: &Inflater, stream: &[u8], buffer: usize) -> Option<Pin> {
    if stream.len() < HEADER_LEN {
        return Some(short_pin(stream));
    }
    let member = &stream[inf.member_start..];
    let quiet = inf.out_before == 0;
    let one_chunk = stream.len() <= buffer;
    match (inf.member, quiet) {
        // A plain first member at any size and layout: GZipTrailerMismatch.al, GZipTrailerText1MB.al, GZipTrailerSizes.al,
        // a bad first block :583-607 (FF, 07, stored lengths). A first block of type 3 that is not the last (FE, 06):
        // GZipHeaderShapes.al:99-110.
        (1, _) if plain_header(member) => {
            Some(if quiet && member.get(HEADER_LEN).map(|b| b & 0x07) == Some(0x06) { Pin::Probe } else { Pin::Corpus })
        }
        (1, true) => header_error_pin(member).or_else(|| {
            // GZipTrailerMismatch.al:410-446: a wrong trailer after one named field, in the first call over one chunk.
            (inf.calls_in_member == 1 && one_chunk && member[2] == 8 && ONE_FIELD_FLAGS.contains(&member[3]))
                .then_some(Pin::Corpus)
        }),
        // GZipTrailerMismatch.al:360-362, GZipTrailerSizes.al:303-304: a plain second member raises in one input chunk.
        // After a first member longer than one chunk, or as a third member: GZipHeaderShapes.al:261-289.
        (m, true) if plain_header(member) => Some(if m == 2 && one_chunk { Pin::Corpus } else { Pin::Probe }),
        // A header error in a second or later member, also a tail of 4 to 9 bytes: GZipHeaderShapes.al:180-207, :212-223,
        // :244-293, :294-305.
        (_, true) => header_error_pin(member).map(|_| Pin::Probe),
        _ => None,
    }
}

/// What covers a header error at the start of `member`, by the header byte zlib rejects; `None` for a header no cell
/// measures an error of.
fn header_error_pin(member: &[u8]) -> Option<Pin> {
    if member.get(..2) != Some(&[0x1f, 0x8b]) {
        // Text that is not gzip (PZGzip.al:201-205).
        return Some(Pin::Corpus);
    }
    match (member.get(2), member.get(3)) {
        // Method 99: GZipShortAndJoined.al:220-236, GZipTrailerMismatch.al:540-555.
        (Some(99), _) => Some(Pin::Corpus),
        // Reserved flags E0: GZipTrailerMismatch.al:650-656; 20, 40, 80: GZipHeaderShapes.al:51-94.
        (Some(8), Some(0xe0)) => Some(Pin::Corpus),
        (Some(8), Some(flags)) if flags & 0xe0 != 0 => Some(Pin::Probe),
        // FHCRC with a header CRC of 00 00: GZipTrailerMismatch.al:437-446 (and over 131072 bytes, GZipHeaderShapes.al:62);
        // another wrong CRC is served from those cells.
        (Some(8), Some(0x02)) => match member.get(HEADER_LEN..HEADER_LEN + 2)? {
            [0, 0] => Some(Pin::Corpus),
            stored if stored != header_crc(&member[..HEADER_LEN]) => Some(Pin::Probe),
            _ => None,
        },
        _ => None,
    }
}

/// The low 16 bits of the CRC32 of a gzip header, little-endian (RFC 1952 FHCRC).
fn header_crc(header: &[u8]) -> [u8; 2] {
    let mut crc = flate2::Crc::new();
    crc.update(header);
    (crc.sum() as u16).to_le_bytes()
}

#[cfg(test)]
#[path = "gzip_inflate_tests.rs"]
mod tests;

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
//! Not measured, so a raise there is refused (a stream that decodes keeps main's answer): a first member with header flags
//! whose error is not raised by the first call over a one-chunk stream (GZipTrailerMismatch.al:440-446 measures an 83-byte
//! member); an error in a third or later member, in a second member that does not start `1F 8B 08 00` with its whole header,
//! or anywhere but the first call after the second member starts, or in a stream longer than one input chunk.
//! Fewer than 10 bytes after a member that zlib rejects are ignored: no probe measured them (al-runner issue 10202).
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
    /// The member being decoded started with `1F 8B 08 00` and its whole 10-byte header in the input it was reset over.
    plain_header: bool,
    calls_in_member: usize,
    /// Stream bytes zlib used so far, over every member.
    used: usize,
    /// Where the member being decoded starts in the stream.
    member_start: usize,
}

impl<'a> Inflater<'a> {
    fn new(stream: &[u8]) -> Self {
        Inflater {
            z: Decompress::new_gzip(WINDOW_BITS),
            input: &[],
            finished: false,
            member: 1,
            plain_header: plain_header(stream),
            calls_in_member: 0,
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
                self.plain_header = plain_header(self.input);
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

/// `GZipStream.CopyTo` with a buffer of `buffer` bytes (what `ArrayPool<byte>.Shared.Rent` gave for the size asked):
/// the wrapped stream is read `buffer` bytes at a time, and each chunk is inflated into the buffer until zlib needs input
/// or the stream finished (`DeflateStream.CopyToStream.Write`).
pub(super) fn copy_to(stream: &[u8], buffer: usize) -> Result<Decoded, Signal> {
    let mut inf = Inflater::new(stream);
    let mut bytes = Vec::new();
    for chunk in stream.chunks(buffer) {
        inf.set_input(chunk);
        while !inf.finished {
            let out = match inf.inflate(buffer) {
                Ok(out) => out,
                Err(DataError) => return measured_raise(&inf, stream.len(), buffer, bytes),
            };
            if !out.is_empty() {
                bytes.extend(out);
            } else if inf.needs_input() {
                break;
            }
        }
    }
    Ok(Decoded { bytes, raised: false })
}

/// The raise of the call `inf` just made over a stream of `len` bytes read `buffer` at a time, with the `bytes` before it
/// kept, when its shape is measured.
fn measured_raise(inf: &Inflater, len: usize, buffer: usize, bytes: Vec<u8>) -> Result<Decoded, Signal> {
    if inf.member >= 2 && len - inf.member_start < HEADER_LEN {
        // 4 to 9 bytes after a member that start `1F 8B` and that zlib rejects: no probe measured them (al-runner issue 10202,
        // "bytes after a valid member"), so they stay ignored, as GZipShortAndJoined.al:312-343 ignores bytes after a
        // member that do not start another one: the members before them, no error.
        return Ok(Decoded { bytes, raised: false });
    }
    let one_chunk = len <= buffer;
    let first_call = inf.member == 1 && inf.calls_in_member == 1;
    let measured = match inf.member {
        // GZipTrailerMismatch.al:440-446: header fields (and their errors) only on a member whose error the first call
        // over the whole stream raises; a member with a plain header at any size and layout (the rest of the pins).
        1 => inf.plain_header || (first_call && one_chunk),
        // GZipTrailerMismatch.al:360-362, GZipTrailerSizes.al:303-304: the second member raises in the first call after it
        // started, all in one input chunk; the first member's bytes are kept.
        2 => inf.plain_header && inf.calls_in_member == 1 && one_chunk,
        _ => false,
    };
    if !measured {
        return unsupported(
            "GZipStream decompression that raises in a member with header flags, a later member or a later input chunk: what BC keeps before its error is not pinned",
        );
    }
    Ok(Decoded { bytes, raised: true })
}

#[cfg(test)]
#[path = "gzip_inflate_tests.rs"]
mod tests;

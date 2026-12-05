//! The decoder behind a decompressing `GZipStream` (`CopyTo`, Data Compression's `GZipDecompress`): what
//! .NET 8's `DeflateStream` gives and raises over zlib's gzip inflate (window bits 31), call by call. The bytes a caller
//! keeps are the output of every `Inflater.Inflate` call before the one that raises; the raising call's output is lost.
//! Each call gets the caller's buffer as output space and the bytes the stream read so far as input, so what is kept
//! follows from the deflate block layout and the buffer sizes, never from the kind of corruption.
//!
//! Pinned by corpus:"PZ Gzip Probe" (round trips, an empty stream, text that is not gzip, a stream cut in half),
//! corpus:"LT P170 GZip Edges" (streams of 1 to 10 bytes, a corrupt first block, method
//! 99, a flipped byte, two members, bytes after a member) and corpus:"GZZ GZip Trailer", corpus:"GZZ GZip Trailer Text 1MB",
//! corpus:"GZZ GZip Trailer Sizes" (the same folder): a wrong CRC32 or ISIZE keeps nothing up to 131072 decoded bytes, 131072 for
//! 131073 to 262143 (corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TrailerWrong_Size163840, corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TrailerWrong_MoreSizes, corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TrailerWrong_MoreSizes2), 917504 for 1 MB (corpus:"GZZ GZip Trailer Text 1MB"/GZipDecompress_TrailerWrong_Size1MB); stored blocks keep
//! the plain bytes inside the first 131072 or 1048576 input bytes (corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_NoiseSizes_CrcWrong, corpus:"GZZ GZip Trailer"/GZipDecompress_Noise1MB_TrailerAndMiddle);
//! a corrupt byte in the middle (corpus:"GZZ GZip Trailer Text 1MB"/GZipDecompress_Pattern1MB_MiddleCorrupt, corpus:"GZZ GZip Trailer"/GZipDecompress_Noise1MB_TrailerAndMiddle); header fields and header errors
//! (corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer, corpus:"GZZ GZip Trailer"/GZipDecompress_Method99_HeaderShapes, corpus:"GZZ GZip Trailer"/GZipDecompress_CorruptFirstBlock_Shapes, corpus:"GZZ GZip Trailer"/GZipDecompress_ThreeAndFourByteStreams); cut trailers (corpus:"GZZ GZip Trailer"/GZipDecompress_CutInsideTrailer); two members (corpus:"GZZ GZip Trailer"/GZipDecompress_TwoMembers_SecondCrcWrong,
//! corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TwoMembers_LargeFirst_SecondCrcWrong).
//!
//! The assumption `gzip-decompress-shapes` (corpus PR 1888 at e63eee813, GZipHeaderShapes.al and
//! GZipDotNetHeaderShapes.al) marks what only that probe measures: the streams of 1 to 9 bytes it lists by kind
//! (`short_pin`), and raises before the member gave output that the pinned cells above do not cover (`raise_cover`):
//! every header zlib rejects raises in the first call of its member, keeping the members before it (`header_fault`). A
//! header error no cell measures (a method other than 0, 7, 8, 9 and 99; a wrong header CRC after more than one of
//! FEXTRA, FNAME and FCOMMENT) keeps main's answer, unmarked (`mains_answer`), except when a later tail or member that a
//! cell measures as an error follows it: refused, because BC raises either way and the bytes kept are not measured. A
//! raise after the member gave output in a member without a plain header or in a second or later member, and a short
//! stream no cell lists, are refused.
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

/// The error of `GZipStream.CopyTo` over data zlib rejects (corpus:"PZ Gzip Probe"/GZip_Decompress_InvalidInput, corpus:"LT P170 GZip Edges"/P170_GZip_ShortStreams, corpus:"LT P170 GZip Edges"/P170_GZip_ValidHeaderThenGarbage,
/// corpus:"GZZ GZip Trailer"/GZipDecompress_TrailerWrong_Size0).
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
    /// Main's answer for a header no cell measures (docs/probes-needed.md, "GZip header shapes no probe measured"), kept until a probe does.
    Main,
}

/// What covers a raise.
enum Cover {
    Served(Pin),
    /// A header error of a kind no cell measures: main's answer stands (`mains_answer`).
    UnmeasuredHeader,
    Unmeasured,
}

/// One run of the decoder over a stream: a served answer, or a header error at `start` that no cell measures, with the
/// bytes kept before it.
enum Run {
    Served(Decoded, Pin),
    UnmeasuredHeader { start: usize, kept: Vec<u8> },
}

/// The streams shorter than a gzip header that the pinned corpus measures: corpus:"LT P170 GZip Edges"/P170_GZip_ShortStreams and
/// corpus:"GZZ GZip Trailer"/GZipDecompress_ThreeAndFourByteStreams.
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

/// The flag bytes of the members with one named field whose wrong trailer corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer measures in an
/// 83-byte member: FEXTRA, FNAME, FCOMMENT.
const ONE_FIELD_FLAGS: [u8; 3] = [0x04, 0x08, 0x10];

/// The flag bytes without reserved bits of a short header prefix after method 8 that GZipHeaderShapes.al:99-113,
/// :151-195 (corpus PR 1888) and the pinned short streams measure: none or one optional field.
const SHORT_PREFIX_FLAGS: [u8; 5] = [0x00, 0x02, 0x04, 0x08, 0x10];

/// The methods other than 8 whose header GZipHeaderShapes.al:512-573 and the pinned cells measure as an error.
const REJECTED_METHODS: [u8; 4] = [0, 7, 9, 99];

/// The message of a refusal: a stream shape no cell measures.
const UNMEASURED: &str = "GZipStream decompression of a stream shape no corpus cell measures (a raise after the member gave output in a member without a plain header or in a later member, a header no probe measured, or a short stream no probe lists): what BC keeps before its error is not pinned";

/// `GZipStream.CopyTo` with a buffer of `buffer` bytes (what `ArrayPool<byte>.Shared.Rent` gave for the size asked).
pub(super) fn copy_to(stream: &[u8], buffer: usize) -> Result<Decoded, Signal> {
    let (decoded, pin) = answer(stream, buffer)?;
    if pin == Pin::Probe {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GZipDecompressShapes);
    }
    Ok(decoded)
}

/// The answer over `stream` and its evidence; main's answer at a header no cell measures.
fn answer(stream: &[u8], buffer: usize) -> Result<(Decoded, Pin), Signal> {
    match run(stream, buffer)? {
        Run::Served(decoded, pin) => Ok((decoded, pin)),
        Run::UnmeasuredHeader { start, kept } => mains_answer(stream, buffer, start, kept),
    }
}

/// Main's answer at a header error of a kind no cell measures, in the member at `start`: main left bytes after a member
/// alone when there were fewer than a header's 10, and decoded a member of method 8 whatever its header CRC. So the
/// stream decodes as one with that header repaired; main refused every raise there.
fn mains_answer(stream: &[u8], buffer: usize, start: usize, kept: Vec<u8>) -> Result<(Decoded, Pin), Signal> {
    if start > 0 && stream.len() - start < HEADER_LEN {
        return Ok((
            Decoded {
                bytes: kept,
                raised: false,
            },
            Pin::Main,
        ));
    }
    let Some(repaired) = repaired_header(stream, start) else {
        return unsupported(UNMEASURED);
    };
    match answer(&repaired, buffer)? {
        (decoded, _) if !decoded.raised => Ok((decoded, Pin::Main)),
        _ => unsupported(UNMEASURED),
    }
}

/// `stream` with the member at `start` given its right header CRC; `None` when the member's method is not 8. Its only
/// method-8 caller is a wrong header CRC (`Fault::Unmeasured` needs FHCRC), so the bytes after the fields are the CRC.
fn repaired_header(stream: &[u8], start: usize) -> Option<Vec<u8>> {
    let mut out = stream.to_vec();
    let member = &mut out[start..];
    if member.get(2) != Some(&8) {
        return None;
    }
    if let Some(at) = header_end(member) {
        let crc = header_crc(&member[..at]);
        if let Some(field) = member.get_mut(at..at + 2) {
            field.copy_from_slice(&crc);
        }
    }
    Some(out)
}

/// .NET's `DeflateStream.CopyToStream.Write`: the wrapped stream is read `buffer` bytes at a time, and each chunk is
/// inflated into the buffer until zlib needs input or the stream finished.
fn run(stream: &[u8], buffer: usize) -> Result<Run, Signal> {
    let mut inf = Inflater::new();
    let mut bytes = Vec::new();
    for chunk in stream.chunks(buffer) {
        inf.set_input(chunk);
        while !inf.finished {
            let out = match inf.inflate(buffer) {
                Ok(out) => out,
                Err(DataError) => {
                    return match raise_cover(&inf, stream, buffer) {
                        Cover::Served(pin) => Ok(Run::Served(Decoded { bytes, raised: true }, pin)),
                        Cover::UnmeasuredHeader => Ok(Run::UnmeasuredHeader {
                            start: inf.member_start,
                            kept: bytes,
                        }),
                        Cover::Unmeasured => unsupported(UNMEASURED),
                    };
                }
            };
            if !out.is_empty() {
                bytes.extend(out);
            } else if inf.needs_input() {
                break;
            }
        }
    }
    let pin = if (1..HEADER_LEN).contains(&stream.len()) {
        let Some(pin) = short_pin(stream) else {
            return unsupported(UNMEASURED);
        };
        pin
    } else {
        Pin::Corpus
    };
    Ok(Run::Served(Decoded { bytes, raised: false }, pin))
}

/// A stream shorter than a gzip header: pinned when the corpus lists it; else measured by GZipHeaderShapes.al:99-195,
/// :575-605 (corpus PR 1888) when it is one byte, does not start `1F 8B`, ends after the method byte, or is a header
/// prefix of method 8 with a flag byte of `SHORT_PREFIX_FLAGS` or with reserved bits, or of method 41 or
/// `REJECTED_METHODS`. `None` for every other one (main refused them all).
fn short_pin(stream: &[u8]) -> Option<Pin> {
    if PINNED_SHORT.contains(&stream) {
        return Some(Pin::Corpus);
    }
    let measured = match stream {
        [_] | [0x1f, 0x8b, _] => true,
        [0x1f, 0x8b, 8, flags, ..] => SHORT_PREFIX_FLAGS.contains(flags) || flags & 0xe0 > 0,
        [0x1f, 0x8b, method, ..] => *method == 0x41 || REJECTED_METHODS.contains(method),
        _ => true,
    };
    measured.then_some(Pin::Probe)
}

/// What covers the raise of the call `inf` just made over `stream`, read `buffer` bytes at a time. A raise before the
/// member gave output keeps the members before it at any stream length: the first call reads only the start of the
/// member (GZipHeaderShapes.al:53-98, :260-309, :371-545, :607-651).
fn raise_cover(inf: &Inflater, stream: &[u8], buffer: usize) -> Cover {
    if stream.len() < HEADER_LEN {
        return short_pin(stream).map_or(Cover::Unmeasured, Cover::Served);
    }
    let member = &stream[inf.member_start..];
    let quiet = inf.out_before == 0;
    let one_chunk = stream.len() <= buffer;
    match (inf.member, quiet) {
        // A plain first member at any size and layout: corpus:"GZZ GZip Trailer", corpus:"GZZ GZip Trailer Text 1MB", corpus:"GZZ GZip Trailer Sizes",
        // a bad first block :583-607 (FF, 07, stored lengths). A first block of type 3 that is not the last (FE, 06):
        // GZipHeaderShapes.al:115-126.
        (1, _) if plain_header(member) => {
            Cover::Served(if quiet && member.get(HEADER_LEN).map(|b| b & 0x07) == Some(0x06) {
                Pin::Probe
            } else {
                Pin::Corpus
            })
        }
        (1, true) => match header_fault(member) {
            Fault::Measured(pin) => Cover::Served(pin),
            Fault::Unmeasured => Cover::UnmeasuredHeader,
            // corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer: a wrong trailer after one named field, in the first call over one chunk.
            Fault::None if inf.calls_in_member == 1 && one_chunk && ONE_FIELD_FLAGS.contains(&member[3]) => {
                Cover::Served(Pin::Corpus)
            }
            Fault::None => Cover::Unmeasured,
        },
        // corpus:"GZZ GZip Trailer"/GZipDecompress_TwoMembers_SecondCrcWrong, corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TwoMembers_LargeFirst_SecondCrcWrong: a plain second member raises in one input chunk.
        // After a first member longer than one chunk, or as a third member: GZipHeaderShapes.al:277-305.
        (m, true) if plain_header(member) => Cover::Served(if m == 2 && one_chunk { Pin::Corpus } else { Pin::Probe }),
        // A header error in a second or later member, also a tail of 4 to 9 bytes: GZipHeaderShapes.al:196-239, :260-321,
        // :416-445, :464-478, :496-510, :529-573, :622-651.
        (_, true) => match header_fault(member) {
            Fault::Measured(_) => Cover::Served(Pin::Probe),
            Fault::Unmeasured => Cover::UnmeasuredHeader,
            Fault::None => Cover::Unmeasured,
        },
        _ => Cover::Unmeasured,
    }
}

/// The header error at the start of a member.
enum Fault {
    /// A header error a cell measures, of a first member.
    Measured(Pin),
    /// A header error no cell measures: a method other than 0, 7, 8, 9 and 99, a wrong header CRC after more than one
    /// of FEXTRA, FNAME and FCOMMENT.
    Unmeasured,
    /// The header has no error.
    None,
}

/// The header error at the start of `member` that zlib rejects, by the header byte it reads.
fn header_fault(member: &[u8]) -> Fault {
    match member {
        // Method 99: corpus:"LT P170 GZip Edges"/P170_GZip_ValidHeaderThenGarbage, corpus:"GZZ GZip Trailer"/GZipDecompress_Method99_HeaderShapes.
        [0x1f, 0x8b, 99, ..] => Fault::Measured(Pin::Corpus),
        // Methods 00, 07, 09: GZipHeaderShapes.al:512-573.
        [0x1f, 0x8b, method, ..] if REJECTED_METHODS.contains(method) => Fault::Measured(Pin::Probe),
        // Reserved flags E0: corpus:"GZZ GZip Trailer"/GZipDecompress_ThreeAndFourByteStreams.
        [0x1f, 0x8b, 8, 0xe0, ..] => Fault::Measured(Pin::Corpus),
        // Any other flag byte with reserved bits, alone, together and with other flags: GZipHeaderShapes.al:67-113,
        // :371-445, :560-573, :591-605.
        [0x1f, 0x8b, 8, flags, ..] if flags & 0xe0 > 0 => Fault::Measured(Pin::Probe),
        [0x1f, 0x8b, 8, flags, ..] if flags & 0x02 == 0x02 => {
            let Some(at) = header_end(member) else {
                return Fault::None;
            };
            match member.get(at..at + 2) {
                // The right header CRC decodes, also after one named field: GZipHeaderShapes.al:447-510.
                Some(stored) if stored == header_crc(&member[..at]) => Fault::None,
                // FHCRC with a header CRC of 00 00: corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer (over 131072 bytes, GZipHeaderShapes.al:78).
                Some([0, 0]) if *flags == 0x02 => Fault::Measured(Pin::Corpus),
                // A wrong header CRC (00 00, 12 34, FF FF, 26 1D, 1D 00) after none or one named field:
                // GZipHeaderShapes.al:447-510.
                Some(_) if (flags & 0x1c).count_ones() <= 1 => Fault::Measured(Pin::Probe),
                Some(_) => Fault::Unmeasured,
                None => Fault::None,
            }
        }
        [0x1f, 0x8b, 8, ..] => Fault::None,
        [0x1f, 0x8b, ..] => Fault::Unmeasured,
        // Text that is not gzip (corpus:"PZ Gzip Probe"/GZip_Decompress_InvalidInput).
        _ => Fault::Measured(Pin::Corpus),
    }
}

/// Where the header CRC of `member` starts: after its fixed 10 bytes and the FEXTRA, FNAME and FCOMMENT fields its flag
/// byte names (RFC 1952); `None` when the member ends first.
fn header_end(member: &[u8]) -> Option<usize> {
    let flags = member[3];
    let mut at = HEADER_LEN;
    if flags & 0x04 == 0x04 {
        at += 2 + u16::from_le_bytes([*member.get(at)?, *member.get(at + 1)?]) as usize;
    }
    for bit in [0x08, 0x10] {
        if flags & bit == bit {
            at += member.get(at..)?.iter().position(|b| *b == 0)? + 1;
        }
    }
    (at <= member.len()).then_some(at)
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

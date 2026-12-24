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
//! 131073 to 262143 (GZipTrailerSizes.al:191-205, :219-236), 917504 for 1 MB (GZipTrailerText1MB.al:189); stored blocks keep
//! the plain bytes inside the first 131072 or 1048576 input bytes (corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_NoiseSizes_CrcWrong, corpus:"GZZ GZip Trailer"/GZipDecompress_Noise1MB_TrailerAndMiddle);
//! a corrupt byte in the middle (corpus:"GZZ GZip Trailer Text 1MB"/GZipDecompress_Pattern1MB_MiddleCorrupt, corpus:"GZZ GZip Trailer"/GZipDecompress_Noise1MB_TrailerAndMiddle); header fields and header errors
//! (corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer, corpus:"GZZ GZip Trailer"/GZipDecompress_Method99_HeaderShapes, corpus:"GZZ GZip Trailer"/GZipDecompress_CorruptFirstBlock_Shapes, corpus:"GZZ GZip Trailer"/GZipDecompress_ThreeAndFourByteStreams); cut trailers (corpus:"GZZ GZip Trailer"/GZipDecompress_CutInsideTrailer); two members (corpus:"GZZ GZip Trailer"/GZipDecompress_TwoMembers_SecondCrcWrong,
//! corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TwoMembers_LargeFirst_SecondCrcWrong).
//!
//! Header errors and short streams: corpus:"GZip Header Shapes" and corpus:"GZip DotNet Header Shapes" (the same shapes with
//! a buffer of 4096 bytes). A stream of 1 to 9 bytes is served by kind (`short_stream`). Every header zlib rejects raises in the
//! first call of its member, keeping the members before it (`header_fault`, `raise_cover`). A header error no cell measures (a
//! method other than 0, 7, 8, 9 and 99; a wrong header CRC after more than one of FEXTRA, FNAME and FCOMMENT) keeps main's
//! answer (`mains_answer`), except when a later tail or member that a cell measures as an error follows it: refused, because BC
//! raises either way and the bytes kept are not measured. A raise after the member gave output in a member without a plain
//! header or in a second or later member, and a short stream no cell lists, are refused.
//!
//! `Reader` answers `GZipStream.Read` call by call over the same decoder (corpus:"GZip DotNet Bad Trailer"; `gzip_read`).
//!
//! What a decompressing `GZipStream` decodes and raises, by .NET 8's `DeflateStream` call pattern over zlib's gzip
//! inflate. Entry points: `copy_to`, `Reader`.

use al_builtins::native::{Signal, unsupported};
use flate2::{Decompress, FlushDecompress, Status};
use std::ops::Range;

/// zlib's window bits for a gzip-only stream are 16 + 15 (.NET's `GZip_DefaultWindowBits`, 31).
const WINDOW_BITS: u8 = 15;
/// The gzip header without its optional fields.
const HEADER_LEN: usize = 10;
/// `DeflateStream`'s own input buffer, which `Read` fills from the wrapped stream (stored blocks of 16384 bytes give at most
/// 8192 bytes a Read, the first 8177: corpus:"GZip DotNet Bad Trailer"/GZipDotNet_Stored131073_Crc0).
const READ_BUFFER: usize = 8192;

/// What a `CopyTo` writes before it ends or raises: one run per `Inflate` call that gave bytes, as .NET writes them.
#[derive(Debug, Default, PartialEq, Eq)]
pub(super) struct Copied {
    pub(super) runs: Vec<Vec<u8>>,
    /// The last call raised InvalidData.
    pub(super) raised: bool,
}

/// What a `GZipStream` decoded before it ended or raised.
#[derive(Debug, PartialEq, Eq)]
pub(super) struct Decoded {
    /// The output of every `Inflate` call that did not raise, in order.
    pub(super) bytes: Vec<u8>,
    /// The last call raised InvalidData (zlib's `Z_DATA_ERROR`).
    pub(super) raised: bool,
}

/// The error of `GZipStream.CopyTo` over data zlib rejects (corpus:"PZ Gzip Probe"/GZip_Decompress_InvalidInput, corpus:"LT P170 GZip Edges"/P170_GZip_ShortStreams, corpus:"LT P170 GZip Edges"/P170_GZip_ValidHeaderThenGarbage,
/// corpus:"GZZ GZip Trailer"/GZipDecompress_TrailerWrong_Size0), and of `GZipStream.Read` (corpus:"GZip DotNet Bad Trailer"/GZipDotNet_Size100_Crc0).
pub(super) fn invalid_data<T>(member: &str) -> Result<T, Signal> {
    al_builtins::native::raise(
        format!(
            "A call to System.IO.Compression.GZipStream.{member} failed with this message: The archive entry was compressed using an unsupported compression method."
        ),
        "DotNetInvoke:InvalidData",
    )
}

/// zlib's `Z_DATA_ERROR`: .NET raises InvalidData "The archive entry was compressed using an unsupported compression method."
/// It holds the bytes the call had written into the caller's buffer.
struct DataError(Vec<u8>);

/// .NET 8's `System.IO.Compression.Inflater` over one gzip stream: the input it holds, whether it finished, and the members
/// it started after the first.
struct Inflater {
    z: Decompress,
    /// The part of the stream zlib holds and has not used.
    input: Range<usize>,
    finished: bool,
    member: usize,
    calls_in_member: usize,
    /// What the member being decoded gave before the last `Inflate` call.
    out_before: u64,
    /// Where the member being decoded starts in the stream.
    member_start: usize,
}

impl Inflater {
    fn new() -> Self {
        Inflater {
            z: Decompress::new_gzip(WINDOW_BITS),
            input: 0..0,
            finished: false,
            member: 1,
            calls_in_member: 0,
            out_before: 0,
            member_start: 0,
        }
    }

    /// `NeedsInput`: zlib holds no input.
    fn needs_input(&self) -> bool {
        self.input.is_empty()
    }

    /// `SetInput`: an empty chunk changes nothing; any other clears `Finished`.
    fn set_input(&mut self, chunk: Range<usize>) {
        if !chunk.is_empty() {
            self.input = chunk;
            self.finished = false;
        }
    }

    /// One `Inflate` call over `stream` with `space` bytes of output: the bytes it gives. At the end of a member with input left that
    /// starts `1F` (and `8B` when there is a second byte), zlib starts over on it (`ResetStreamForLeftoverInput`); other
    /// input left over is ignored.
    fn inflate(&mut self, stream: &[u8], space: usize) -> Result<Vec<u8>, DataError> {
        let mut out = vec![0; space];
        let (in_before, out_before) = (self.z.total_in(), self.z.total_out());
        // A call before the first input reads nothing of the member.
        self.calls_in_member += usize::from(!self.needs_input());
        self.out_before = out_before;
        let status = (self.z).decompress(&stream[self.input.clone()], &mut out, FlushDecompress::None);
        self.input.start += (self.z.total_in() - in_before) as usize;
        out.truncate((self.z.total_out() - out_before) as usize);
        let Ok(status) = status else {
            return Err(DataError(out));
        };
        if status == Status::StreamEnd {
            self.finished = self.needs_input() || !starts_member(&stream[self.input.clone()]);
            if !self.finished {
                self.z = Decompress::new_gzip(WINDOW_BITS);
                self.member += 1;
                self.calls_in_member = 0;
                self.member_start = self.input.start;
            }
        }
        Ok(out)
    }
}

/// Whether zlib starts a member on `input` after the end of another.
pub(super) fn starts_member(input: &[u8]) -> bool {
    input.first() == Some(&0x1f) && input.get(1).is_none_or(|b| *b == 0x8b)
}

fn plain_header(bytes: &[u8]) -> bool {
    bytes.len() >= HEADER_LEN && bytes[..4] == [0x1f, 0x8b, 8, 0]
}

impl From<Decoded> for Copied {
    fn from(d: Decoded) -> Self {
        Copied {
            runs: vec![d.bytes],
            raised: d.raised,
        }
    }
}

/// What covers a raise.
enum Cover {
    /// A cell of the pinned corpus.
    Pinned,
    /// A header error of a kind no cell measures: main's answer stands (`mains_answer`).
    UnmeasuredHeader,
    Unmeasured,
}

/// One run of the decoder over a stream: a served answer, or a header error at `start` that no cell measures, with the
/// bytes kept before it.
enum Run {
    Served(Copied),
    UnmeasuredHeader { start: usize, kept: Vec<u8> },
}

/// The flag bytes of the members with one named field whose wrong trailer corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer measures in an
/// 83-byte member: FEXTRA, FNAME, FCOMMENT.
const ONE_FIELD_FLAGS: [u8; 3] = [0x04, FNAME, 0x10];
const FNAME: u8 = 0x08;

/// The flag bytes without reserved bits of a short header prefix after method 8 that corpus:"GZip Header Shapes"/GZipShape_FourByteFlags,
/// GZipShape_ShortHeaderPrefix and GZipShape_ShortHeaderOther measure: none or one optional field.
const SHORT_PREFIX_FLAGS: [u8; 5] = [0x00, 0x02, 0x04, 0x08, 0x10];

/// The methods other than 8 whose header corpus:"GZip Header Shapes"/GZipShape_FirstMethod and GZipShape_TailMethod measure as an error.
const REJECTED_METHODS: [u8; 4] = [0, 7, 9, 99];

/// The message of a refusal: a stream shape no cell measures.
const UNMEASURED: &str = "GZipStream decompression of a stream shape no corpus cell measures (a raise after the member gave output in a member without a plain header or in a later member, a header no probe measured, or a short stream no probe lists): what BC keeps before its error is not pinned";

/// `GZipStream.CopyTo` with a buffer of `buffer` bytes (what `ArrayPool<byte>.Shared.Rent` gave for the size asked); main's
/// answer at a header no cell measures.
pub(super) fn copy_to(stream: &[u8], buffer: usize) -> Result<Decoded, Signal> {
    match run(&mut Inflater::new(), stream, 0, buffer)? {
        Run::Served(copied) => Ok(Decoded {
            bytes: copied.runs.concat(),
            raised: copied.raised,
        }),
        Run::UnmeasuredHeader { start, kept } => mains_answer(stream, buffer, start, kept),
    }
}

/// Main's answer at a header error of a kind no cell measures, in the member at `start`: main left bytes after a member
/// alone when there were fewer than a header's 10, and decoded a member of method 8 whatever its header CRC. So the
/// stream decodes as one with that header repaired; main refused every raise there.
fn mains_answer(stream: &[u8], buffer: usize, start: usize, kept: Vec<u8>) -> Result<Decoded, Signal> {
    if start > 0 && stream.len() - start < HEADER_LEN {
        return Ok(Decoded {
            bytes: kept,
            raised: false,
        });
    }
    let Some(repaired) = repaired_header(stream, start) else {
        return unsupported(UNMEASURED);
    };
    let decoded = copy_to(&repaired, buffer)?;
    if decoded.raised {
        return unsupported(UNMEASURED);
    }
    Ok(decoded)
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

/// .NET's `DeflateStream.CopyToStream`: what `inf` still holds is inflated, then the wrapped stream is read `buffer` bytes at
/// a time from `next` on, and each chunk is inflated into the buffer until zlib needs input or the stream finished.
fn run(inf: &mut Inflater, stream: &[u8], mut next: usize, buffer: usize) -> Result<Run, Signal> {
    let mut runs = Vec::new();
    loop {
        while !inf.finished {
            match inf.inflate(stream, buffer) {
                Ok(out) if !out.is_empty() => runs.push(out),
                Ok(_) if inf.needs_input() => break,
                Ok(_) => {}
                Err(DataError(_)) => {
                    return match raise_cover(inf, stream, stream.len() <= buffer) {
                        Cover::Pinned => Ok(Run::Served(Copied { runs, raised: true })),
                        Cover::UnmeasuredHeader => Ok(Run::UnmeasuredHeader {
                            start: inf.member_start,
                            kept: runs.concat(),
                        }),
                        Cover::Unmeasured => unsupported(UNMEASURED),
                    };
                }
            }
        }
        if next >= stream.len() {
            break;
        }
        let end = stream.len().min(next + buffer);
        inf.set_input(next..end);
        next = end;
    }
    if short_stream_unmeasured(stream) {
        return unsupported(UNMEASURED);
    }
    Ok(Run::Served(Copied { runs, raised: false }))
}

/// What one `GZipStream.Read` does.
#[derive(Debug, PartialEq, Eq)]
pub(super) enum ReadAnswer {
    /// The bytes it puts into the array; none at the end.
    Bytes(Vec<u8>),
    /// It raises InvalidData after it put these bytes into the array.
    Raised(Vec<u8>),
}

/// A decompressing `GZipStream` read call by call: .NET 8's `DeflateStream.ReadCore`.
pub(super) struct Reader {
    inf: Inflater,
    /// What the wrapped stream gives from its .NET position on, and how much of it was read.
    stream: Vec<u8>,
    next: usize,
    state: State,
}

/// What the calls before left behind.
#[derive(Clone, Copy, PartialEq, Eq)]
enum State {
    Open,
    /// A Read or a `CopyTo` raised: zlib stays in its error state, so every later call raises and gives nothing (corpus PR 2641,
    /// GZipDotNet_CallsAfterARaisedRead, GZipDotNet_CallsAfterARaisedCopyToOutStream, GZipDotNet_CallsAfterARaisedCopyToMemory).
    /// `part_way`: a `CopyTo` raised before its last chunk, and how many it read is not tracked.
    Raised {
        part_way: bool,
    },
    /// A `CopyTo` ended: a later call gives nothing (corpus PR 2641, GZipDotNet_SecondCallAfterCopyTo).
    Copied,
}

impl Reader {
    pub(super) fn new(stream: Vec<u8>) -> Self {
        Reader {
            inf: Inflater::new(),
            stream,
            next: 0,
            state: State::Open,
        }
    }

    /// The reader after [`copy_to`] ran over the whole stream.
    pub(super) fn ended(raised: bool, part_way: bool) -> Self {
        Reader {
            state: if raised {
                State::Raised { part_way }
            } else {
                State::Copied
            },
            ..Reader::new(Vec::new())
        }
    }

    pub(super) fn raised(&self) -> bool {
        matches!(self.state, State::Raised { .. })
    }

    /// How many bytes of the wrapped stream it read; `None` when that is not known.
    pub(super) fn taken(&self) -> Option<usize> {
        (self.state != State::Raised { part_way: true }).then_some(self.next)
    }

    /// Whether every byte of the wrapped stream was read.
    pub(super) fn took_all(&self) -> bool {
        self.next == self.stream.len()
    }

    /// `Read` of `count` bytes: `Inflate` calls into the caller's array until one gives bytes or the stream finished, with the
    /// wrapped stream read into the 8192-byte buffer whenever zlib needs input. A `count` of 0 gives 0 whatever the stream holds
    /// and whatever raised before (corpus PR 2641, GZipDotNet_Read_CountZeroOnABadStream).
    pub(super) fn read(&mut self, count: usize) -> Result<ReadAnswer, Signal> {
        if count == 0 {
            return Ok(ReadAnswer::Bytes(Vec::new()));
        }
        if self.raised() {
            return Ok(ReadAnswer::Raised(Vec::new()));
        }
        if self.state == State::Copied {
            return Ok(ReadAnswer::Bytes(Vec::new()));
        }
        loop {
            match self.inf.inflate(&self.stream, count) {
                Ok(out) if !out.is_empty() => return Ok(ReadAnswer::Bytes(out)),
                Ok(_) => {}
                Err(DataError(lost)) => return self.raise(lost),
            }
            if self.inf.needs_input() {
                if self.took_all() {
                    if short_stream_unmeasured(&self.stream) {
                        return unsupported(UNMEASURED);
                    }
                    return Ok(ReadAnswer::Bytes(Vec::new()));
                }
                let end = self.stream.len().min(self.next + READ_BUFFER);
                self.inf.set_input(self.next..end);
                self.next = end;
            } else if self.inf.finished {
                return Ok(ReadAnswer::Bytes(Vec::new()));
            }
        }
    }

    /// The bytes of the call that raises are in the array where a cell shows them ([`read_raise_measured`]).
    fn raise(&mut self, lost: Vec<u8>) -> Result<ReadAnswer, Signal> {
        if !read_raise_measured(&self.inf, &self.stream) {
            return unsupported(UNMEASURED);
        }
        self.state = State::Raised { part_way: false };
        Ok(ReadAnswer::Raised(lost))
    }

    /// `CopyTo` after any number of Reads: the rest.
    pub(super) fn copy_rest(&mut self, buffer: usize) -> Result<Copied, Signal> {
        if self.state != State::Open {
            return Ok(Copied {
                runs: Vec::new(),
                raised: self.raised(),
            });
        }
        let next = std::mem::replace(&mut self.next, self.stream.len());
        match run(&mut self.inf, &self.stream, next, buffer)? {
            Run::Served(copied) => {
                self.state = if copied.raised {
                    State::Raised {
                        part_way: self.stream.len() - next > buffer,
                    }
                } else {
                    State::Copied
                };
                Ok(copied)
            }
            Run::UnmeasuredHeader { .. } => unsupported(UNMEASURED),
        }
    }
}

/// Whether a cell shows what a Read that raises leaves in the array, for the member `inf` stands in: a wrong trailer or corrupt
/// data in a first or later member with a plain header or with FNAME (corpus PR 2641, GZipDotNet_Read_RaiseArray_Trailer,
/// GZipDotNet_Read_RaiseArray_Data), a header error (GZipDotNet_Read_RaiseArray_Header; it leaves nothing, so where `CopyTo` is
/// measured to raise, the Read gives the same) and a stream shorter than a header that `CopyTo` is measured to reject.
fn read_raise_measured(inf: &Inflater, stream: &[u8]) -> bool {
    if stream.len() < HEADER_LEN {
        return short_stream(stream);
    }
    match &stream[inf.member_start..] {
        [0x1f, 0x8b, 8, 0 | FNAME, ..] => true,
        member => inf.out_before == 0 && matches!(header_fault(member), Fault::Measured),
    }
}

/// Whether `stream` is shorter than a gzip header and of a kind no cell measures.
fn short_stream_unmeasured(stream: &[u8]) -> bool {
    (1..HEADER_LEN).contains(&stream.len()) && !short_stream(stream)
}

/// A stream shorter than a gzip header that a cell measures: one byte, one that does not start `1F 8B`, one that ends after
/// the method byte, or a header prefix of method 8 with a flag byte of `SHORT_PREFIX_FLAGS` or with reserved bits, or of method
/// 41 or `REJECTED_METHODS` (corpus:"LT P170 GZip Edges"/P170_GZip_ShortStreams, corpus:"GZZ GZip Trailer"/GZipDecompress_ThreeAndFourByteStreams,
/// corpus:"GZip Header Shapes"/GZipShape_ShortNotGzip, GZipShape_ShortNotGzipLonger, GZipShape_ShortHeaderPrefix, GZipShape_ShortHeaderOther,
/// GZipShape_ShortOtherMethod, GZipShape_ShortOtherFlags).
fn short_stream(stream: &[u8]) -> bool {
    match stream {
        [_] | [0x1f, 0x8b, _] => true,
        [0x1f, 0x8b, 8, flags, ..] => SHORT_PREFIX_FLAGS.contains(flags) || flags & 0xe0 > 0,
        [0x1f, 0x8b, method, ..] => *method == 0x41 || REJECTED_METHODS.contains(method),
        _ => true,
    }
}

/// What covers the raise of the call `inf` just made over `stream`, `one_chunk` when the input buffer took all of it. A raise
/// before the member gave output keeps the members before it at any stream length: the first call reads only the start of the
/// member (corpus:"GZip Header Shapes"/GZipShape_FirstBigFlags, GZipShape_BigThenMember2).
fn raise_cover(inf: &Inflater, stream: &[u8], one_chunk: bool) -> Cover {
    let pinned = |yes: bool| if yes { Cover::Pinned } else { Cover::Unmeasured };
    if stream.len() < HEADER_LEN {
        return pinned(short_stream(stream));
    }
    let member = &stream[inf.member_start..];
    let quiet = inf.out_before == 0;
    match (inf.member, quiet) {
        // A plain first member at any size and layout: corpus:"GZZ GZip Trailer", corpus:"GZZ GZip Trailer Text 1MB", GZipTrailerSizes.al,
        // a bad first block :583-607 (FF, 07, stored lengths) and corpus:"GZip Header Shapes"/GZipShape_BlockTypeBytes (FE, 06).
        (1, _) if plain_header(member) => Cover::Pinned,
        (1, true) => match header_fault(member) {
            Fault::Measured => Cover::Pinned,
            Fault::Unmeasured => Cover::UnmeasuredHeader,
            // corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer: a wrong trailer after one named field, in the first call over one chunk.
            Fault::None => pinned(inf.calls_in_member == 1 && one_chunk && ONE_FIELD_FLAGS.contains(&member[3])),
        },
        // corpus:"GZZ GZip Trailer"/GZipDecompress_TwoMembers_SecondCrcWrong, corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TwoMembers_LargeFirst_SecondCrcWrong: a plain second member raises in one input chunk.
        // After a first member longer than one chunk, or as a third member: corpus:"GZip Header Shapes"/GZipShape_BigThenMember2, GZipShape_Member3Header.
        (_, true) if plain_header(member) => Cover::Pinned,
        // A header error in a second or later member, also a tail of 4 to 9 bytes: corpus:"GZip Header Shapes"/GZipShape_Member2Header,
        // GZipShape_Member3Header, GZipShape_TailMethod99, GZipShape_TailReservedFlags, GZipShape_TailShortMethod, GZipShape_DoubleFaultLater.
        (_, true) => match header_fault(member) {
            Fault::Measured => Cover::Pinned,
            Fault::Unmeasured => Cover::UnmeasuredHeader,
            Fault::None => Cover::Unmeasured,
        },
        _ => Cover::Unmeasured,
    }
}

/// The header error at the start of a member.
enum Fault {
    /// A header error a cell measures.
    Measured,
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
        [0x1f, 0x8b, 99, ..] => Fault::Measured,
        // Methods 00, 07, 09: corpus:"GZip Header Shapes"/GZipShape_FirstMethod, GZipShape_TailMethod.
        [0x1f, 0x8b, method, ..] if REJECTED_METHODS.contains(method) => Fault::Measured,
        // Reserved flags E0: corpus:"GZZ GZip Trailer"/GZipDecompress_ThreeAndFourByteStreams.
        [0x1f, 0x8b, 8, 0xe0, ..] => Fault::Measured,
        // Any other flag byte with reserved bits, alone, together and with other flags: corpus:"GZip Header Shapes"/GZipShape_FirstBigFlags,
        // GZipShape_FirstTwoReserved, GZipShape_FirstReservedPlus, GZipShape_Member2TwoReserved, GZipShape_TailShortFlags.
        [0x1f, 0x8b, 8, flags, ..] if flags & 0xe0 > 0 => Fault::Measured,
        [0x1f, 0x8b, 8, flags, ..] if flags & 0x02 == 0x02 => {
            let Some(at) = header_end(member) else {
                return Fault::None;
            };
            match member.get(at..at + 2) {
                // The right header CRC decodes, also after one named field: corpus:"GZip Header Shapes"/GZipShape_HeaderCrcValue, GZipShape_HeaderCrcOtherFlags.
                Some(stored) if stored == header_crc(&member[..at]) => Fault::None,
                // FHCRC with a header CRC of 00 00: corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer (over 131072 bytes, corpus:"GZip Header Shapes"/GZipShape_FirstBigFlags).
                Some([0, 0]) if *flags == 0x02 => Fault::Measured,
                // A wrong header CRC (00 00, 12 34, FF FF, 26 1D, 1D 00) after none or one named field:
                // corpus:"GZip Header Shapes"/GZipShape_HeaderCrcValue, GZipShape_HeaderCrcMember2, GZipShape_HeaderCrcOtherFlags.
                Some(_) if (flags & 0x1c).count_ones() <= 1 => Fault::Measured,
                Some(_) => Fault::Unmeasured,
                None => Fault::None,
            }
        }
        [0x1f, 0x8b, 8, ..] => Fault::None,
        [0x1f, 0x8b, ..] => Fault::Unmeasured,
        // Text that is not gzip (corpus:"PZ Gzip Probe"/GZip_Decompress_InvalidInput).
        _ => Fault::Measured,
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

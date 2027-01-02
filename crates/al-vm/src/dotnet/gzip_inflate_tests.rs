use super::*;
use flate2::Compression;
use flate2::write::GzEncoder;
use std::io::Write;

const BUFFER: usize = 131072;

fn gzip(plain: &[u8]) -> Vec<u8> {
    let mut enc = GzEncoder::new(Vec::new(), Compression::default());
    enc.write_all(plain).unwrap();
    enc.finish().unwrap()
}

/// a..z repeated, as the corpus's PatternBlob (corpus:"GZZ GZip Trailer"/PatternBlob).
fn pattern(n: usize) -> Vec<u8> {
    (0..n).map(|i| b'a' + ((i % 4096) % 26) as u8).collect()
}

fn crc0(mut packed: Vec<u8>) -> Vec<u8> {
    let at = packed.len() - 8;
    packed[at..at + 4].fill(0);
    packed
}

/// What a `CopyTo` keeps, its runs joined.
#[derive(Debug, PartialEq, Eq)]
struct Decoded {
    bytes: Vec<u8>,
    raised: bool,
}

fn kept(stream: &[u8], buffer: usize) -> Decoded {
    let copied = copy_to(stream, buffer).expect("served");
    Decoded {
        bytes: copied.runs.concat(),
        raised: copied.raised,
    }
}

fn refuses(stream: &[u8]) -> bool {
    matches!(copy_to(stream, BUFFER), Err(Signal::Unsupported(_)))
}

fn raised(bytes: &[u8]) -> Decoded {
    Decoded {
        bytes: bytes.to_vec(),
        raised: true,
    }
}

fn with_name(packed: &[u8]) -> Vec<u8> {
    let mut out = packed[..10].to_vec();
    out[3] = 8;
    out.extend_from_slice(b"a.txt\0");
    out.extend_from_slice(&packed[10..]);
    out
}

fn with_flags(packed: &[u8], flags: u8) -> Vec<u8> {
    let mut out = packed.to_vec();
    out[3] = flags;
    out
}

/// xorshift32 bytes: deflate cannot shrink them, so a member of them spans more than one 131072-byte input chunk.
fn noise(n: usize) -> Vec<u8> {
    let mut x = 2_463_534_242u32;
    (0..n)
        .map(|_| {
            x ^= x << 13;
            x ^= x >> 17;
            x ^= x << 5;
            x as u8
        })
        .collect()
}

/// The empty member of GZipShapeHelper.al with flag byte `flags`.
fn empty_member(flags: u8) -> Vec<u8> {
    let mut m = vec![0x1f, 0x8b, 8, flags, 0, 0, 0, 0, 0, 0, 3, 0];
    m.extend_from_slice(&[0; 8]);
    m
}

#[test]
fn a_valid_stream_decodes_whole() {
    let plain = pattern(200_000);
    assert_eq!(
        kept(&gzip(&plain), BUFFER),
        Decoded {
            bytes: plain,
            raised: false
        }
    );
    assert_eq!(
        kept(&[], BUFFER),
        Decoded {
            bytes: Vec::new(),
            raised: false
        }
    );
}

#[test]
fn a_raise_keeps_the_calls_before_it() {
    // corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TrailerWrong_MoreSizes: 131072 of 131073; corpus:"GZip DotNet Bad Trailer"/GZipDotNet_Size81920_Crc0: 77824 of 81920 at 4096.
    let d = kept(&crc0(gzip(&pattern(131_073))), BUFFER);
    assert!(d.raised);
    assert_eq!(d.bytes, pattern(131_072));
    let d = kept(&crc0(gzip(&pattern(81_920))), 4096);
    assert!(d.raised);
    assert_eq!(d.bytes.len(), 77_824);
}

#[test]
fn a_first_member_header_error_keeps_nothing_at_any_length() {
    let big = gzip(&noise(200_000));
    assert!(big.len() > BUFFER);
    // Not gzip: corpus:"PZ Gzip Probe"/GZip_Decompress_InvalidInput.
    assert_eq!(kept(&pattern(200_000), BUFFER), raised(&[]));
    // Reserved flags E0 and 20: corpus:"GZip Header Shapes"/GZipShape_FirstBigFlags.
    assert_eq!(kept(&with_flags(&big, 0xe0), BUFFER), raised(&[]));
    assert_eq!(kept(&with_flags(&big, 0x20), BUFFER), raised(&[]));
    assert_eq!(kept(&with_flags(&big, 0x20), 4096), raised(&[]));
    // A first block of type 3, FF and FE (not the last block): corpus:"GZip Header Shapes"/GZipShape_BlockTypeBytes.
    let header = [0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0, 0];
    assert_eq!(kept(&[&header[..], &[0xff]].concat(), BUFFER), raised(&[]));
    assert_eq!(kept(&[&header[..], &[0xfe]].concat(), BUFFER), raised(&[]));
}

#[test]
fn a_named_field_member_raises_only_where_measured() {
    // corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer: a wrong trailer after a name field in an 83-byte member.
    assert_eq!(kept(&with_name(&crc0(gzip(&pattern(83)))), BUFFER), raised(&[]));
    assert!(
        refuses(&with_name(&crc0(gzip(&noise(200_000))))),
        "a large member with a name field"
    );
    let mut method7 = gzip(&pattern(83));
    method7[2] = 7;
    assert_eq!(kept(&method7, BUFFER), raised(&[]), "method 7");
}

#[test]
fn a_later_member_header_error_keeps_the_members_before_it() {
    let good = gzip(b"first member;");
    // A plain second member with a wrong trailer in one chunk: pinned.
    let bad = crc0(gzip(b"second member"));
    assert_eq!(
        kept(&[good.clone(), bad.clone()].concat(), BUFFER),
        raised(b"first member;")
    );
    for (stream, kept_len) in [
        ([good.clone(), empty_member(0xe0)].concat(), 13),
        ([good.clone(), good.clone(), empty_member(0x40)].concat(), 26),
        ([good.clone(), vec![0x1f, 0x8b, 99, 0]].concat(), 13),
        ([good.clone(), vec![0x1f, 0x8b, 8, 0xe0, 0, 0]].concat(), 13),
    ] {
        let d = kept(&stream, BUFFER);
        assert_eq!((d.raised, d.bytes.len()), (true, kept_len), "{stream:02x?}");
    }
    // A valid header prefix after a member: no error.
    assert_eq!(
        kept(&[good.clone(), vec![0x1f, 0x8b, 8, 0, 0, 0]].concat(), BUFFER),
        Decoded {
            bytes: b"first member;".to_vec(),
            raised: false
        }
    );
    // After a member longer than one chunk, every byte of it is kept.
    let plain = noise(200_000);
    for buffer in [BUFFER, 4096] {
        let d = kept(&[gzip(&plain), empty_member(0xe0)].concat(), buffer);
        assert_eq!(
            d,
            Decoded {
                bytes: plain.clone(),
                raised: true
            }
        );
        let d = kept(&[gzip(&plain), bad.clone()].concat(), buffer);
        assert_eq!(
            d,
            Decoded {
                bytes: plain.clone(),
                raised: true
            }
        );
    }
    // A raise after the second member gave output is not measured.
    assert!(
        refuses(&[good, crc0(gzip(&noise(200_000)))].concat()),
        "a wrong trailer of a large second member"
    );
}

#[test]
fn a_short_stream_answers_by_its_kind() {
    assert_eq!(kept(&[1, 2, 3, 4, 5], BUFFER), raised(&[]));
    assert_eq!(
        kept(&[0x1f, 0x8b, 8, 0], BUFFER),
        Decoded {
            bytes: Vec::new(),
            raised: false
        }
    );
    assert_eq!(kept(&[0x41, 0x41], BUFFER), raised(&[]));
    assert_eq!(
        kept(&[0x1f, 0x8b, 8, 2], BUFFER),
        Decoded {
            bytes: Vec::new(),
            raised: false
        }
    );
}

/// A member of `plain` whose header has flag byte `flags` and the optional fields it names: FEXTRA of two bytes, FNAME and
/// FCOMMENT `a`, and the header CRC `crc` (the right one when `None`).
fn member_with(plain: &[u8], flags: u8, crc: Option<[u8; 2]>) -> Vec<u8> {
    let packed = gzip(plain);
    let mut out = vec![0x1f, 0x8b, 8, flags, 0, 0, 0, 0, 0, 3];
    if flags & 0x04 != 0 {
        out.extend_from_slice(&[2, 0, 0x41, 0x41]);
    }
    for bit in [0x08, 0x10] {
        if flags & bit != 0 {
            out.extend_from_slice(b"a\0");
        }
    }
    if flags & 0x02 != 0 {
        let right = header_crc(&out);
        out.extend_from_slice(&crc.unwrap_or(right));
    }
    out.extend_from_slice(&packed[10..]);
    out
}

#[test]
fn every_measured_header_error_raises_at_its_member() {
    // corpus:"GZip Header Shapes": a header zlib rejects raises in the first call of its
    // member, keeping the members before it; the first of two faults decides.
    let plain = pattern(200_000);
    let good = gzip(b"first member;");
    let cut = vec![0x1f, 0x8b, 8, 0x62, 0, 0, 0, 0, 0, 3];
    for (stream, before) in [
        (member_with(&plain, 0x60, None), &b""[..]),
        (member_with(&plain, 0x24, None), b""),
        (member_with(&plain, 0xa2, Some([0, 0])), b""),
        (member_with(&plain, 0x02, Some([0x12, 0x34])), b""),
        (member_with(&plain, 0x0a, Some([0, 0])), b""),
        (cut.clone(), b""),
        ([cut.clone(), vec![0]].concat(), b""),
        (
            [vec![0x1f, 0x8b, 8, 0x6a, 0, 0, 0, 0, 0, 3], vec![0x41; 20]].concat(),
            b"",
        ),
        (
            [member_with(b"first member;", 0x60, None), vec![0x1f, 0x8b, 99, 0]].concat(),
            b"",
        ),
        (
            [good.clone(), member_with(&plain, 0x60, None)].concat(),
            b"first member;",
        ),
        ([good.clone(), vec![0x1f, 0x8b, 8, 0x60]].concat(), b"first member;"),
        ([good.clone(), vec![0x1f, 0x8b, 7, 0]].concat(), b"first member;"),
        ([good.clone(), cut.clone()].concat(), b"first member;"),
        ([vec![0x1f, 0x8b, 8, 0x60], vec![0; 6]].concat(), b""),
        (vec![0x1f, 0x8b, 7, 0], b""),
    ] {
        assert_eq!(kept(&stream, BUFFER), raised(before), "{:02x?}", &stream[..4]);
    }
    // The right header CRC decodes, also after a named field; a stream that ends before the flag byte is empty.
    let ok = |bytes: &[u8]| Decoded {
        bytes: bytes.to_vec(),
        raised: false,
    };
    assert_eq!(kept(&member_with(&plain, 0x0a, None), BUFFER), ok(&plain));
    for short in [&[0][..], &[0x1f, 0x8b, 7]] {
        assert_eq!(kept(short, BUFFER), ok(b""), "{short:02x?}");
    }
}

#[test]
fn an_unmeasured_header_error_keeps_mains_answer() {
    // Main decoded a member of method 8 whatever its header CRC and left a short tail alone: corpus:"GZip Header Shapes" measures a
    // wrong header CRC after none or one named field, and the methods 0, 7, 9 and 99.
    let plain = pattern(200_000);
    let ok = |bytes: &[u8]| Decoded {
        bytes: bytes.to_vec(),
        raised: false,
    };
    let two_fields = member_with(&plain, 0x0e, Some([0x12, 0x34]));
    assert_eq!(kept(&two_fields, BUFFER), ok(&plain));
    let good = gzip(b"first member;");
    assert_eq!(
        kept(
            &[good.clone(), member_with(&plain, 0x1a, Some([0, 0]))].concat(),
            BUFFER
        ),
        ok(&[b"first member;".as_slice(), &plain].concat())
    );
    assert_eq!(
        kept(&[good.clone(), vec![0x1f, 0x8b, 5, 0, 0]].concat(), BUFFER),
        ok(b"first member;")
    );
    // Main refused a corrupt member, another method and a short stream no cell lists; a measured fault after an
    // unmeasured header refuses.
    let mut method5 = gzip(&pattern(83));
    method5[2] = 5;
    assert!(refuses(&crc0(two_fields)), "a wrong trailer after two named fields");
    assert!(refuses(&method5), "method 5");
    assert!(
        refuses(
            &[
                member_with(b"first member;", 0x0e, Some([0x12, 0x34])),
                vec![0x1f, 0x8b, 99, 0]
            ]
            .concat()
        ),
        "a tail after an unmeasured header"
    );
    for short in [&[0x1f, 0x8b, 8, 0x06][..], &[0x1f, 0x8b, 5, 0]] {
        assert!(refuses(short), "{short:02x?}");
    }
}

/// The sizes `Reader::read` gives until it gives none or raises, and the bytes joined.
fn read_all(stream: Vec<u8>, count: usize) -> (Vec<usize>, Vec<u8>, bool) {
    let mut reader = Reader::new(stream);
    let (mut sizes, mut joined) = (Vec::new(), Vec::new());
    loop {
        match reader.read(count).expect("served") {
            ReadAnswer::Bytes(b) if b.is_empty() => return (sizes, joined, false),
            ReadAnswer::Bytes(b) => {
                sizes.push(b.len());
                joined.extend(b);
            }
            ReadAnswer::Raised(_) => return (sizes, joined, true),
        }
    }
}

/// `plain` in stored blocks of 16384 bytes (corpus:"GZip Wrap Helper"/StoredDeflate).
fn stored(plain: &[u8]) -> Vec<u8> {
    let whole = gzip(plain);
    let mut out = whole[..10].to_vec();
    let blocks = plain.chunks(16384);
    let last = blocks.len() - 1;
    for (i, block) in blocks.enumerate() {
        let n = block.len() as u16;
        out.push(u8::from(i == last));
        out.extend_from_slice(&n.to_le_bytes());
        out.extend_from_slice(&(!n).to_le_bytes());
        out.extend_from_slice(block);
    }
    out.extend_from_slice(&whole[whole.len() - 8..]);
    out
}

#[test]
fn a_read_gives_what_one_inflate_call_gives() {
    // corpus PR 2641, GZipDotNet_Read_JoinedBytesAreThePlainData.
    let plain = pattern(131_073);
    assert_eq!(
        read_all(gzip(&plain), 81_920),
        (vec![81_920, 49_153], plain.clone(), false)
    );
    let (sizes, joined, raised) = read_all(crc0(stored(&plain)), 81_920);
    assert_eq!(
        sizes,
        [
            8177, 8192, 8187, 8192, 8187, 8192, 8187, 8192, 8187, 8192, 8187, 8192, 8187, 8192, 8187, 8192
        ]
    );
    assert_eq!((joined.as_slice(), raised), (&plain[..131_022], true));
    // A Read stops at the end of a member (GZipDotNet_Read_StreamShapes).
    let member = gzip(&pattern(100));
    assert_eq!(read_all([member.clone(), member].concat(), 4096).0, [100, 100]);
}

#[test]
fn a_raising_read_gives_its_lost_bytes_once() {
    // corpus PR 2641, GZipDotNet_Read_WrongTrailer_ArrayAndNextRead.
    let mut reader = Reader::new(crc0(gzip(&pattern(30))));
    assert_eq!(reader.read(40).expect("served"), ReadAnswer::Raised(pattern(30)));
    assert_eq!(reader.read(40).expect("served"), ReadAnswer::Raised(Vec::new()));
    let again = reader.copy_rest(BUFFER).expect("served");
    assert_eq!((again.runs.len(), again.raised), (0, true));
}

#[test]
fn a_copy_after_a_read_gives_the_rest_in_the_runs_of_its_buffer() {
    let plain = pattern(10_000);
    let mut reader = Reader::new(gzip(&plain));
    reader.read(15).expect("served");
    let rest = reader.copy_rest(4096).expect("served");
    assert_eq!(rest.runs.iter().map(Vec::len).collect::<Vec<_>>(), [4096, 4096, 1793]);
    assert_eq!(rest.runs.concat(), plain[15..]);
    assert_eq!(reader.read(15).expect("served"), ReadAnswer::Bytes(Vec::new()));
}

#[test]
fn a_call_after_a_copy_gives_nothing_or_raises_again() {
    // corpus PR 2641, GZipDotNet_CallsAfterARaisedCopyToMemory: Count 0 gives 0, every other call raises.
    let mut reader = Reader::new(crc0(gzip(&pattern(30))));
    assert!(reader.copy_rest(BUFFER).expect("served").raised);
    assert_eq!(reader.read(0).expect("served"), ReadAnswer::Bytes(Vec::new()));
    assert_eq!(reader.read(1).expect("served"), ReadAnswer::Raised(Vec::new()));
    let again = reader.copy_rest(BUFFER).expect("served");
    assert_eq!((again.runs.len(), again.raised), (0, true));
    // corpus PR 2641, GZipDotNet_SecondCallAfterCopyTo.
    let mut reader = Reader::new(gzip(&pattern(30)));
    assert!(!reader.copy_rest(BUFFER).expect("served").raised);
    let again = reader.copy_rest(BUFFER).expect("served");
    assert_eq!((again.runs.len(), again.raised), (0, false));
}

#[test]
fn a_copy_that_raised_read_whole_buffers() {
    // corpus PR 2641, GZipDotNet_CopyToOutStream_AfterAnotherRaisedPartWay `text then a member two`: a second GZipStream decodes
    // the member behind the buffer the first one raised in.
    let text = b"no gzip!".repeat(BUFFER / 8);
    let stream = [text, gzip(&pattern(30))].concat();
    let copied = copy_to(&stream, BUFFER).expect("served");
    assert_eq!((copied.raised, copied.taken), (true, BUFFER));
    assert_eq!(kept(&stream[copied.taken..], BUFFER).bytes, pattern(30));
    let mut reader = Reader::new(stream);
    assert!(reader.copy_rest(BUFFER).expect("served").raised);
    assert_eq!(reader.taken(), BUFFER);
}

#[test]
fn a_raising_read_is_served_where_a_cell_shows_the_array() {
    let good = gzip(b"first member;");
    let bad = crc0(gzip(&pattern(30)));
    let last = |stream: Vec<u8>, count: usize| {
        let mut reader = Reader::new(stream);
        loop {
            match reader.read(count) {
                Ok(ReadAnswer::Raised(lost)) => return Some(lost),
                Ok(ReadAnswer::Bytes(b)) => assert!(!b.is_empty(), "no raise"),
                Err(_) => return None,
            }
        }
    };
    // corpus PR 2641, GZipDotNet_Read_RaiseArray_Trailer: `second member array 10`; GZipDotNet_Read_RaiseArray_Data: `name`.
    assert_eq!(
        last([good.clone(), bad.clone()].concat(), 10),
        Some(pattern(30)[20..].to_vec())
    );
    assert_eq!(last([good, with_name(&bad)].concat(), 40), Some(pattern(30)));
    // GZipDotNet_Read_RaiseArray_Header: nothing. A wrong trailer behind a comment: no cell.
    let mut comment = with_name(&bad);
    assert_eq!(last(with_flags(&bad, 0x20), 40), Some(Vec::new()));
    comment[3] = 0x10;
    assert_eq!(last(comment, 40), None);
}

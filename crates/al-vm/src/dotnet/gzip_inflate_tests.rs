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

fn kept(stream: &[u8], buffer: usize) -> Decoded {
    copy_to(stream, buffer).expect("served")
}

fn refuses(stream: &[u8]) -> bool {
    matches!(copy_to(stream, BUFFER), Err(Signal::Unsupported(_)))
}

/// The decoder's answer and whether it marked `gzip-decompress-shapes`.
fn served(stream: &[u8], buffer: usize) -> (Decoded, bool) {
    al_builtins::assumptions::clear_hits();
    let d = kept(stream, buffer);
    (
        d,
        al_builtins::assumptions::take_hit_bits().has(al_builtins::assumptions::Assumption::GZipDecompressShapes),
    )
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

/// The empty member of GZipShapeHelper.al (corpus PR 1888) with flag byte `flags`.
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
    // corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TrailerWrong_MoreSizes: 131072 of 131073; GZipDotNetBadTrailer.al:211 (corpus PR 1888): 77824 of 81920 at 4096.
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
    // Not gzip: pinned (corpus:"PZ Gzip Probe"/GZip_Decompress_InvalidInput), so no mark.
    assert_eq!(served(&pattern(200_000), BUFFER), (raised(&[]), false));
    // Reserved flag E0 is pinned, 20 only by corpus PR 1888.
    assert_eq!(served(&with_flags(&big, 0xe0), BUFFER), (raised(&[]), false));
    assert_eq!(served(&with_flags(&big, 0x20), BUFFER), (raised(&[]), true));
    assert_eq!(served(&with_flags(&big, 0x20), 4096), (raised(&[]), true));
    // A first block of type 3: FF pinned, FE (not the last block) only by corpus PR 1888.
    let header = [0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0, 0];
    assert_eq!(served(&[&header[..], &[0xff]].concat(), BUFFER), (raised(&[]), false));
    assert_eq!(served(&[&header[..], &[0xfe]].concat(), BUFFER), (raised(&[]), true));
}

#[test]
fn a_named_field_member_raises_only_where_measured() {
    // corpus:"GZZ GZip Trailer"/GZipDecompress_HeaderFields_Trailer: a wrong trailer after a name field in an 83-byte member.
    assert_eq!(
        served(&with_name(&crc0(gzip(&pattern(83)))), BUFFER),
        (raised(&[]), false)
    );
    assert!(
        refuses(&with_name(&crc0(gzip(&noise(200_000))))),
        "a large member with a name field"
    );
    let mut method7 = gzip(&pattern(83));
    method7[2] = 7;
    assert_eq!(served(&method7, BUFFER), (raised(&[]), true), "method 7");
}

#[test]
fn a_later_member_header_error_keeps_the_members_before_it() {
    let good = gzip(b"first member;");
    // A plain second member with a wrong trailer in one chunk: pinned.
    let bad = crc0(gzip(b"second member"));
    assert_eq!(
        served(&[good.clone(), bad.clone()].concat(), BUFFER),
        (raised(b"first member;"), false)
    );
    for (stream, kept_len) in [
        ([good.clone(), empty_member(0xe0)].concat(), 13),
        ([good.clone(), good.clone(), empty_member(0x40)].concat(), 26),
        ([good.clone(), vec![0x1f, 0x8b, 99, 0]].concat(), 13),
        ([good.clone(), vec![0x1f, 0x8b, 8, 0xe0, 0, 0]].concat(), 13),
    ] {
        let (d, marked) = served(&stream, BUFFER);
        assert_eq!(
            (d.raised, d.bytes.len(), marked),
            (true, kept_len, true),
            "{stream:02x?}"
        );
    }
    // A valid header prefix after a member: no error, no mark.
    assert_eq!(
        served(&[good.clone(), vec![0x1f, 0x8b, 8, 0, 0, 0]].concat(), BUFFER),
        (
            Decoded {
                bytes: b"first member;".to_vec(),
                raised: false
            },
            false
        )
    );
    // After a member longer than one chunk, every byte of it is kept.
    let plain = noise(200_000);
    for buffer in [BUFFER, 4096] {
        let (d, marked) = served(&[gzip(&plain), empty_member(0xe0)].concat(), buffer);
        assert_eq!(
            (d, marked),
            (
                Decoded {
                    bytes: plain.clone(),
                    raised: true
                },
                true
            )
        );
        let (d, marked) = served(&[gzip(&plain), bad.clone()].concat(), buffer);
        assert_eq!(
            (d, marked),
            (
                Decoded {
                    bytes: plain.clone(),
                    raised: true
                },
                true
            )
        );
    }
    // A raise after the second member gave output is not measured.
    assert!(
        refuses(&[good, crc0(gzip(&noise(200_000)))].concat()),
        "a wrong trailer of a large second member"
    );
}

#[test]
fn a_short_stream_marks_unless_pinned() {
    assert_eq!(served(&[1, 2, 3, 4, 5], BUFFER), (raised(&[]), false));
    assert_eq!(
        served(&[0x1f, 0x8b, 8, 0], BUFFER),
        (
            Decoded {
                bytes: Vec::new(),
                raised: false
            },
            false
        )
    );
    assert_eq!(served(&[0x41, 0x41], BUFFER), (raised(&[]), true));
    assert_eq!(
        served(&[0x1f, 0x8b, 8, 2], BUFFER),
        (
            Decoded {
                bytes: Vec::new(),
                raised: false
            },
            true
        )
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
    // Corpus PR 1888 (e63eee813), GZipHeaderShapes.al:371-651: a header zlib rejects raises in the first call of its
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
        assert_eq!(served(&stream, BUFFER), (raised(before), true), "{:02x?}", &stream[..4]);
    }
    // The right header CRC decodes, also after a named field; a stream that ends before the flag byte is empty.
    let ok = |bytes: &[u8]| Decoded {
        bytes: bytes.to_vec(),
        raised: false,
    };
    assert_eq!(served(&member_with(&plain, 0x0a, None), BUFFER), (ok(&plain), false));
    for short in [&[0][..], &[0x1f, 0x8b, 7]] {
        assert_eq!(served(short, BUFFER), (ok(b""), true), "{short:02x?}");
    }
}

#[test]
fn an_unmeasured_header_error_keeps_mains_answer() {
    // Main decoded a member of method 8 whatever its header CRC and left a short tail alone: corpus PR 1888 measures a
    // wrong header CRC after none or one named field, and the methods 0, 7, 9 and 99.
    let plain = pattern(200_000);
    let ok = |bytes: &[u8]| Decoded {
        bytes: bytes.to_vec(),
        raised: false,
    };
    let two_fields = member_with(&plain, 0x0e, Some([0x12, 0x34]));
    assert_eq!(served(&two_fields, BUFFER), (ok(&plain), false));
    let good = gzip(b"first member;");
    assert_eq!(
        served(
            &[good.clone(), member_with(&plain, 0x1a, Some([0, 0]))].concat(),
            BUFFER
        ),
        (ok(&[b"first member;".as_slice(), &plain].concat()), false)
    );
    assert_eq!(
        served(&[good.clone(), vec![0x1f, 0x8b, 5, 0, 0]].concat(), BUFFER),
        (ok(b"first member;"), false)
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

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

/// a..z repeated, as the corpus's PatternBlob (GZipTrailerMismatch.al:51-68).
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
    // GZipTrailerSizes.al:205: 131072 of 131073; GZipDotNetBadTrailer.al:211 (corpus PR 1888): 77824 of 81920 at 4096.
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
    // Not gzip: pinned (PZGzip.al:201-205), so no mark.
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
    // GZipTrailerMismatch.al:410-446: a wrong trailer after a name field in an 83-byte member.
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
    assert!(refuses(&method7), "method 7");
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
fn an_unmeasured_header_error_keeps_mains_answer() {
    // Main decoded a member whatever its reserved flags and header CRC: corpus PR 1888 measures the flag bytes 20, 40,
    // 80 and E0 and a header CRC of 00 00 after flags 02 only.
    let plain = pattern(200_000);
    let ok = |bytes: &[u8]| Decoded {
        bytes: bytes.to_vec(),
        raised: false,
    };
    for stream in [
        member_with(&plain, 0x60, None),
        member_with(&plain, 0x24, None),
        member_with(&plain, 0x02, Some([0x12, 0x34])),
        member_with(&plain, 0x0a, Some([0, 0])),
        member_with(&plain, 0xa2, Some([0, 0])),
    ] {
        assert_eq!(served(&stream, BUFFER), (ok(&plain), false), "{:02x?}", &stream[..4]);
    }
    let good = gzip(b"first member;");
    assert_eq!(
        served(&[good.clone(), member_with(&plain, 0x60, None)].concat(), BUFFER),
        (ok(&[b"first member;".as_slice(), &plain].concat()), false)
    );
    // A tail of fewer than 10 bytes after a member: main left it alone.
    assert_eq!(
        served(&[good.clone(), vec![0x1f, 0x8b, 8, 0x60]].concat(), BUFFER),
        (ok(b"first member;"), false)
    );
    assert_eq!(
        served(&[good.clone(), vec![0x1f, 0x8b, 7, 0, 0]].concat(), BUFFER),
        (ok(b"first member;"), false)
    );
    // Main refused a corrupt member and a short stream it did not list.
    assert!(
        refuses(&crc0(member_with(&plain, 0x60, None))),
        "a wrong trailer after flags 60"
    );
    assert!(
        refuses(&[member_with(b"first member;", 0x60, None), vec![0x1f, 0x8b, 99, 0]].concat()),
        "a tail after flags 60"
    );
    for short in [
        &[0x1f, 0x8b, 8, 0x60][..],
        &[0x1f, 0x8b, 0x41, 0],
        &[0],
        &[0x1f, 0x8b, 7],
    ] {
        assert!(refuses(short), "{short:02x?}");
    }
}

#[test]
fn an_unmeasured_header_cut_in_its_fields_keeps_mains_answer() {
    // Main waited for the rest of a header with reserved flag bits whose FHCRC or named fields are cut: no error, the
    // bytes before. No cell measures these flag bytes (GZipHeaderShapes.al:83-97 measures single bits and E0).
    let ok = |bytes: &[u8]| Decoded {
        bytes: bytes.to_vec(),
        raised: false,
    };
    let cut_crc = vec![0x1f, 0x8b, 8, 0x62, 0, 0, 0, 0, 0, 3];
    let name_no_zero = [vec![0x1f, 0x8b, 8, 0x6a, 0, 0, 0, 0, 0, 3], vec![0x41; 20]].concat();
    for stream in [
        cut_crc.clone(),
        [cut_crc.clone(), vec![0]].concat(),
        name_no_zero,
        [vec![0x1f, 0x8b, 8, 0x66, 0, 0, 0, 0, 0, 3], vec![9, 0, 1]].concat(),
    ] {
        assert_eq!(served(&stream, BUFFER), (ok(b""), false), "{stream:02x?}");
    }
    let good = gzip(b"first member;");
    assert_eq!(served(&[good, cut_crc].concat(), BUFFER), (ok(b"first member;"), false));
}

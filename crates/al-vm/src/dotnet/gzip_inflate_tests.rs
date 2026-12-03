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

fn with_name(packed: &[u8]) -> Vec<u8> {
    let mut out = packed[..10].to_vec();
    out[3] = 8;
    out.extend_from_slice(b"a.txt\0");
    out.extend_from_slice(&packed[10..]);
    out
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
fn header_flags_raise_only_in_the_first_call() {
    let small = with_name(&crc0(gzip(&pattern(83))));
    assert_eq!(
        kept(&small, BUFFER),
        Decoded {
            bytes: Vec::new(),
            raised: true
        }
    );
    assert!(
        refuses(&with_name(&crc0(gzip(&pattern(131_073))))),
        "a large member with a name field"
    );
}

#[test]
fn later_members_raise_only_in_the_measured_shape() {
    let good = gzip(b"first member;");
    let bad = crc0(gzip(b"second member"));
    let d = kept(&[good.clone(), bad.clone()].concat(), BUFFER);
    assert_eq!(
        d,
        Decoded {
            bytes: b"first member;".to_vec(),
            raised: true
        }
    );
    assert!(
        refuses(&[good.clone(), good.clone(), bad.clone()].concat()),
        "a third member"
    );
    assert!(
        refuses(&[good.clone(), with_name(&bad)].concat()),
        "a second member with header flags"
    );
    assert!(
        refuses(&[good.clone(), vec![0x1f, 0x8b, 99, 0, 0, 0, 0, 0, 0, 0, 1]].concat()),
        "method 99"
    );
    // xorshift32 bytes: deflate cannot shrink them, so the stream spans three 131072-byte input chunks.
    let mut x = 2_463_534_242u32;
    let noise: Vec<u8> = (0..300_000)
        .map(|_| {
            x ^= x << 13;
            x ^= x >> 17;
            x ^= x << 5;
            x as u8
        })
        .collect();
    let stream = [gzip(&noise), bad].concat();
    assert!(stream.len() > 2 * BUFFER);
    assert!(refuses(&stream), "a stream longer than one input chunk");
}

#[test]
fn a_tail_shorter_than_a_header_keeps_the_members_before_it() {
    let good = gzip(b"first member;");
    let d = kept(&[good.clone(), vec![0x1f, 0x8b, 99, 0]].concat(), BUFFER);
    assert_eq!(
        d,
        Decoded {
            bytes: b"first member;".to_vec(),
            raised: false
        }
    );
    assert!(
        refuses(&[good, vec![0x1f, 0x8b, 99, 0, 0, 0, 0, 0, 0, 0]].concat()),
        "a whole header of method 99"
    );
}

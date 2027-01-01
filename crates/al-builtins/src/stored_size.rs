//! The stored size of a compressed Blob: what `Blob.Length` gives before CalcFields for content that is not empty
//! (al-runner issue 11854). Entry: [`of`].
//!
//! From the 29 series on it is 4 bytes plus the length of the content as a raw deflate stream (zlib-ng, level 6; [`by_rule`]). In the 27
//! and 28 series the host decides which library compresses, so Windows and Linux can store the same content in other sizes (14 of the 46
//! contents of corpus PR 2813). There a content has a number when the corpus pins it or when no library finds anything to shorten in it
//! ([`has_three_bytes_twice`]); any other size is unknown and at least [`LEAST`] (ADR-040, amendment of 2026-12-25). An empty Blob (0) and a field with `Compressed = false` (the content's size) do not come here:
//! `stream::blob_length_of` answers them on every version.

use std::io::Write;

use crate::assumptions::{Assumption, assume};
use crate::value::Value;

/// The least stored size of a content that is not empty: that of one byte
/// (corpus-pr2813:"LT PnA Blob Length"/Blob_LengthBeforeCalcFields_Bytes1_IsDeflatePlus4#'size', `7/1/Yes` in the 27, 28 and 29 series).
/// The 4 bytes before the stream and the shortest deflate stream with content: 3 bits of header, 8 of one byte, 7 of the end.
const LEAST: i32 = 7;

/// The stored size of the content `b`, which is not empty. `from_29`: the 29 series or later.
pub(crate) fn of(b: &[u8], from_29: bool) -> Value {
    if let Some(size) = pinned(b, from_29) {
        return Value::Integer(size);
    }
    assume(Assumption::BlobStoredSizeRule);
    // Up to 4 bytes only four equal bytes have a repeat, and they are 10 on every version (corpus PR 2813, SameLetter4).
    if from_29 || b.len() <= 4 || !has_three_bytes_twice(b) {
        Value::Integer(by_rule(b))
    } else {
        crate::placeholder_output::stored_size_at_least(LEAST)
    }
}

/// 4 bytes plus the length of the raw deflate stream. The zlib-rs backend of flate2 gives the lengths of zlib-ng.
fn by_rule(b: &[u8]) -> i32 {
    let mut stream = flate2::write::DeflateEncoder::new(std::io::sink(), flate2::Compression::new(6));
    stream
        .write_all(b)
        .and_then(|()| stream.try_finish())
        .expect("compressing into a sink does not fail");
    4 + stream.total_out() as i32
}

/// The stored size of `b` when the pinned corpus has it, so that it needs no assumption:
/// - 40 digits: 19 (corpus:"LT BlobCalc"/RF_CompanyInformationPicture_GetWithoutCalcFields_Write, `before write`);
/// - 'stored' 12 (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_OutStreamNotWritten_Modify), 'a long stored value' 25
///   (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_ShorterWrite_Modify), 'into field' 16 (corpus:"LT DE Blob ToRecordRef",
///   `modified length before calcfields`);
/// - 3 MB of `x` and 7 `y`: 3072 (corpus:"LT Y57 Blob Length Integer"/BlobLength_IntoInteger `after_get_int`);
/// - from the 29 series, 1, 2, 5, 100, 10000 and 100000 `x`: 7, 8, 11, 10, 31, 118 (corpus:"LT PnA Blob Length"/Length_ByStoredSize);
/// - content of 2 to 5, 8 and 12 bytes in which no three bytes occur twice: 6 more than its length (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_LongerWrite_Modify
///   'ab', RF_GetWithoutCalcFields_ShorterWrite_Modify 'new'; corpus:"LT StT Streams"/LengthNeedsCalcFields 'abcd';
///   corpus:"Probe Streams Contracts"/Blob_Length_WithoutCalcFields_ReportsTheStoredSize 'hello';
///   corpus:"LT BAC Tests"/Persistent_InsertedRecord_Blob 'inserted', Persistent_WithoutSetAutoCalcFields_Blob 'bravo-longer').
fn pinned(b: &[u8], from_29: bool) -> Option<i32> {
    let n = b.len();
    let one_letter = || b.iter().all(|c| *c == b'x');
    match (b, b.len()) {
        (b"0123456789012345678901234567890123456789", _) => return Some(19),
        (b"stored" | b"into field" | b"a long stored value", _) => return Some(n as i32 + 6),
        (b"xxxxx", _) if from_29 => return Some(11),
        (_, 100) if from_29 && one_letter() => return Some(10),
        (_, 10_000) if from_29 && one_letter() => return Some(31),
        (_, 100_000) if from_29 && one_letter() => return Some(118),
        _ if is_three_mb_and_seven(b) => return Some(3072),
        _ => {}
    }
    let measured_length = matches!(n, 2..=5 | 8 | 12) || (n == 1 && from_29);
    // The contents of these pins have no repeat, so one with a repeat is not among them, also when it gets no shorter.
    let is_measured = measured_length && !has_three_bytes_twice(b) && by_rule(b) == n as i32 + 6;
    is_measured.then_some(n as i32 + 6)
}

/// Three bytes are the shortest repeat a deflate library shortens. Without one, only the letter counts decide the length of the
/// stream, so every library writes the same length.
fn has_three_bytes_twice(b: &[u8]) -> bool {
    let mut seen = std::collections::HashSet::new();
    !b.windows(3).all(|three| seen.insert(three))
}

/// 3 MB of `x` and 7 `y`, the content of [`pinned`]'s 3072.
fn is_three_mb_and_seven(b: &[u8]) -> bool {
    const X: usize = 3 * 1024 * 1024;
    b.len() == X + 7 && b[..X].iter().all(|c| *c == b'x') && b[X..].iter().all(|c| *c == b'y')
}

#[cfg(test)]
mod tests {
    use super::*;

    fn x(n: usize) -> Vec<u8> {
        vec![b'x'; n]
    }

    /// Every size main had as a list (stream.rs `blob_length_of` before issue 11854), by the content the corpus stored.
    #[test]
    fn the_rule_gives_every_pinned_size() {
        let three_mb = [x(3 * 1024 * 1024), vec![b'y'; 7]].concat();
        let texts: [(&[u8], i32); 11] = [
            (b"ab", 8),
            (b"new", 9),
            (b"abcd", 10),
            (b"hello", 11),
            (b"alpha", 11),
            (b"inserted", 14),
            (b"bravo-longer", 18),
            (b"stored", 12),
            (b"a long stored value", 25),
            (b"into field", 16),
            (b"0123456789012345678901234567890123456789", 19),
        ];
        for (b, size) in texts.into_iter().chain([(&three_mb[..], 3072)]) {
            assert_eq!(by_rule(b), size, "rule, {} bytes", b.len());
            for from_29 in [false, true] {
                assert_eq!(pinned(b, from_29), Some(size), "pinned, {} bytes", b.len());
            }
        }
        for (n, size) in [(1, 7), (2, 8), (5, 11), (100, 10), (10_000, 31), (100_000, 118)] {
            assert_eq!(by_rule(&x(n)), size, "rule, {n} x");
            assert_eq!(pinned(&x(n), true), Some(size), "pinned, {n} x");
        }
    }

    /// The pseudo-random numbers of the corpus helpers `WriteLetters` and `WriteBytes` (LTPnABlobLength.Codeunit.al).
    fn random(n: usize, modulus: u64) -> impl Iterator<Item = u8> {
        std::iter::successors(Some(12345u64), |v| Some(v * 16807 % 2_147_483_647))
            .skip(1)
            .take(n)
            .map(move |v| (v % modulus) as u8)
    }

    fn letters(n: usize) -> Vec<u8> {
        random(n, 26).map(|v| b'a' + v).collect()
    }

    /// `XmlText` of the same codeunit.
    fn xml(target: usize) -> Vec<u8> {
        let mut text = String::from(r#"<?xml version="1.0" encoding="utf-8"?><Import>"#);
        for line in 1.. {
            if text.len() >= target - 9 {
                break;
            }
            text += &format!("<Line><No>{line:05}</No><Desc>Item description</Desc></Line>");
        }
        (text + "</Import>").into_bytes()
    }

    /// The 46 cells of corpus PR 2813, Blob_LengthBeforeCalcFields_* (LTPnABlobLength.Codeunit.al): the content, its stored size, and
    /// whether the corpus asserts that size in the 27 and 28 series too. The other 14 are asserted from the 29 series only.
    fn cells() -> Vec<(Vec<u8>, i32, bool)> {
        const CALL_STACK: &str = "\"ERR Tests\"(CodeUnit 50100).CreateLog line 12 - My App by My Publisher version 1.0.0.0\\\
                                  \"ERR Tests\"(CodeUnit 50100).OnRun(Trigger) line 3 - My App by My Publisher version 1.0.0.0";
        const NO_REPEAT: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-";
        const SENTENCE: &[u8] = b"This is a sample Error.";
        let mut cells: Vec<(Vec<u8>, i32, bool)> = Vec::new();
        for n in [6, 7, 9, 10, 11, 13, 16, 20, 24, 32, 48, 64] {
            cells.push((NO_REPEAT[..n].to_vec(), n as i32 + 6, true));
        }
        // Sentence23 and the four `Way` cells (Modify, two writes, a temporary record, rewritten shorter) store the same content.
        for _ in 0..5 {
            cells.push((SENTENCE.to_vec(), 29, false));
        }
        cells.push(([SENTENCE, &[0]].concat(), 30, false));
        cells.push((b"ABxyAB".to_vec(), 12, true));
        cells.push((b"ABCABC".to_vec(), 12, true));
        cells.push((b"ABCxyzuvABC".to_vec(), 17, true));
        cells.push((b"ABCDxyzuvABCD".to_vec(), 19, false));
        cells.push((CALL_STACK.into(), 111, true));
        for (n, size) in [(3, 9), (4, 10), (6, 9), (10, 9), (258, 10), (259, 10), (260, 9)] {
            cells.push((x(n), size, true));
        }
        cells.push((x(5), 11, false));
        cells.push((x(1000), 16, false));
        for (n, size, before_29) in [
            (50, 51, true),
            (100, 81, true),
            (200, 141, true),
            (400, 260, false),
            (1000, 620, false),
            (4000, 2414, false),
        ] {
            cells.push((letters(n), size, before_29));
        }
        for (n, size) in [(1, 7), (8, 14), (24, 31), (100, 109), (1000, 1009), (40_000, 40_019)] {
            cells.push((random(n, 256).collect(), size, true));
        }
        cells.push((xml(600), 133, false));
        cells.push((xml(3800), 277, false));
        cells
    }

    #[test]
    fn the_rule_gives_the_sizes_of_the_open_probe() {
        let cells = cells();
        assert_eq!(cells.len(), 46);
        assert_eq!(cells.iter().filter(|(.., before_29)| !before_29).count(), 14);
        for (b, size, _) in &cells {
            let shown = String::from_utf8_lossy(&b[..b.len().min(30)]);
            assert_eq!(by_rule(b), *size, "{} bytes, {shown}", b.len());
            assert!(
                matches!(of(b, true), Value::Integer(i) if i == *size),
                "{} bytes, {shown}",
                b.len()
            );
        }
    }

    /// Ten contents, seven of them 4000 bytes or more, measured in a standalone extension on a local BC of the 28 series, minor 5 (Linux), not in the corpus: the
    /// backend gives zlib-ng's lengths beyond the sizes of the corpus cells too.
    #[test]
    fn the_rule_gives_the_sizes_of_large_contents() {
        let large = [
            (letters(4000), 4000, 2414),
            (letters(70_000), 70_000, 42_408),
            (letters(100_000), 100_000, 60_615),
            (letters(300_000), 300_000, 181_925),
            (xml(100_000), 100_015, 4748),
            (xml(300_000), 300_047, 14_105),
            (random(100_000, 256).collect(), 100_000, 100_039),
            (x(4), 4, 10),
            (b"abcxyabc".to_vec(), 8, 14),
            (x(12), 12, 9),
        ];
        for (b, length, size) in large {
            assert_eq!(b.len(), length);
            assert_eq!(by_rule(&b), size, "{length} bytes");
        }
    }

    /// Before the 29 series a measured content has its number when no library finds anything to shorten. That is never one of the 14
    /// contents that Windows and Linux store in another size. The other 9 with one size stay unknown.
    #[test]
    fn a_content_without_a_repeat_has_one_size_on_every_host() {
        let mut numbers = 0;
        for (b, size, before_29) in cells() {
            match of(&b, false) {
                Value::Integer(i) => {
                    assert!(before_29 && i == size, "{} bytes: {i}", b.len());
                    numbers += 1;
                }
                Value::PlaceholderSize(_) => assert!(has_three_bytes_twice(&b), "{} bytes", b.len()),
                other => panic!("{other:?}"),
            }
        }
        assert_eq!(numbers, 46 - 14 - 9);
    }

    /// Limit of ADR-040 (amendment of 2026-12-25): from the 29 series every content has a number, before it only one that is stored
    /// alike on every host. No content is stored in less than the least size.
    #[test]
    fn the_size_is_unknown_only_before_the_29_series() {
        let mixed: Vec<u8> = (0..5000u32).map(|i| (i * i % 251) as u8).collect();
        for n in [1, 3, 6, 12, 23, 259, 1000, 5000] {
            for b in [x(n), mixed[..n].to_vec()] {
                assert!(by_rule(&b) >= LEAST, "{n} bytes");
                assert!(
                    matches!(of(&b, true), Value::Integer(i) if i == by_rule(&b)),
                    "{n} bytes"
                );
                let known = b.len() <= 4 || !has_three_bytes_twice(&b);
                assert_eq!(matches!(of(&b, false), Value::PlaceholderSize(_)), !known, "{n} bytes");
            }
        }
    }

    /// The old list gave 6 more than the length to every content of 5, 8 and 12 bytes, also to one that shrinks. A content of a pinned
    /// length in which three bytes occur twice is not pinned, also when nothing gets shorter: the pins have no such content.
    #[test]
    fn a_short_content_with_a_repeat_is_not_pinned_by_its_length() {
        for from_29 in [false, true] {
            for b in [b"xxxx".to_vec(), b"abcxyabc".to_vec(), x(8), x(12)] {
                assert_eq!(pinned(&b, from_29), None, "{} bytes, {from_29}", b.len());
            }
        }
        assert_eq!(pinned(&x(5), false), None);
        assert_eq!(by_rule(&x(12)), 9);
        // The number main gave stays: 4 bytes (SameLetter4 of corpus PR 2813), and from the 29 series 8 bytes that do not shrink.
        assert!(matches!(of(b"xxxx", false), Value::Integer(10)));
        assert!(matches!(of(b"abcxyabc", true), Value::Integer(14)));
    }
}

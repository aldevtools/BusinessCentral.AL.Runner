//! The stored size of a compressed Blob: what `Blob.Length` gives before CalcFields for content that is not empty
//! (al-runner issue 11854). Entry: [`of`].
//!
//! From the 29 series on it is 4 bytes plus the length of the content as a raw deflate stream (zlib-ng, level 6), on every host
//! ([`by_rule`]). In the 27 and 28 series the host decides which library compresses, so the same content has another size on Windows
//! than on Linux: only the contents the corpus pins have a number there, any other size is unknown and at least [`LEAST`]
//! (ADR-040, amendment of 2026-12-25). An empty Blob (0) and a field with `Compressed = false` (the content's size) do not come here:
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
    match from_29 {
        true => Value::Integer(by_rule(b)),
        false => crate::placeholder_output::stored_size_at_least(LEAST),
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
/// - content of 2 to 5, 8 and 12 bytes that does not shrink: 6 more than its length (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_LongerWrite_Modify
///   'ab', RF_GetWithoutCalcFields_ShorterWrite_Modify 'new'; corpus:"LT StT Streams"/LengthNeedsCalcFields 'abcd';
///   corpus:"Probe Streams Contracts"/Blob_Length_WithoutCalcFields_ReportsTheStoredSize 'hello';
///   corpus:"LT BAC Tests"/Persistent_InsertedRecord_Blob 'inserted', Persistent_WithoutSetAutoCalcFields_Blob 'bravo-longer').
fn pinned(b: &[u8], from_29: bool) -> Option<i32> {
    let n = b.len();
    let one_letter = || b.iter().all(|c| *c == b'x');
    match (b, b.len()) {
        (b"0123456789012345678901234567890123456789", _) => return Some(19),
        (b"stored" | b"into field" | b"a long stored value", _) => return Some(n as i32 + 6),
        (_, 100) if from_29 && one_letter() => return Some(10),
        (_, 10_000) if from_29 && one_letter() => return Some(31),
        (_, 100_000) if from_29 && one_letter() => return Some(118),
        _ if is_three_mb_and_seven(b) => return Some(3072),
        _ => {}
    }
    let measured_length = matches!(n, 2..=5 | 8 | 12) || (n == 1 && from_29);
    // Where the host decides, content is stored alike only when no library finds anything to shorten: up to 4 bytes (3 and 4 times
    // one letter: corpus PR 2813), else no three bytes twice. Searched only for the measured lengths, so never in a large content.
    let is_measured = measured_length && (from_29 || n <= 4 || !has_three_bytes_twice(b)) && by_rule(b) == n as i32 + 6;
    is_measured.then_some(n as i32 + 6)
}

fn has_three_bytes_twice(b: &[u8]) -> bool {
    let threes: Vec<_> = b.windows(3).collect();
    threes.iter().enumerate().any(|(i, t)| threes[..i].contains(t))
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

    /// Cells of corpus PR 2813 (LTPnABlobLength.Codeunit.al): the same letter, and content nothing repeats in.
    #[test]
    fn the_rule_gives_the_sizes_of_the_open_probe() {
        for (n, size) in [
            (3, 9),
            (4, 10),
            (6, 9),
            (10, 9),
            (258, 10),
            (259, 10),
            (260, 9),
            (1000, 16),
        ] {
            assert_eq!(by_rule(&x(n)), size, "{n} x");
        }
        assert_eq!(by_rule(b"This is a sample Error."), 29);
        assert_eq!(by_rule(b"ABCDxyzuvABCD"), 19);
        assert_eq!(
            by_rule(b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-"),
            70
        );
    }

    /// Limit of ADR-040 (amendment of 2026-12-25): from the 29 series every content has a number; before it only a pinned one has,
    /// and no content is stored in less than the least size.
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
                let known = pinned(&b, false).is_some();
                assert_eq!(matches!(of(&b, false), Value::PlaceholderSize(_)), !known, "{n} bytes");
            }
        }
    }

    /// The old list gave 6 more than the length to every content of 5, 8 and 12 bytes, also to one that shrinks.
    #[test]
    fn a_short_content_that_shrinks_is_not_pinned_by_its_length() {
        assert_eq!(pinned(&x(12), true), None);
        assert_eq!(by_rule(&x(12)), 9);
        for n in [5, 8, 12] {
            assert_eq!(pinned(&x(n), false), None, "{n} x");
        }
    }
}

//! What a variable's stream hands to the next one, which runs carry the assumption's mark, and where a raising read stops.
//! The read values are the cells of the neighbor app and of the entry `instream-unicode-reader-kept`.

use super::*;
use crate::assumptions::{Assumption, clear_hits, marked};
use crate::stream::new_blob;

fn on_blob(bytes: &[u8], enc: Encoding, reader: TextReader) -> InState {
    let b = new_blob();
    b.borrow_mut().bytes.extend_from_slice(bytes);
    let mut s = InState::of_blob_field(b, enc);
    s.reader = reader;
    s
}

/// The encoding that serves a text read of `s`, which reads nothing.
fn served_by(s: &mut InState) -> Encoding {
    clear_hits();
    s.read_text_as(true, |s, _| Ok(s.enc)).expect("served").0
}

fn mark() -> bool {
    marked(Assumption::InstreamUnicodeReaderKept)
}

#[test]
fn the_first_text_read_decides_and_only_a_switch_is_marked() {
    let mut s = on_blob(b"abcd", Encoding::Utf8, TextReader::Unset);
    assert_eq!(served_by(&mut s), Encoding::Utf8);
    assert!(!mark());
    let next = carried(&LibraryValue::InStream(s));
    assert_eq!(next, TextReader::Of(Encoding::Utf8));
    let mut s = on_blob(b"abcd", Encoding::Utf16, next);
    assert_eq!(served_by(&mut s), Encoding::Utf8);
    assert!(mark());
    assert_eq!((s.enc, s.reader), (Encoding::Utf16, next));
    let mut s = on_blob(b"abcd", Encoding::MsDos, next);
    assert_eq!(served_by(&mut s), Encoding::MsDos);
    assert!(!mark());
}

#[test]
fn a_shape_that_is_not_measured_decodes_as_the_stream_says() {
    let kept = TextReader::Of(Encoding::Utf8);
    for bytes in [
        &b"\xEF\xBB\xBFab"[..],
        b"\xFF\xFEa\0",
        b"a\0",
        b"",
        b"\0\xD8",
        b"ab\xE2\x82",
    ] {
        let mut s = on_blob(bytes, Encoding::Utf16, kept);
        assert_eq!(served_by(&mut s), Encoding::Utf16, "{bytes:?}");
        assert!(!mark());
    }
    let mut lone_surrogate = on_blob(b"\0\xD8", Encoding::Utf8, TextReader::Of(Encoding::Utf16));
    assert_eq!(served_by(&mut lone_surrogate), Encoding::Utf8);
    let changes: [fn(&mut InState); 3] = [
        |s| s.shared_by_assign = true,
        |s| s.moved_by_call = true,
        |s| s.on_blob_field = false,
    ];
    for change in changes {
        let mut s = on_blob(b"abcd", Encoding::Utf16, kept);
        change(&mut s);
        assert_eq!(served_by(&mut s), Encoding::Utf16);
        assert!(!mark());
    }
}

#[test]
fn a_variable_whose_decoder_is_not_followed_stays_so() {
    assert_eq!(carried(&LibraryValue::Empty), TextReader::Unset);
    assert_eq!(carried(&LibraryValue::ClearedStream), TextReader::Unknown);
    let mut shared = on_blob(b"abcd", Encoding::Utf8, TextReader::Of(Encoding::Utf8));
    shared.shared_by_assign = true;
    assert_eq!(carried(&LibraryValue::InStream(shared)), TextReader::Unknown);
    let other_source = InState::snapshot(b"abcd".to_vec(), Encoding::Utf8);
    assert_eq!(carried(&LibraryValue::InStream(other_source)), TextReader::Unknown);
    let mut unknown = on_blob(b"abcd", Encoding::Utf8, TextReader::Unknown);
    served_by(&mut unknown);
    assert_eq!(unknown.reader, TextReader::Unknown);
    // A first read that is not measured leaves the decoder open.
    let mut empty = on_blob(b"", Encoding::Utf8, TextReader::Unset);
    served_by(&mut empty);
    assert_eq!(empty.reader, TextReader::Unknown);
}

#[test]
fn a_read_the_kept_decoder_refuses_keeps_the_answer_of_the_stream() {
    let mut s = on_blob(b"abcd", Encoding::Utf16, TextReader::Of(Encoding::Utf8));
    clear_hits();
    let (enc, own) = s
        .read_text_as(true, |s, kept| {
            s.pos.set(3);
            s.hit_end = true;
            if kept {
                crate::native::unsupported("refused")
            } else {
                Ok(s.enc)
            }
        })
        .expect("served");
    assert_eq!((enc, own, mark()), (Encoding::Utf16, None, false));
}

#[test]
fn a_raising_read_stops_at_the_same_place_also_after_a_drain() {
    let mut s = on_blob(b"e\xD6xx", Encoding::Utf16, TextReader::Of(Encoding::Utf8));
    let got = s.read_text_as(true, |s, _| {
        s.drain();
        Err::<(), _>(crate::stream_read_len::invalid_data())
    });
    assert!(got.is_err());
    assert_eq!(s.pos.get(), 3);
}

#[test]
fn no_kept_decoder_serves_a_code() {
    for (code, want) in [(true, Encoding::Utf16), (false, Encoding::Utf8)] {
        let mut s = on_blob(b"abcd", Encoding::Utf16, TextReader::Of(Encoding::Utf8));
        let mut used = None;
        let read = |s: &mut InState| {
            used = Some(s.enc);
            Ok((String::new(), 0))
        };
        s.read_counted_as(true, code, read).expect("read");
        assert_eq!(used, Some(want), "{code}");
    }
}

#[test]
fn a_switch_is_lifted_where_both_decoders_answer_the_same() {
    let lifted = |bytes: &[u8], pos: usize, enc: Encoding, reader: TextReader| {
        let mut s = on_blob(bytes, enc, reader);
        s.pos.set(pos);
        clear_hits();
        (
            s.lift_switch_refusal(Signal::Unsupported("switch".into()), true)
                .is_ok(),
            mark(),
        )
    };
    let kept = TextReader::Of(Encoding::Utf8);
    let into_code = on_blob(b"a\0", Encoding::Utf16, kept);
    assert!(
        into_code
            .lift_switch_refusal(Signal::Unsupported("switch".into()), false)
            .is_err()
    );
    assert_eq!(lifted(b"ab", 2, Encoding::Utf16, kept), (true, true));
    assert_eq!(lifted(b"a\0", 0, Encoding::Utf16, kept), (true, true));
    assert_eq!(lifted(b"ab", 1, Encoding::Utf16, kept), (false, false));
    assert_eq!(lifted(b"ab", 0, Encoding::Utf16, kept), (false, false));
    assert_eq!(lifted(b"ab", 2, Encoding::Utf8, kept), (false, false));
    assert_eq!(lifted(b"ab", 2, Encoding::Utf16, TextReader::Unknown), (false, false));
}

#[test]
fn a_read_that_raises_moves_past_the_byte_that_stopped_the_decoder() {
    // `E9 00 68 00`: the next read answers `h`; `FF FE 61`: one error per byte (LinesAndMarks).
    assert_eq!(past_invalid_utf8(b"\xE9\0h\0"), 2);
    assert_eq!(past_invalid_utf8(b"\xFF\xFEa"), 1);
    assert_eq!(past_invalid_utf8(b"\xFEa"), 1);
    assert_eq!(past_invalid_utf8(b"abc"), 0);
}

//! The end of a stream after `ReadText(Text)` (`InState::note_whole_read_text`, `first_read_at_end`, `moved_by_call`): corpus PR 1978
//! ImageHandlerResourceStreamsEos.al 'LT IHE Read Matrix' (H2_*) and 'LT IHE Reset Matrix' (H1_Text_Ctor_ReadTextReset).

use super::*;

fn stream(bytes: &[u8]) -> InState {
    InState::snapshot(bytes.to_vec(), Encoding::MsDos).made_by(Made::Resource)
}

/// A typed read at the end, a Byte or not.
fn read_at_end(s: &mut InState, byte: bool) -> bool {
    InState::first_read_at_end(&mut s.hit_end, &mut s.ended_by_read_text, true, byte)
}

/// A `ReadText(Text)` from `from` that left the stream at `pos`.
fn read_text(s: &mut InState, from: usize, pos: usize) {
    s.pos.set(pos);
    s.note_whole_read_text(from, false);
}

#[test]
fn a_whole_read_text_makes_the_next_byte_read_raise_whatever_the_last_byte_is() {
    for bytes in [&b"hello"[..], b"line\n", b"line\r", b"line\0", b"line\r\n"] {
        let mut s = stream(bytes);
        read_text(&mut s, 0, bytes.len());
        assert!(s.hit_end && s.ended_by_read_text, "{bytes:?}");
        assert!(!read_at_end(&mut s, true), "{bytes:?}: the Byte read raises");
    }
}

#[test]
fn only_a_whole_read_from_the_start_of_an_ms_dos_stream_never_moved_by_a_call_is_served() {
    let served = |edit: &dyn Fn(&mut InState)| {
        let mut s = stream(b"hello");
        edit(&mut s);
        read_text(&mut s, 0, 5);
        s.hit_end
    };
    assert!(served(&|_| {}));
    assert!(
        !served(&|s| s.moved_by_call = true),
        "a stream moved by ResetPosition or Position := is not measured"
    );
    assert!(!served(&|s| s.enc = Encoding::Utf8), "another encoding is not measured");
    assert!(
        !served(&|s| s.handed_to_content = true),
        "a marked stream is not measured"
    );
    let mut after_start = stream(b"hello");
    read_text(&mut after_start, 1, 5);
    assert!(!after_start.hit_end, "a read from after the start is not measured");
    let mut short = stream(b"hello");
    read_text(&mut short, 0, 2);
    assert!(!short.hit_end, "a read that stopped before the end is not at it");
}

#[test]
fn another_type_than_a_byte_answers_as_on_main_after_the_read_text() {
    let mut s = stream(b"hello");
    read_text(&mut s, 0, 5);
    assert!(
        read_at_end(&mut s, false),
        "an Integer read answers 0 first, as without the ReadText"
    );
    assert!(!read_at_end(&mut s, true), "a Byte read after it raises");
}

#[test]
fn a_read_that_hit_the_end_after_the_read_text_makes_it_main_s_end() {
    let mut s = stream(b"hello");
    read_text(&mut s, 0, 5);
    assert!(read_at_end(&mut s, false));
    assert!(!s.ended_by_read_text, "the Integer read hit the end like on main");
    assert!(!read_at_end(&mut s, false), "and a second read of any type raises");
}

#[test]
fn a_reset_clears_the_end_the_read_text_set_and_nothing_else() {
    let mut s = stream(b"hello");
    read_text(&mut s, 0, 5);
    s.pos.set(0);
    s.moved_by_call();
    assert!(!s.hit_end && s.moved_by_call);
    let mut ended_by_a_read = stream(b"hello");
    ended_by_a_read.hit_end = true;
    ended_by_a_read.moved_by_call();
    assert!(ended_by_a_read.hit_end, "an end another read set stays, as on main");
}

#[test]
fn only_a_resource_stream_and_a_temp_blob_stream_are_measured_sources() {
    let whole = |mut s: InState, temp_blob: bool| {
        s.pos.set(5);
        s.note_whole_read_text(0, temp_blob);
        s.hit_end
    };
    let bytes = || b"hello".to_vec();
    assert!(whole(
        InState::snapshot(bytes(), Encoding::MsDos).made_by(Made::Resource),
        false
    ));
    assert!(
        !whole(InState::snapshot(bytes(), Encoding::MsDos), false),
        "another maker of a snapshot"
    );
    assert!(!whole(
        InState::snapshot(bytes(), Encoding::MsDos).made_by(Made::HttpContent),
        false
    ));
    assert!(!whole(
        InState::snapshot(bytes(), Encoding::MsDos).made_by(Made::RdlcLayout),
        false
    ));
    let blob = || {
        let b = new_blob();
        b.borrow_mut().bytes = bytes();
        b
    };
    assert!(
        whole(InState::of_blob_field(blob(), Encoding::MsDos), true),
        "a Temp Blob stream"
    );
    assert!(
        !whole(InState::of_blob_field(blob(), Encoding::MsDos), false),
        "a stored Blob field, a file or any other Blob stream"
    );
}

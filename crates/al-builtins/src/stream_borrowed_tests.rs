//! The plumbing of `stream_borrowed` that AL cannot see alone: what counts as an AL use, which stream is opened, and which runs
//! carry the assumption's mark. The measured values are the cells of corpus PR 2641 (codeunit 95301).

use super::*;
use crate::assumptions::{add_hit_bits, clear_hits, take_hit_bits};
use crate::library_kind::LibraryKind;
use crate::stream::{BlobRef, Encoding, new_blob};
use std::cell::RefCell;
use std::rc::Rc;

fn blob(bytes: &[u8]) -> BlobRef {
    let b = new_blob();
    b.borrow_mut().bytes.extend_from_slice(bytes);
    b
}

fn in_stream(s: InState) -> Value {
    Value::Library(LibraryKind::InStream, Rc::new(RefCell::new(LibraryValue::InStream(s))))
}

fn on(b: &BlobRef) -> Value {
    in_stream(InState::live(b.clone(), Encoding::default()))
}

fn al_uses(v: &mut Value) {
    with_in(Some(v), |_| Ok(())).expect("served");
}

fn marked() -> bool {
    let bits = take_hit_bits();
    add_hit_bits(bits);
    bits.has(Assumption::GZipReadContent)
}

/// A .NET call that reads to the end.
fn read_all(lent: &mut Lent, v: &mut Value) -> Vec<u8> {
    let (from, rest) = lent.rest(v, |b| b.to_vec()).expect("served").expect("a Blob");
    lent.took(v, from + rest.len());
    rest
}

#[test]
fn only_a_later_use_is_marked() {
    clear_hits();
    let b = blob(b"abc");
    let mut v = on(&b);
    let mut lent = open(&v).expect("a Blob");
    assert_eq!(read_all(&mut lent, &mut v), b"abc".to_vec());
    assert!(lent.untouched(&v));
    assert!(!marked(), "a first read is main's");
    al_uses(&mut v);
    assert!(marked(), "AL finds its position where it was");
    assert!(!lent.untouched(&v));
    assert_eq!(read_all(&mut lent, &mut v), b"abc".to_vec());
    clear_hits();
}

#[test]
fn a_reader_that_passes_by_the_stream_methods_is_a_use_too() {
    // `XmlDocument.ReadFrom`, an XMLport import and `Media.ImportStream` follow the stream; .NET code gets it as an argument.
    let follow = |v: &Value| {
        in_state_of(v, |s| crate::stream_live_view::follow_for_read(s).expect("served"));
    };
    for other in [follow, handed_to_dotnet] {
        clear_hits();
        let b = blob(b"abc");
        let mut v = on(&b);
        let mut lent = open(&v).expect("a Blob");
        read_all(&mut lent, &mut v);
        assert!(!marked());
        other(&v);
        assert!(marked());
        assert!(!lent.untouched(&v));
    }
    clear_hits();
}

#[test]
fn two_readers_share_the_position_until_one_is_opened() {
    let b = blob(b"abc");
    let mut v = on(&b);
    let (mut one, mut two) = (open(&v).expect("a Blob"), open(&v).expect("a Blob"));
    assert_eq!(read_all(&mut one, &mut v), b"abc".to_vec());
    assert_eq!(read_all(&mut two, &mut v), Vec::<u8>::new());
    assert!(one.untouched(&v));
    let mut three = open(&v).expect("a Blob");
    assert_eq!(read_all(&mut three, &mut v), b"abc".to_vec());
    // One that raised after its first bytes.
    three.took(&v, 2);
    assert_eq!(read_all(&mut one, &mut v), b"c".to_vec());
    clear_hits();
}

#[test]
fn a_stream_created_again_leaves_the_reader_its_own() {
    let (b, other) = (blob(b"abc"), blob(b"other"));
    let mut v = on(&b);
    let mut lent = open(&v).expect("a Blob");
    let replace = |with: &BlobRef| {
        let Value::Library(_, h) = &v else { unreachable!() };
        *h.borrow_mut() = LibraryValue::InStream(InState::live(with.clone(), Encoding::default()));
    };
    replace(&other);
    assert!(lent.untouched(&v));
    assert_eq!(read_all(&mut lent, &mut v), b"abc".to_vec());
    assert_eq!(read_all(&mut lent, &mut v), Vec::<u8>::new());
    // Another stream of its Blob is used.
    al_uses(&mut on(&b));
    assert!(!lent.untouched(&v));
    assert_eq!(read_all(&mut lent, &mut v), b"abc".to_vec());
    // The Blob is gone.
    drop(b);
    assert!(!lent.untouched(&v));
    assert!(lent.rest(&mut v, |b| b.to_vec()).expect("served").is_none());
    clear_hits();
}

#[test]
fn a_change_of_the_blob_is_seen() {
    let b = blob(b"abc");
    let mut v = on(&b);
    let mut lent = open(&v).expect("a Blob");
    // A CreateOutStream alone changes nothing.
    b.borrow_mut().line_breaks.note_out_open(Encoding::default(), false);
    b.borrow_mut().content_edits += 1;
    assert!(lent.untouched(&v));
    b.borrow_mut().content_edits += 1;
    assert!(!lent.untouched(&v), "loaded again");
    assert_eq!(read_all(&mut lent, &mut v), b"abc".to_vec());
    assert!(lent.untouched(&v));
    b.borrow_mut().write_pos = 0;
    crate::stream::write_bytes(&b, b"");
    assert_eq!(
        read_all(&mut lent, &mut v),
        b"abc".to_vec(),
        "a write of nothing puts .NET where the writer stands"
    );
    crate::stream::write_bytes(&b, b"x");
    assert!(!lent.untouched(&v));
    assert_eq!(read_all(&mut lent, &mut v), b"bc".to_vec(), "behind the written byte");
    clear_hits();
}

#[test]
fn the_position_goes_with_the_blob_that_takes_the_place() {
    let (b, next) = (blob(b"abc"), blob(b"uvwxyz"));
    let v = on(&b);
    let mut lent = open(&v).expect("a Blob");
    lent.took(&v, 2);
    crate::stream_live_view::assigned_over(&b, &next);
    assert_eq!(next.borrow().live_view.dotnet.as_ref().map(|s| s.at), Some(2));
    assert!(lent.blob_alone().is_none());
    clear_hits();
}

#[test]
fn only_a_stream_of_a_blob_is_opened() {
    let snapshot = in_stream(InState::snapshot(b"abc".to_vec(), Encoding::default()));
    assert!(open(&snapshot).is_none());
    let file = blob(b"abc");
    file.borrow_mut().file = true;
    assert!(open(&on(&file)).is_none());
}

#[test]
fn a_copy_leaves_the_position_of_a_blob_and_moves_the_one_of_a_file() {
    for (file, position) in [(false, 2), (true, 5)] {
        clear_hits();
        let b = blob(b"<<xxxx");
        b.borrow_mut().write_pos = 2;
        b.borrow_mut().file = file;
        let state = LibraryValue::OutStream(b.clone(), Encoding::default(), None, None, Default::default());
        let mut out = Value::Library(LibraryKind::OutStream, Rc::new(RefCell::new(state)));
        write_in_place(&mut out, b"abc").expect("served");
        assert_eq!(
            (&b.borrow().bytes[..], b.borrow().write_pos),
            (&b"<<abcx"[..], position)
        );
        assert!(!marked());
        crate::stream::write_bytes(&b, b"y");
        assert_eq!(marked(), !file);
        // A write that reaches the end leaves nothing in front.
        crate::stream::write_bytes(&b, b"zzzzz");
        assert!(!b.borrow().dotnet_ahead);
    }
    clear_hits();
}

#[test]
fn a_write_after_a_copy_goes_where_its_route_says() {
    for (route, bytes, position) in [
        (Route::Stays, &b"XYcd"[..], 0),
        (Route::ToTheEnd, &b"XYcd"[..], 4),
        (Route::Unmeasured, &b"abcdXY"[..], 6),
    ] {
        clear_hits();
        let b = new_blob();
        write_in_place(&mut out_on(&b), b"abcd").expect("served");
        write_routed(&b, b"XY", route).expect("served");
        assert_eq!(
            (&b.borrow().bytes[..], b.borrow().write_pos),
            (bytes, position),
            "{route:?}"
        );
        assert!(marked(), "{route:?}");
        // A Blob loaded from its stored form has lost where the copy ended: main's position is its end.
        if route == Route::Unmeasured {
            b.borrow_mut().write_pos = 0;
            b.borrow_mut().dotnet_ahead = true;
            b.borrow_mut().live_view.copied_end = 0;
            write_routed(&b, b"!", route).expect("served");
            assert_eq!(&b.borrow().bytes[..], b"abcdXY!");
        }
        // Without a copy in front every route is the plain write, and `Stays` leaves the stream where it was.
        let plain = blob(b"");
        write_routed(&plain, b"XY", route).expect("served");
        let after = if route == Route::Stays { 0 } else { 2 };
        assert_eq!(
            (&plain.borrow().bytes[..], plain.borrow().write_pos),
            (&b"XY"[..], after)
        );
    }
    clear_hits();
}

#[test]
fn a_writer_without_a_cell_keeps_mains_answer_or_refuses_behind_a_kept_position() {
    // Main's bytes: the writer goes where main left the stream, unflagged, and so does the next one.
    clear_hits();
    let b = blob(b"");
    write_routed(&b, b"QUERY", Route::Stays).expect("served");
    write_routed(&b, b"pdf", Route::Unmeasured).expect("main's bytes");
    write_routed(&b, b"!", Route::StaysAfterCopy).expect("main's bytes");
    assert_eq!(&b.borrow().bytes[..], b"QUERYpdf!");
    assert!(crate::assumptions::take_hits().is_empty());
    // A second query over the first is flagged and leaves other bytes than main's: refused, nothing written.
    let b = blob(b"");
    for _ in 0..2 {
        write_routed(&b, b"QUERY", Route::Stays).expect("served");
    }
    assert!(!crate::assumptions::take_hits().is_empty());
    let refused = write_routed(&b, b"pdf", Route::Unmeasured);
    assert!(matches!(refused, Err(Signal::Unsupported(_))));
    assert_eq!(&b.borrow().bytes[..], b"QUERY");
    clear_hits();
}

fn out_on(b: &BlobRef) -> Value {
    let state = LibraryValue::OutStream(b.clone(), Encoding::default(), None, None, Default::default());
    Value::Library(LibraryKind::OutStream, Rc::new(RefCell::new(state)))
}

#[test]
fn a_file_and_a_blob_follow_the_same_position_rules() {
    clear_hits();
    for file in [false, true] {
        let at = |at| {
            let b = blob(b"DOC");
            b.borrow_mut().file = file;
            keep_position(&mut b.borrow_mut(), at, None);
            b
        };
        for (start, route, bytes, position) in [
            (0, Route::Stays, &b"\xEF\xBB\xBFQ"[..], 0),
            (1, Route::Stays, &b"DQC"[..], 1),
            (0, Route::ToTheEnd, &b"\xEF\xBB\xBFQ"[..], 4),
            (1, Route::ToTheEnd, &b"DQC"[..], 3),
            (1, Route::TextPort, &b"DQC"[..], 3),
        ] {
            let b = at(start);
            write_export(&b, b"\xEF\xBB\xBFQ", route).expect("served");
            assert_eq!(
                (&b.borrow().bytes[..], b.borrow().write_pos),
                (bytes, position),
                "{file} {start} {route:?}"
            );
        }
    }
    assert!(!crate::assumptions::take_hits().is_empty());
}

#[test]
fn save_as_csv_closes_the_stream_of_a_file_only() {
    clear_hits();
    let b = blob(b"");
    write_routed(&b, b"CSV", Route::SaveAsCsv).expect("served");
    write_routed(&b, b"X", Route::SaveAsCsv).expect("served");
    assert_eq!(&b.borrow().bytes[..], b"XSV");
    let b = blob(b"");
    b.borrow_mut().file = true;
    write_routed(&b, b"CSV", Route::SaveAsCsv).expect("served");
    // A writer whose error behind the save is not measured keeps main's answer: it writes on (al-runner issue 12506).
    for route in [Route::Stays, Route::Unmeasured] {
        write_routed(&b, b"Q", route).expect("main's answer");
    }
    // Neither write opens the File's stream again.
    let stream = LibraryValue::OutStream(b.clone(), Encoding::default(), None, Some(0), Default::default());
    let stream = Value::Library(LibraryKind::OutStream, Rc::new(RefCell::new(stream)));
    let raised = crate::file_streams::write_text_check(Some(&stream));
    assert!(matches!(raised, Err(Signal::Error(_))), "{raised:?}");
    assert_eq!(&b.borrow().bytes[..], b"CSVQQ");
    clear_hits();
}

#[test]
fn an_unmeasured_writer_goes_behind_everything_written_since_the_first_copy() {
    // A longer export over the copy, and a short copy over a long one.
    let b = new_blob();
    write_in_place(&mut out_on(&b), b"abcd").expect("served");
    write_routed(&b, b"QUERY!", Route::Stays).expect("served");
    write_routed(&b, b"json", Route::Unmeasured).expect("served");
    assert_eq!(&b.borrow().bytes[..], b"QUERY!json");
    let b = new_blob();
    write_in_place(&mut out_on(&b), b"abcdef").expect("served");
    write_in_place(&mut out_on(&b), b"xy").expect("served");
    write_routed(&b, b"json", Route::Unmeasured).expect("served");
    assert_eq!(&b.borrow().bytes[..], b"xycdefjson");
    clear_hits();
}

#[test]
fn every_later_use_is_marked_until_the_stream_is_created_again() {
    let b = blob(b"abc");
    let mut v = on(&b);
    let mut lent = open(&v).expect("a Blob");
    read_all(&mut lent, &mut v);
    for _ in 0..2 {
        clear_hits();
        al_uses(&mut v);
        assert!(marked());
    }
    clear_hits();
    al_uses(&mut on(&b));
    assert!(!marked());
    clear_hits();
}

/// Whether a whole `CopyStream` from an `InStream` of `from` into `out` cuts.
fn cuts(out: &BlobRef, from: &BlobRef) -> bool {
    copy_cuts(out, &InState::live(from.clone(), Encoding::default()))
}

#[test]
fn a_whole_copy_cuts_only_where_a_cell_shows_it() {
    let b = blob(b"abcd");
    assert!(!cuts(&b, &blob(b"xy")), "no GZipStream");
    let _lent = open(&on(&b)).expect("a Blob");
    assert!(cuts(&b, &blob(b"xy")));
    let b = blob(b"abcd");
    write_in_place(&mut out_on(&b), b"xy").expect("served");
    assert!(cuts(&b, &blob(b"xy")));
    clear_hits();
}

#[test]
fn a_blob_copied_into_itself_is_not_cut() {
    let b = blob(b"abcd");
    let _lent = open(&on(&b)).expect("a Blob");
    assert!(!cuts(&b, &b), "no cell has this copy");
    assert!(cuts(&b, &blob(b"xy")));
    clear_hits();
}

#[test]
fn a_port_writes_its_mark_only_at_position_0() {
    let marked: &[u8] = &[0xFF, 0xFE, b'<', 0];
    let b = blob(b"ab");
    assert_eq!(unmarked_behind_bytes(&b, marked), marked);
    // Behind any bytes: matrix rows `P,P` and `B,P`.
    b.borrow_mut().write_pos = 2;
    assert_eq!(unmarked_behind_bytes(&b, marked), &marked[2..]);
    clear_hits();
}

/// The one exception to rule 2: main's bytes, a second mark, and no entry.
#[test]
fn an_export_behind_exports_alone_keeps_its_mark_as_main_writes_it() {
    let export: &[u8] = &[0xFF, 0xFE, b'<', 0];
    clear_hits();
    let b = blob(b"");
    for _ in 0..3 {
        write_export(&b, export, Route::ToTheEnd).expect("served");
    }
    assert_eq!(b.borrow().bytes, export.repeat(3));
    assert!(crate::assumptions::take_hits().is_empty());

    // Another writer in between: the rule.
    crate::stream::write_bytes(&b, b"w");
    write_export(&b, export, Route::ToTheEnd).expect("served");
    assert_eq!(b.borrow().bytes.len(), 3 * export.len() + 3);
    assert!(!crate::assumptions::take_hits().is_empty());

    // An export behind bytes nothing wrote as an export, over its own start: the rule too.
    let b = blob(b"ab");
    write_export(&b, export, Route::ToTheEnd).expect("served");
    b.borrow_mut().write_pos = 4;
    write_export(&b, export, Route::ToTheEnd).expect("served");
    assert_eq!(b.borrow().bytes.len(), 6);
    clear_hits();
}

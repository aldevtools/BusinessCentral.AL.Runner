//! One test per state of `stream_state`, and what an unmeasured one gives. The bytes per writer are the neighbor rows of
//! codeunit 79615.

use super::*;
use crate::library_kind::LibraryKind;
use crate::stream::{Encoding, new_blob};
use crate::stream_borrowed::{Route, keep_position, measured_next, write_routed};
use crate::value::{LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;

fn file(bytes: &[u8]) -> BlobRef {
    let b = new_blob();
    b.borrow_mut().file = true;
    b.borrow_mut().bytes.extend_from_slice(bytes);
    b
}

/// A Blob with an OutStream opened as `opens` says: whether the Blob was empty then.
fn opened(opens: &[bool]) -> BlobRef {
    let b = new_blob();
    for &empty in opens {
        let mut buf = b.borrow_mut();
        buf.content_edits += 1;
        buf.line_breaks.note_out_open(Encoding::default(), empty);
        crate::stream_copy_cut::opened(&mut buf);
    }
    b
}

fn state_of(b: &BlobRef) -> StreamState {
    state(&b.borrow())
}

#[test]
fn a_file_is_measured_with_one_stream_or_the_newest_on_content() {
    use StreamState::*;
    for (content, second, seeked, expected) in [
        (&b""[..], false, false, Only),
        (b"OLD", false, false, Newest),
        (b"OLD", false, true, Newest),
        (b"OLD", true, true, Newest),
        (b"", true, true, Unmeasured),
        (b"", true, false, Unmeasured),
        (b"OLD", true, false, Unmeasured),
    ] {
        let b = file(content);
        file_out_opened(&mut b.borrow_mut(), second, seeked);
        assert_eq!(state_of(&b), expected, "{content:?} {second} {seeked}");
        // Another stream than the last one ends it, and no later one brings it back.
        use_stream(&b, Some(0)).expect("served");
        assert_eq!(state_of(&b), expected);
        use_stream(&b, None).expect("served");
        file_out_opened(&mut b.borrow_mut(), true, true);
        assert_eq!(state_of(&b), Unmeasured);
    }
    let b = file(b"");
    file_in_opened(&mut b.borrow_mut());
    assert_eq!(state_of(&b), Unmeasured);
}

#[test]
fn a_blob_is_measured_until_an_older_stream_is_used() {
    use StreamState::*;
    assert_eq!(state_of(&opened(&[true])), Only);
    // Two streams made on the empty Blob, the older one never used: corpus PR 2976, codeunit 96755 "XWP Writers Behind Tests"
    // ExportBehindUtf8Text_WritesNoByteOrderMark.
    let unused = opened(&[true, true]);
    assert_eq!(state_of(&unused), Newest);
    use_stream(&unused, Some(1)).expect("served");
    assert_eq!(state_of(&unused), Unmeasured);
    let b = opened(&[true, false]);
    assert_eq!(state_of(&b), Newest);
    use_stream(&b, Some(1)).expect("served");
    assert_eq!(state_of(&b), Unmeasured);
    crate::stream_copy_cut::own_positions(&mut b.borrow_mut());
    assert_eq!(state_of(&b), Own);
}

/// An InStream of a Blob, read or not, changes nothing about the next write (codeunit 67438 "WBI Write Behind InStream").
#[test]
fn an_in_stream_of_a_blob_keeps_the_state() {
    for opens in [&[true][..], &[true, false], &[true, true]] {
        let b = opened(opens);
        let without = state_of(&b);
        b.borrow_mut().line_breaks.in_creates = 1;
        b.borrow_mut().line_breaks.in_uses = 1;
        assert_eq!(state_of(&b), without, "{opens:?}");
        assert!(documents(&b.borrow()));
    }
}

/// Two streams made on the empty Blob: a document is measured as the first write, not behind other content.
#[test]
fn a_document_behind_content_needs_a_blob_opened_once_while_empty() {
    for (opens, measured) in [(&[true][..], true), (&[true, false], true), (&[true, true], false)] {
        let b = opened(opens);
        assert!(documents(&b.borrow()), "{opens:?}");
        b.borrow_mut().bytes.extend_from_slice(b"ABC");
        assert_eq!(documents(&b.borrow()), measured, "{opens:?}");
        // The next writer that is not a document keeps the rules.
        b.borrow_mut().xml_position = true;
        assert!(!left_the_rules(&b.borrow()), "{opens:?}");
    }
    // Once a document was written the streams have their own positions.
    let b = opened(&[true, true]);
    b.borrow_mut().bytes.extend_from_slice(b"ABC");
    crate::stream_copy_cut::own_positions(&mut b.borrow_mut());
    assert!(documents(&b.borrow()));
}

/// A File with one OutStream, made on `content`, that `Query.SaveAsCsv` wrote into.
fn saved_as_csv(content: &[u8]) -> BlobRef {
    let b = file(content);
    file_out_opened(&mut b.borrow_mut(), false, false);
    write_routed(&b, b"CSV", Route::SaveAsCsv).expect("served");
    b
}

fn closed(b: &BlobRef) -> bool {
    crate::file_streams::closed_check(&b.borrow()).is_err()
}

#[test]
fn save_as_csv_closes_the_one_stream_of_a_file_with_content() {
    assert!(closed(&saved_as_csv(b"OLD")));
}

#[test]
fn an_in_stream_does_not_open_a_closed_file_again() {
    for content in [&b""[..], b"OLD"] {
        let b = saved_as_csv(content);
        file_in_opened(&mut b.borrow_mut());
        assert!(closed(&b), "{content:?}");
    }
}

#[test]
fn an_assigned_stream_is_the_closed_one() {
    let b = saved_as_csv(b"");
    use_stream(&b, None).expect("served");
    assert!(closed(&b));
}

#[test]
fn a_second_stream_does_not_open_a_closed_file_again() {
    let before = file(b"");
    file_out_opened(&mut before.borrow_mut(), false, false);
    file_out_opened(&mut before.borrow_mut(), true, false);
    write_routed(&before, b"CSV", Route::SaveAsCsv).expect("served");
    assert!(closed(&before));
    let after = saved_as_csv(b"");
    crate::file_streams::stream_created(&mut after.borrow_mut(), false);
    assert!(closed(&after));
    assert!(crate::file_streams::behind_check(&after.borrow(), "File.Len").is_err());
}

#[test]
fn an_old_stream_writes_into_the_file_opened_again_after_close() {
    let old = saved_as_csv(b"");
    let reopened = file(b"");
    crate::file_streams::al_file_reopened(&old, &reopened);
    assert!(closed(&old), "without File.Close nothing changes");
    crate::file_streams::al_file_closed(&mut old.borrow_mut());
    assert!(!closed(&old), "behind Close a write gives main's answer");
    crate::file_streams::al_file_reopened(&old, &reopened);
    let stream = LibraryValue::OutStream(old, Encoding::default(), None, Some(0), Default::default());
    let stream = Value::Library(LibraryKind::OutStream, Rc::new(RefCell::new(stream)));
    crate::file_streams::write_text_check(Some(&stream)).expect("writes");
    let Value::Library(_, h) = &stream else { unreachable!() };
    let LibraryValue::OutStream(now, ..) = &*h.borrow() else {
        unreachable!()
    };
    assert!(std::sync::Arc::ptr_eq(now, &reopened));
}

#[test]
fn a_stream_that_leaves_the_measured_states_goes_to_mains_place_or_refuses() {
    crate::assumptions::clear_hits();
    let b = file(b"");
    write_routed(&b, b"QUERY", Route::Stays).expect("served");
    assert_eq!(b.borrow().write_pos, 0);
    use_stream(&b, None).expect("main's bytes");
    assert_eq!((b.borrow().write_pos, b.borrow().xml_position), (5, false));
    // From here on no rule applies.
    write_routed(&b, b"Q", Route::Stays).expect("served");
    assert_eq!(b.borrow().write_pos, 6);
    assert!(!measured_next(&b.borrow()));
    let b = file(b"DOC");
    keep_position(&mut b.borrow_mut(), 1, None);
    assert!(matches!(use_stream(&b, None), Err(Signal::Unsupported(_))));
    crate::assumptions::clear_hits();
}

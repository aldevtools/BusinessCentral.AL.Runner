//! The short ways of an OutStream write against the general ones: speed only, so the corpus cannot tell them apart.
use super::*;
use crate::stream_live_view::{self, View};

/// Runs the three steps `out_buf` skips when `out_stays` says so, and answers what was asked and whether they changed
/// the buffer, the view or which buffer the stream writes.
fn steps(b: &BlobRef, stamp: Option<u32>, view: &mut View) -> (bool, bool) {
    let stays = out_stays(&b.borrow(), stamp, view);
    let seen = |b: &BlobRef, v: &View| format!("{b:?} {v:?}");
    let before = seen(b, view);
    let mut after = b.clone();
    stream_live_view::follow_out(&mut after, view).unwrap();
    crate::file_streams::out_write_check(&after, stamp).unwrap();
    crate::stream_copy_cut::used(&after, crate::stream_copy_cut::stamp_here(stamp, view));
    let changed = !std::sync::Arc::ptr_eq(b, &after) || seen(&after, view) != before;
    (stays, changed)
}

fn opened() -> (BlobRef, Option<u32>, View) {
    let b = new_blob();
    write_bytes(&b, b"abcdef");
    crate::stream_copy_cut::opened(&mut b.borrow_mut());
    let (stamp, view) = (Some(b.borrow().content_edits), View::of(&b));
    (b, stamp, view)
}

#[test]
fn an_outstream_that_stays_skips_only_steps_that_change_nothing() {
    let (b, stamp, mut view) = opened();
    assert_eq!(steps(&b, stamp, &mut view), (true, false), "the newest stream");
    // An older stream is noted once; from then on nothing changes.
    assert_eq!(steps(&b, None, &mut view), (false, true), "an older stream, first use");
    assert_eq!(steps(&b, None, &mut view), (true, false), "an older stream, second use");

    let (b, stamp, mut view) = opened();
    stream_live_view::load_bytes(&mut b.borrow_mut(), b"other".to_vec());
    assert_eq!(steps(&b, stamp, &mut view), (false, true), "a reload in place");

    let (b, stamp, mut view) = opened();
    stream_live_view::detached(&b);
    assert_eq!(steps(&b, stamp, &mut view), (false, true), "a cleared Temp Blob");

    let (b, stamp, view) = opened();
    stream_live_view::assigned_over(&b, &new_blob());
    assert!(!out_stays(&b.borrow(), stamp, &view), "an assigned Blob");

    let (b, stamp, view) = opened();
    stream_live_view::left_for(&b, &new_blob());
    assert!(!out_stays(&b.borrow(), stamp, &view), "a buffer a record left");

    let (b, stamp, view) = opened();
    b.borrow_mut().file = true;
    assert!(!out_stays(&b.borrow(), stamp, &view), "a file");
}

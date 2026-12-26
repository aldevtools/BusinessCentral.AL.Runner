//! The plumbing of `stream_live_view` that the corpus cannot reach as a unit: which stream moves, what marks it, and where
//! the past-end refusal sits. The measured values are the corpus cells (InStreamBeforeBlobWrite*.al).

use super::*;
use crate::stream::Encoding;

fn blob(bytes: &[u8]) -> BlobRef {
    let b = new_blob();
    {
        let mut g = b.borrow_mut();
        g.bytes.extend_from_slice(bytes);
        g.loaded = true;
    }
    b
}

fn same(a: &BlobRef, b: &BlobRef) -> bool {
    Arc::ptr_eq(a, b)
}

#[test]
fn a_stream_without_a_holder_does_not_follow_an_assignment() {
    let (old, new) = (blob(b"abcdef"), blob(b"hello"));
    let mut s = InState::live(old.clone(), Encoding::default());
    assigned_over(&old, &new);
    follow(&mut s);
    assert!(same(s.live_blob().unwrap(), &old));
    assert!(!s.view.replaced);
}

#[test]
fn a_stream_follows_a_clear_of_the_temp_blob_to_an_empty_buffer() {
    let old = blob(b"abcdef");
    let mut s = InState::live(old.clone(), Encoding::default());
    detached(&old);
    follow(&mut s);
    assert!(!same(s.live_blob().unwrap(), &old));
    assert_eq!(s.len(), 0);
    // Detached, not replaced: every position reads an empty buffer, so no past-end refusal.
    assert!(s.view.moved());
    assert!(!s.view.replaced);
}

#[test]
fn a_stream_made_after_the_replace_never_refuses() {
    let buf = blob(b"hello");
    let mut s = InState::live(buf.clone(), Encoding::default());
    s.pos.set(9);
    follow(&mut s);
    assert!(refuse_read_past_end(&s, false).is_ok());
}

#[test]
fn a_reload_in_place_marks_the_stream_and_a_read_past_the_new_end_refuses() {
    let buf = blob(b"abcdefgh");
    let mut s = InState::live(buf.clone(), Encoding::default());
    s.pos.set(7);
    load_bytes(&mut buf.borrow_mut(), b"hello".to_vec());
    follow(&mut s);
    assert!(s.view.replaced);
    assert!(matches!(refuse_read_past_end(&s, false), Err(Signal::Unsupported(_))));
    // EOS, Length, Position, ResetPosition and Position := answer.
    assert!(refuse_read_past_end(&s, true).is_ok());
    // Inside the new content a read is served.
    s.pos.set(5);
    assert!(refuse_read_past_end(&s, false).is_ok());
}

#[test]
fn a_consumer_refuses_where_a_read_does_and_follows_otherwise() {
    let buf = blob(b"abcdefgh");
    let mut s = InState::live(buf.clone(), Encoding::default());
    s.pos.set(7);
    load_bytes(&mut buf.borrow_mut(), b"hello".to_vec());
    assert!(matches!(follow_for_read(&mut s), Err(Signal::Unsupported(_))));
    let mut unread = InState::live(buf, Encoding::default());
    assert!(follow_for_read(&mut unread).is_ok());
}

#[test]
fn a_reload_with_the_same_bytes_marks_nothing() {
    let buf = blob(b"abc");
    let mut s = InState::live(buf.clone(), Encoding::default());
    load_bytes(&mut buf.borrow_mut(), b"abc".to_vec());
    follow(&mut s);
    assert!(!s.view.replaced);
}

#[test]
fn an_out_stream_without_a_holder_keeps_its_buffer_and_one_after_a_clear_writes_to_the_empty_one() {
    let old = blob(b"abcdef");
    old.borrow_mut().write_pos = 6;
    let mut view = View::of(&old);
    let mut b = old.clone();
    assigned_over(&old, &blob(b"hello"));
    follow_out(&mut b, &mut view).unwrap();
    assert!(same(&b, &old));
    detached(&old);
    follow_out(&mut b, &mut view).unwrap();
    assert!(!same(&b, &old));
    // The position moved with the stream, the bytes between the new end and it are the old ones.
    assert_eq!(b.borrow().write_pos, 6);
    assert_eq!(b.borrow().bytes, b"abcdef");
}

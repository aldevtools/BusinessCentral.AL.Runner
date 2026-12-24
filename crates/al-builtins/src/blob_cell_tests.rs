//! The late copy behind a hand-over ([`super::BlobCell::second`]). What AL sees of a hand-over is pinned by the corpus; here is
//! what it cannot see: when the bytes are copied, and that a mark of one holder stays with that holder.

use crate::blob_copies::{own_content, proven_own_content};
use crate::stream::{BlobRef, new_blob, write_bytes};
use crate::stream_live_view::load_bytes;

fn blob(text: &str) -> BlobRef {
    let b = new_blob();
    write_bytes(&b, text.as_bytes());
    b
}

fn content_at(b: &BlobRef) -> *const u8 {
    b.borrow().bytes.as_ptr()
}

#[test]
fn a_hand_over_copies_the_bytes_at_the_first_change_of_either_holder() {
    let first = blob("content");
    let at = content_at(&first);
    let (second, third) = (proven_own_content(&first), own_content(&first));
    assert!(!std::sync::Arc::ptr_eq(&first, &second));
    assert_eq!([content_at(&first), content_at(&second), content_at(&third)], [at; 3]);
    write_bytes(&second, b" more");
    assert_eq!(second.borrow().bytes, b"content more");
    assert_eq!([content_at(&first), content_at(&third)], [at; 2]);
    write_bytes(&first, b"!");
    assert_eq!(first.borrow().bytes, b"content!");
    assert_eq!(third.borrow().bytes, b"content");
}

#[test]
fn a_temporary_records_own_read_stays_with_the_record() {
    let first = blob("content");
    first.borrow_mut().own_temp_read = true;
    let second = proven_own_content(&first);
    assert!(first.with_whole(|b| b.own_temp_read));
    assert!(!second.with_whole(|b| b.own_temp_read));
    assert!(first.borrow_mut().own_temp_read);
    assert!(!second.borrow_mut().own_temp_read);
}

#[test]
fn the_link_of_a_hand_over_stays_with_the_linked_holders() {
    let first = blob("content");
    let (linked, proven) = (own_content(&first), proven_own_content(&first));
    let has_link = |b: &BlobRef| b.with_whole(|b| b.shared_before.is_some());
    assert_eq!([&first, &linked, &proven].map(has_link), [true, true, false]);
    write_bytes(&linked, b"!");
    assert_eq!([&first, &linked, &proven].map(has_link), [true, true, false]);
}

#[test]
fn a_buffer_in_a_live_view_keeps_the_view_and_hands_over_a_copy() {
    let first = blob("content");
    load_bytes(&mut first.borrow_mut(), b"loaded".to_vec());
    let second = proven_own_content(&first);
    assert_ne!(content_at(&first), content_at(&second));
    assert!(!first.borrow_mut().live_view.is_none());
    assert!(second.borrow().live_view.is_none());
}

#[test]
fn a_buffer_somebody_reads_hands_over_a_copy() {
    let first = blob("content");
    let reader = first.borrow();
    let second = first.second(false);
    assert_eq!(second.borrow().bytes, reader.bytes);
}

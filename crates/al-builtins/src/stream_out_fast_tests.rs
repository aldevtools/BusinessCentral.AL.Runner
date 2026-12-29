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

/// `Write(value)` of a whole number leaves the buffer as the general write of the bytes of its type does, wherever the
/// stream stands, and answers their number.
#[test]
fn a_whole_number_writes_the_bytes_of_its_type() {
    let option = |n: i32| Value::Option(n, std::sync::Arc::from(Vec::new()));
    let mut cells: Vec<(Value, Vec<u8>)> = Vec::new();
    for n in [0, 1, -1, 258, i32::MIN, i32::MAX] {
        cells.push((Value::Integer(n), n.to_le_bytes().to_vec()));
        cells.push((option(n), n.to_le_bytes().to_vec()));
        cells.push((
            Value::BigInteger(i64::from(n) << 31),
            (i64::from(n) << 31).to_le_bytes().to_vec(),
        ));
    }
    cells.push((Value::BigInteger(i64::MIN), i64::MIN.to_le_bytes().to_vec()));
    cells.push((Value::Boolean(true), vec![1, 0, 0, 0]));
    cells.push((Value::Boolean(false), vec![0; 4]));
    cells.push((Value::Byte(0xE9), vec![0xE9]));
    for enc in [Encoding::Utf8, Encoding::Windows, Encoding::MsDos, Encoding::Utf16] {
        for (value, bytes) in &cells {
            for at in [0, 3, 6] {
                let (short, stamp, view) = opened();
                short.borrow_mut().write_pos = at;
                let general = opened().0;
                general.borrow_mut().write_pos = at;
                general.borrow_mut().utf16_binary = enc == Encoding::Utf16;
                write_bytes(&general, bytes);
                let stream = LibraryValue::OutStream(short.clone(), enc, None, stamp, view);
                let mut stream = Value::Library(
                    crate::library_kind::LibraryKind::OutStream,
                    std::rc::Rc::new(std::cell::RefCell::new(stream)),
                );
                let mut ctx = crate::native::tests::TestCtx::default();
                let answer = out_write(&mut ctx, Some(&mut stream), &mut [value.clone()]).unwrap();
                assert!(matches!(answer, Value::Integer(n) if n as usize == bytes.len()));
                assert_eq!(
                    format!("{short:?}"),
                    format!("{general:?}"),
                    "{value:?} at {at}, {enc:?}"
                );
            }
        }
    }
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

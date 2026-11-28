//! A stream `mark_position_unmeasured` marked (a WorkbookReader.Open that threw, al-vm `dotnet::invoke_exception`): every use
//! of that handle refuses, through the InStream methods and through the readers that take its bytes; a new stream does not.

use super::*;
use crate::native::tests::TestCtx;
use std::rc::Rc;

const CALL: &str = "a WorkbookReader.Open call that threw";

fn marked() -> (Value, Rc<RefCell<LibraryValue>>) {
    let blob = new_blob();
    let h = Rc::new(RefCell::new(LibraryValue::InStream(InState::live(
        blob,
        Encoding::default(),
    ))));
    mark_position_unmeasured(&h, CALL);
    (Value::Library(crate::library_kind::LibraryKind::InStream, h.clone()), h)
}

fn refused(r: NResult, what: &str) {
    match r {
        Err(Signal::Unsupported(why)) => assert!(why.contains(CALL), "{what}: {why}"),
        other => panic!("{what}: expected a refusal, got {other:?}"),
    }
}

#[test]
fn every_use_of_a_marked_stream_refuses() {
    let mut c = TestCtx::default();
    let (mut v, _) = marked();
    refused(in_eos(&mut c, Some(&mut v), &mut []), "EOS");
    refused(in_length(&mut c, Some(&mut v), &mut []), "Length");
    refused(in_position(&mut c, Some(&mut v), &mut []), "Position");
    refused(
        in_position(&mut c, Some(&mut v), &mut [Value::Integer(1)]),
        "Position :=",
    );
    refused(in_reset(&mut c, Some(&mut v), &mut []), "ResetPosition");
    let mut text = [Value::Text(String::new().into())];
    refused(in_read_text(&mut c, Some(&mut v), &mut text), "ReadText");
    refused(drain_in(&mut v).map(|_| Value::Null), "CopyStream source");
}

#[test]
fn a_new_stream_on_the_handle_is_not_marked() {
    let (_, h) = marked();
    let blob = new_blob();
    *h.borrow_mut() = LibraryValue::InStream(InState::live(blob, Encoding::default()));
    let mut v = Value::Library(crate::library_kind::LibraryKind::InStream, h);
    let mut c = TestCtx::default();
    assert!(matches!(
        in_eos(&mut c, Some(&mut v), &mut []),
        Ok(Value::Boolean(true))
    ));
}

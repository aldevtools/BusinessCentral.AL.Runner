//! Tells a stream which record field it was made on, so that it follows a replaced buffer only when its own field was
//! replaced (al-builtins `stream_live_view`, assumption `instream-live-view`, corpus PR 2077
//! InStreamBeforeBlobWriteCells.al:227-357: a record that holds the same buffer is no holder of the stream).

use al_builtins::builtin_id::{BuiltinId, ids};
use al_builtins::value::{LibraryValue, Value};
use al_ir as ir;

use crate::{Frame, Session};

/// The stream handle a `Blob.CreateInStream` or `Blob.CreateOutStream` call (`id`) with arguments `values` makes: its first
/// argument. The call fills the handle in place.
pub(crate) fn opened_stream(id: BuiltinId, values: &[Value]) -> Option<Value> {
    if matches!(id, ids::BLOB_CREATEINSTREAM_1 | ids::BLOB_CREATEOUTSTREAM_1) {
        values.first().cloned()
    } else {
        None
    }
}

impl Session {
    /// After a `Blob.CreateInStream` or `Blob.CreateOutStream` call ran on a Blob field of a record: the stream `opened`
    /// keeps that record and field. `receiver` is the call's receiver.
    pub(crate) fn note_stream_holder(&mut self, opened: Option<Value>, receiver: Option<&ir::Arg>, f: &mut Frame) {
        let Some(Value::Library(_, h)) = opened else {
            return;
        };
        let (Some(ir::Arg::Ref(ir::Place::Field(base, pos)))
        | Some(ir::Arg::Value(ir::Expr::Load(ir::Place::Field(base, pos))))) = receiver
        else {
            return;
        };
        let Ok(Value::Record(rc)) = self.read(base, f) else {
            return;
        };
        match &mut *h.borrow_mut() {
            LibraryValue::InStream(s) => s.view.set_holder(&rc, *pos),
            LibraryValue::OutStream(.., view) => view.set_holder(&rc, *pos),
            _ => {}
        }
    }
}

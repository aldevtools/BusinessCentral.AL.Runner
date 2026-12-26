//! The mark of a record that holds what a closed page handed back on assumption `modal-builtin-ok-cancel-shapes`
//! (`pages/modal_answer.rs` `hand_back_selection`, `pages/page_get_record.rs`), or the view a Page variable keeps after LookupOK
//! (`pages/page_var_view.rs` `hold_row_after_lookup_ok`). The mark is `RecordState::buffer_assumption`: a read of the buffer
//! flags the test, the write of it does not, so a test that never reads the record stays clean.
//!
//! - It starts with [`mark`] and travels with every clone of the state.
//! - It ends with [`end`]: another whole record written into the buffer, or a row read into it ([`after_op`]).
//! - A method that reads only the view or the table's metadata is no read of it ([`op_leaves_unread`]); a page that opens on the
//!   record is one ([`note_read`]).

use super::*;
use al_builtins::assumptions::Assumption;

const HANDED_BACK: Assumption = Assumption::ModalBuiltinOkCancelShapes;

/// `d` holds values a closed page handed back on the assumption.
pub(crate) fn mark(d: &mut RecordState) {
    d.buffer_assumption = Some(HANDED_BACK.into());
}

fn is_marked(d: &RecordState) -> bool {
    d.buffer_assumption.as_ref().is_some_and(|m| m.under == HANDED_BACK)
}

/// The buffer of `d` holds other values now. The mark of another assumption stays.
pub(crate) fn end(d: &mut RecordState) {
    if is_marked(d) {
        d.buffer_assumption = None;
    }
}

/// A page takes the buffer of `rec`: it opens on its key.
pub(crate) fn note_read(rec: &Rec) {
    if is_marked(&rec.borrow()) {
        write_call_xrec::note_buffer_read(rec, None);
    }
}

/// Whether `method` on `rec` leaves handed back values unread.
pub(crate) fn op_leaves_unread(method: RecordOp, rec: &Rec, args: &[Value]) -> bool {
    is_marked(&rec.borrow())
        && (matches!(method, RecordOp::Copy | RecordOp::Clear)
            || reads_a_row_into_the_buffer(method, args)
            || needs_no_buffer(method)
            || reads_own_view(method))
}

/// Ends the mark of `rec` when `method` answered `r` and filled the buffer: with a row it found, with the record `Copy` took, or
/// with the initial values (`Clear`).
pub(crate) fn after_op(method: RecordOp, rec: &Rec, args: &[Value], r: &Result<Value, Signal>) {
    let filled = match r {
        Ok(Value::Boolean(true)) => reads_a_row_into_the_buffer(method, args),
        Ok(_) => matches!(method, RecordOp::Copy | RecordOp::Clear),
        Err(_) => false,
    };
    if filled {
        end(&mut rec.borrow_mut());
    }
}

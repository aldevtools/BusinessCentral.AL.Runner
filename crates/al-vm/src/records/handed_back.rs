//! The mark of a record that holds what a closed page handed back on assumption `modal-builtin-ok-cancel-shapes`
//! (`pages/modal_answer.rs` `hand_back_selection`, `pages/page_get_record.rs`), or the view a Page variable keeps after LookupOK
//! (`pages/page_var_view.rs` `hold_row_after_lookup_ok`). The mark is `RecordState::buffer_assumption`: a read of the buffer
//! flags the test, the write of it does not, so a test that never reads the record stays clean.
//!
//! - A record a close wrote into is marked for the fields whose value the write changed ([`mark_changed`]): a read of
//!   another field, `TestField` included, answers as without the write.
//! - It starts with [`mark`] or [`mark_changed`] and travels with every clone of the state.
//! - It ends with [`end`]: another whole record written into the buffer, or a row read into it ([`after_op`]).
//! - A method that reads only the view or the table's metadata is no read of it ([`op_leaves_unread`]); a page that opens on the
//!   record is one ([`note_read`]).

use super::*;
use al_builtins::assumptions::Assumption;
use al_builtins::value::{BufferAssumption, FieldSet};
use al_builtins::value_codec::same_stored;

const HANDED_BACK: Assumption = Assumption::ModalBuiltinOkCancelShapes;

/// `d` holds values a closed page handed back on the assumption.
pub(crate) fn mark(d: &mut RecordState) {
    d.buffer_assumption = Some(HANDED_BACK.into());
}

/// `new` is about to be written into the buffer of `d`: the fields whose value it changes hold the assumption's answer,
/// beside those an earlier hand back marked.
pub(crate) fn mark_changed(d: &mut RecordState, new: &[Value]) {
    let changed = FieldSet::Of(
        (d.fields.iter().zip(new).enumerate())
            .filter(|(_, (old, new))| !same_stored(old, new))
            .map(|(pos, _)| pos)
            .collect(),
    );
    if changed.is_empty() {
        return;
    }
    if is_marked(d) {
        BufferAssumption::mark(&mut d.buffer_assumption, HANDED_BACK, changed);
    } else {
        d.buffer_assumption = Some(BufferAssumption {
            under: HANDED_BACK,
            fields: changed,
        });
    }
}

/// `TestField` of a field the mark does not stand for, without an ErrorInfo to collect the failure in: a check that holds
/// reads that field only. A failed one names the record ([`after_op`]).
fn tests_an_unmarked_field(method: RecordOp, rec: &Rec, args: &[Value]) -> bool {
    let error_info = matches!(args.last(), Some(Value::Library(kind, _)) if kind.as_str() == "ErrorInfo");
    let Some(Value::Integer(pos)) = args.first() else {
        return false;
    };
    method == RecordOp::TestField
        && !error_info
        && (rec.borrow().buffer_assumption.as_ref()).is_some_and(|m| m.read(Some(*pos as usize)).is_none())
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
            || reads_own_view(method)
            || tests_an_unmarked_field(method, rec, args))
}

/// Ends the mark of `rec` when `method` answered `r` and filled the buffer: with a row it found, with the record `Copy` took, or
/// with the initial values (`Clear`).
pub(crate) fn after_op(method: RecordOp, rec: &Rec, args: &[Value], r: &Result<Value, Signal>) {
    if r.is_err() && tests_an_unmarked_field(method, rec, args) {
        note_read(rec);
    }
    let filled = match r {
        Ok(Value::Boolean(true)) => reads_a_row_into_the_buffer(method, args),
        Ok(_) => matches!(method, RecordOp::Copy | RecordOp::Clear),
        Err(_) => false,
    };
    if filled {
        end(&mut rec.borrow_mut());
    }
}

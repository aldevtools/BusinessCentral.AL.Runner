//! The mark of a record that holds what a closed page handed back on assumption `modal-builtin-ok-cancel-shapes`
//! (`pages/modal_answer.rs` `hand_back_selection`, `pages/page_get_record.rs`), or the view a Page variable keeps after LookupOK
//! (`pages/page_var_view.rs` `hold_row_after_lookup_ok`). The mark is `RecordState::buffer_assumption`: a read of the buffer
//! flags the test, the write of it does not, so a test that never reads the record stays clean. The Rec of a Page variable
//! that never ran carries the same mark under its own assumption (`pages/open/unopened_row.rs`), with the same reads and ends.
//!
//! - A record a close wrote into is marked for the fields where the earlier rule left another value ([`mark_differing`]): a
//!   read of another field, `TestField` included, answers as without the assumption.
//! - It starts with [`mark`] or [`mark_differing`] and travels with every clone of the state.
//! - It ends with [`end`]: another whole record written into the buffer, or a row read into it ([`after_op`]).
//! - A method that reads only the view or the table's metadata is no read of it ([`Session::op_leaves_unread`]); a page that opens on the
//!   record is one ([`note_read`]).

use super::*;
use crate::pages::EarlierRecord;
use al_builtins::assumptions::Assumption;
use al_builtins::value::{BufferAssumption, FieldSet};
use al_builtins::value_codec::same_stored;

const HANDED_BACK: Assumption = Assumption::ModalBuiltinOkCancelShapes;

/// `d` holds values a closed page handed back on the assumption.
pub(crate) fn mark(d: &mut RecordState) {
    d.buffer_assumption = Some(HANDED_BACK.into());
}

/// `new` goes into the buffer of `d`, where the rule before the assumption leaves `earlier`: the fields whose value differs hold
/// the assumption's answer. Called before the write where `earlier` is the caller's record, which keeps the marks it has.
pub(crate) fn mark_differing(d: &mut RecordState, new: &[Value], earlier: &EarlierRecord) {
    let differing = |old: &[Value]| {
        let pairs = old.iter().zip(new).enumerate();
        FieldSet::Of(
            pairs
                .filter(|(_, (a, b))| !same_stored(a, b))
                .map(|(pos, _)| pos)
                .collect(),
        )
    };
    let fields = match earlier {
        EarlierRecord::Callers => differing(&d.fields),
        EarlierRecord::Row(row) if row.len() == new.len() => {
            end(d);
            differing(row)
        }
        EarlierRecord::Row(_) | EarlierRecord::Unknown => {
            end(d);
            FieldSet::All
        }
    };
    BufferAssumption::mark(&mut d.buffer_assumption, HANDED_BACK, fields);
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
    const UNOPENED: Assumption = Assumption::PageVarSetRecordAfterTableview;
    (d.buffer_assumption.as_ref()).is_some_and(|m| matches!(m.under, HANDED_BACK | UNOPENED))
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

impl Session {
    /// Whether `method` on `rec` leaves handed back values unread. An Insert in a TryFunction whose result is used raises
    /// before it looks at them.
    pub(crate) fn op_leaves_unread(&self, method: RecordOp, rec: &Rec, args: &[Value]) -> bool {
        is_marked(&rec.borrow())
            && (matches!(method, RecordOp::Copy | RecordOp::Clear)
                || reads_a_row_into_the_buffer(method, args)
                || needs_no_buffer(method)
                || reads_own_view(method)
                || tests_an_unmarked_field(method, rec, args)
                || (method == RecordOp::Insert
                    && !rec.borrow().temporary
                    && self.used_try_write_applies()
                    && !self.engine.write_in_try_allowed))
    }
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

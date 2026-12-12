//! The mark that a record variable holds the row a `Get` or `FindFirst` statement of codeunit code read
//! (`RecordState::codeunit_read`): the record of the group A cells of assumption `by-value-hand-on-view` (corpus PR 1604,
//! record/filters/ByValueHandOnView.al, open: every `A_*` cell reads with `Row.Get(1)` or `Row.FindFirst()` in the test
//! codeunit, then calls `Validate`, `Insert(true)`, `Modify(true)` or a table procedure on it). Set by
//! `Session::note_codeunit_read` (from `insert_buffer.rs` `record_op_of_al`), ended by `Session::end_codeunit_read` (from
//! `running_call_xrec.rs` `note_record_touch`) and `Session::end_codeunit_read_in` (from `nested_validate.rs`
//! `replace_record_fields`), read by `by_value_view.rs` `hand_on_view`.

use crate::Session;
use crate::records::Rec;
use crate::state::WriteOfAl;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{ReadStep, RecordState, Value};
use std::rc::Rc;

impl Session {
    /// AL code's record method `method` on `rec` returned `r`: a `Get` or `FindFirst` on a Record variable (not through a
    /// RecordRef) that found its row, run by the test codeunit's own procedures ([`Session::test_codeunit_code_at`]), marks
    /// `rec`. Each fact is a cell's: `A_Validate_Proc_NoView` (ByValueHandOnView.al:876) reads with `Get`,
    /// `A_Validate_Proc_Group0FindFirst` (:697) with `FindFirst`, both in the test codeunit's own method. A `Next` statement
    /// that moved to a row (`Next` returns 1) right after the mark of a `FindFirst` (`before`: the mark before the method
    /// ran, which the method ended) makes it [`ReadStep::FindFirstNext`], the `FindFirst(); Next();` of the cells
    /// `OwnTrigger_TableProcedure_Filters1` and `_Filters3` (corpus PR 2154 (open, at 6ca747f0),
    /// record/filters/ByValueRecordViewOwnTrigger.al:764-794); a second `Next` and a `Get` then `Next` are not measured.
    pub(crate) fn note_codeunit_read(&self, method: RecordOp, rec: &Rec, r: &Result<Value, Signal>, before: ReadStep) {
        let step = match (method, r) {
            (RecordOp::Get, Ok(Value::Boolean(true))) => ReadStep::Get,
            (RecordOp::FindFirst, Ok(Value::Boolean(true))) => ReadStep::FindFirst,
            (RecordOp::Next, Ok(Value::Integer(1))) if before == ReadStep::FindFirst => ReadStep::FindFirstNext,
            _ => return,
        };
        if self.test_codeunit_code_at(0) && !self.through_recordref {
            rec.borrow_mut().codeunit_read.0 = step;
        }
    }

    /// Record method `method` runs on `rec` (`None`: a whole record or another record's filter is written into it). Every
    /// one ends the mark but the three the cells run between the read and the hand-on: `Validate`, and the `Insert` and
    /// `Modify` statements of AL code on a Record variable (`TxState::write_of_al`; `A_Insert_*` and `A_Modify_*`,
    /// ByValueHandOnView.al:728-810). Field assignments run no method and keep it (`Row.Mode := Mode`, :682).
    ///
    /// `replace_record_fields` (nested_validate.rs) notes its write while it holds the record's state borrowed: it ends the
    /// mark on that state with [`Session::end_codeunit_read_in`].
    ///
    /// `args`: the method's arguments, for [`Session::testfield_of_own_validate`].
    pub(crate) fn end_codeunit_read(&self, method: Option<RecordOp>, rec: &Rec, args: &[Value]) {
        if method == Some(RecordOp::TestField) && self.testfield_of_own_validate(rec, args) {
            return;
        }
        if let Ok(mut s) = rec.try_borrow_mut() {
            self.end_codeunit_read_in(method, &mut s);
        }
    }

    /// `TestField(Field)` of `rec`, with no value, of the field whose OnValidate runs, that trigger started by a
    /// `Record.Validate` statement of AL code on `rec` (`TestField(Value);` in the OnValidate of `Value` before
    /// `CheckValueUniqueness(Rec, Value)`, cell `C03_TestField` of the local probe of assumption `by-value-hand-on-view`,
    /// observed on BC 27.5, 28.5 and 29.0: the callee's by-value copy has the view of a fresh record, as without it): it
    /// keeps the mark. From the test codeunit, with a value, of another field or in another trigger it ends the mark as main
    /// does.
    fn testfield_of_own_validate(&self, rec: &Rec, args: &[Value]) -> bool {
        let validated = self
            .frame_back(0)
            .and_then(|(_, r, _)| r.field.filter(|_| r.is_trigger));
        matches!((args, validated), ([Value::Integer(p)], Some(field)) if usize::try_from(*p) == Ok(field))
            && self.sole_validate_from_al_at(Rc::as_ptr(rec) as usize, self.call_stack.len().saturating_sub(1))
    }

    /// [`Session::end_codeunit_read`] on the state `s` of the record.
    pub(crate) fn end_codeunit_read_in(&self, method: Option<RecordOp>, s: &mut RecordState) {
        let kept = match method {
            Some(RecordOp::Validate) => true,
            Some(RecordOp::Insert) => self.tx.write_of_al == Some(WriteOfAl::Insert),
            Some(RecordOp::Modify) => self.tx.write_of_al == Some(WriteOfAl::Modify),
            // The reads of the cells' `Describe(var Row)` between the Validates (ByValueRecordViewOwnTrigger.al:116-123):
            // they change neither the row nor the view, and only a row of `FindFirst` and `Next` keeps the mark through them.
            Some(
                RecordOp::GetFilters
                | RecordOp::Count
                | RecordOp::CurrentKey
                | RecordOp::Ascending
                | RecordOp::FilterGroup,
            ) => s.codeunit_read.0 == ReadStep::FindFirstNext,
            _ => false,
        };
        if !kept {
            s.codeunit_read.0 = ReadStep::None;
        }
    }
}

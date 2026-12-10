//! xRec's filter and MarkedOnly state in the triggers of a Validate are Rec's: `xRec.SetRange(Field, Value)` and
//! `xRec.MarkedOnly(true)` in a field OnValidate trigger of a table (or in up to three procedures of the table it calls)
//! show on Rec in the trigger and on the record variable that called Validate, nested or not
//! (corpus:"XNV Tests"/Validate_NoProcInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_NoProcInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_OneProcInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_OneProcInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_ThreeProcsInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_ThreeProcsInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_OuterOwnXRecFilter_ReachesRec, corpus:"XNV Tests"/Validate_OuterOwnXRecMarkedOnly_ReachesRec;
//! header of record/validate/XRecNestedValidateShapes.al "xRec's filters and marked-only state are Rec's").
//! Only in the measured nest of `nested_validate_xrec` (one Validate, or up to three sharing one xRec), the record untouched
//! when the filter is set. Every other xRec keeps its own view, as before.

use super::nested_validate::{NESTED_VALIDATES_MEASURED, ValidateRun, ValidateSite};
use super::running_call_xrec::XrecView;
use crate::Session;
use crate::records::Rec;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use std::rc::Rc;

impl Session {
    /// After `method` ran on `x`: when `x` is the xRec of the measured Validate nest and the call is `SetRange` of one field
    /// or `MarkedOnly(true)`, gives the nest's record the same filter or MarkedOnly state.
    pub(crate) fn xrec_view_to_rec(&self, method: RecordOp, x: &Rec, args: &[Value]) {
        let set_range = method == RecordOp::SetRange;
        let marked_only = method == RecordOp::MarkedOnly && matches!(args, [Value::Boolean(true)]);
        if !(set_range || marked_only) {
            return;
        }
        let Some(rec) = self.measured_nest_record(x) else {
            return;
        };
        let (filters, marked) = {
            let xr = x.borrow();
            (xr.filters.clone(), xr.marked_only)
        };
        let mut r = rec.borrow_mut();
        if set_range && filters.len() == 1 {
            r.filters = filters;
        } else if marked_only && marked {
            r.marked_only = true;
        }
    }

    /// The record of the Validate nest whose shared xRec is `x`, when the nest and the code running now are the measured
    /// shape (the checks of `Session::nested_validate_xrec`, for the one Validate or the nested ones sharing the xRec) and the
    /// record still has the view of its Insert.
    fn measured_nest_record(&self, x: &Rec) -> Option<Rec> {
        let handle = self.validate_sites.iter().find(|v| Rc::ptr_eq(&v.xrec, x))?.handle;
        let runs: Vec<&ValidateRun> = self.validate_sites.iter().filter(|v| v.handle == handle).collect();
        let (first, innermost) = (runs.first()?, runs.last()?);
        let from_al = Some(ValidateSite::AlRecordValidate);
        let rec = first.rec.upgrade()?;
        let table = rec.borrow().table as usize;
        let (o, i) = (innermost.depth, self.call_stack.len());
        let measured = o < i
            && i == self.frames.len()
            && !self.stamp_validating.contains(&handle)
            && runs.len() <= NESTED_VALIDATES_MEASURED
            && runs.iter().all(|r| Rc::ptr_eq(&r.xrec, x))
            && first.site == from_al
            && first.with_value
            && self.outer_callers_measured(first.depth)
            && self.field_on_validate_at(table, o)
            && i - o - 1 <= super::running_call_xrec::NESTING_PROCEDURES_MEASURED
            && self.own_procedures_between(table, o, i)
            && ((o + 1)..i).all(|d| self.routine_at(d).1.attributes.is_empty())
            && Self::buffer_of_own_insert(&rec.borrow())
            && self.buffer_version_measured(&rec.borrow(), first.depth, &runs)
            && XrecView::of(&rec.borrow()).untouched();
        measured.then_some(rec)
    }
}

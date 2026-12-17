//! xRec's filter and MarkedOnly state in the triggers of a Validate are Rec's: `xRec.SetRange(Field, Value)` and
//! `xRec.MarkedOnly(true)` in a field OnValidate trigger of a table
//! show on Rec in the trigger and on the record variable that called Validate, nested or not
//! (corpus:"XNV Tests"/Validate_NoProcInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_NoProcInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_OneProcInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_OneProcInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_ThreeProcsInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_ThreeProcsInnerMarkedOnly_ReachesRec,
//! corpus:"XNV Tests"/Validate_OuterOwnXRecFilter_ReachesRec, corpus:"XNV Tests"/Validate_OuterOwnXRecMarkedOnly_ReachesRec;
//! header of record/validate/XRecNestedValidateShapes.al "xRec's filters and marked-only state are Rec's").
//! The cells measured one call form each: `SetRange(Field, Value)` on a Code[20] field with one text value, or
//! `MarkedOnly(true)`, on an xRec that held no filter, mark or sort before, called by the trigger of the innermost Validate
//! itself (no procedure between), in the one Validate or the second one of two nested ones with zero, one or three procedures
//! between their triggers. Every other call form, field type, xRec view and nest keeps its own view, as before.

use super::XrecView;
use super::nested_validate::ValidateRun;
use crate::Session;
use crate::records::Rec;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use std::rc::Rc;

/// The procedures between the triggers of two nested Validates that the `*_ReachesRec` cells ran: none, one and three.
const PROCS_BETWEEN_MEASURED: [usize; 3] = [0, 1, 3];

impl Session {
    /// Before `method` runs on `x`: whether `xrec_view_to_rec` may serve it, which is the case for a call form of the cells on
    /// an xRec with no filter, mark or sort. Cheap for every other call.
    pub(crate) fn xrec_view_untouched_before(&self, method: RecordOp, x: &Rec) -> bool {
        matches!(method, RecordOp::SetRange | RecordOp::MarkedOnly)
            && !self.validate_sites.is_empty()
            && XrecView::of(&x.borrow()).untouched()
    }

    /// After `method` ran on `x` (`untouched_before` from `xrec_view_untouched_before`): when `x` is the xRec of the measured
    /// Validate nest and the call is a form of the cells, gives the nest's record the same filter or MarkedOnly state.
    pub(crate) fn xrec_view_to_rec(&self, method: RecordOp, x: &Rec, args: &[Value], untouched_before: bool) {
        if !untouched_before || !self.call_form_measured(method, x, args) {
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
        if method == RecordOp::SetRange {
            r.filters = filters;
        } else if marked {
            r.marked_only = true;
        }
    }

    /// `xRec.SetRange(Field, Value)` with a Code[20] field and one non-empty text value, or `xRec.MarkedOnly(true)`
    /// (corpus:"XNV Tests"/Validate_NoProcInnerFilters_ReachesRec, corpus:"XNV Tests"/Validate_NoProcInnerMarkedOnly_ReachesRec).
    fn call_form_measured(&self, method: RecordOp, x: &Rec, args: &[Value]) -> bool {
        match (method, args) {
            (RecordOp::MarkedOnly, [Value::Boolean(true)]) => true,
            (RecordOp::SetRange, [Value::Integer(pos), Value::Text(v) | Value::Code(v)]) => {
                let field_ty = self
                    .engine
                    .tables
                    .get(x.borrow().table as usize)
                    .and_then(|t| t.as_deref())
                    .and_then(|t| t.fields.get(*pos as usize))
                    .map(|f| &f.ty);
                matches!(field_ty, Some(RtType::Code(Some(20)))) && !v.as_str().is_empty()
            }
            _ => false,
        }
    }

    /// The record of the Validate nest whose shared xRec is `x`, when the nest and the code running now are the measured
    /// shape (`Session::nest_shape_measured`): the code is the trigger of the innermost Validate itself, the nest is one
    /// Validate or two with the procedures between their triggers the cells ran, and the record still has the view of its
    /// Insert.
    fn measured_nest_record(&self, x: &Rec) -> Option<Rec> {
        let handle = self.validate_sites.iter().find(|v| Rc::ptr_eq(&v.xrec, x))?.handle;
        let runs: Vec<&ValidateRun> = self.validate_sites.iter().filter(|v| v.handle == handle).collect();
        let rec = runs.first()?.rec.upgrade()?;
        let (o, i) = (runs.last()?.depth, self.call_stack.len());
        let nest_measured = match runs.as_slice() {
            [_] => true,
            [outer, inner] => PROCS_BETWEEN_MEASURED.contains(&(inner.depth - outer.depth - 1)),
            _ => false,
        };
        let measured = i == o + 1
            && i == self.frames.len()
            && !self.stamp_validating.contains(&handle)
            && nest_measured
            && runs.iter().all(|r| Rc::ptr_eq(&r.xrec, x))
            && self.nest_shape_measured(&rec, &runs);
        measured.then_some(rec)
    }
}

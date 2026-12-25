//! FlowFields of a temporary record under assigned permission sets: BC reads the CalcFormula table without asking for read
//! permission, on the routes the probe measured (assumption `temporary-record-flowfield-read-unchecked`, al-runner issue
//! 11796). The caller of a FlowField marks such a route as [`Asked::TemporaryHolder`]; the permission gate asks
//! [`temporary_holder_reads`]. Entry points: `Session::temporary_call_asked`, `Session::temporary_filter_asked`,
//! `temporary_field_ref_asked`.
//!
//! Measured (BC 27.5, 28.5, 29.0): `Record.CalcFields` (corpus-pr2785:"LT TFF Tests"), `FieldRef.CalcField` and a filter on
//! the FlowField read by `Count` or `FindFirst` (same codeunit). A page control keeps its own rule (BC leaves it off).

use al_builtins::record_op::RecordOp;

use crate::Session;
use crate::flowfields::{Asked, CalcFrame};
use crate::records::Rec;

/// Whether the record is temporary and of the session's own company (another company is not measured).
fn temporary_here(rec: &Rec) -> bool {
    let r = rec.borrow();
    r.temporary && r.company.is_none()
}

/// `asked` for `FieldRef.CalcField` on `rec`.
pub(crate) fn temporary_field_ref_asked(rec: &Rec, asked: Asked) -> Asked {
    if temporary_here(rec) { Asked::TemporaryHolder } else { asked }
}

/// Whether the FlowFields on `stack` read for a temporary holder: the outermost is asked for on a measured route and every
/// further one is the condition of a source row of the one before.
pub(crate) fn temporary_holder_reads(stack: &[CalcFrame]) -> bool {
    stack.split_first().is_some_and(|(outer, inner)| {
        outer.asked == Asked::TemporaryHolder && inner.iter().all(|f| f.asked == Asked::SourceRow)
    })
}

impl Session {
    /// `asked` for a `CalcFields` of `rec`: [`Asked::TemporaryHolder`] for the AL call `Record.CalcFields` on a temporary
    /// record.
    pub(crate) fn temporary_call_asked(&self, rec: &Rec, asked: Asked) -> Asked {
        if temporary_here(rec) && self.is_al_record_call(RecordOp::CalcFields, rec) {
            Asked::TemporaryHolder
        } else {
            asked
        }
    }

    /// Who asks for the FlowFields a filter of `rec` is checked against: [`Asked::TemporaryHolder`] for the AL call `Count`
    /// or `FindFirst` on a temporary record, else [`Asked::RecordFilter`].
    pub(crate) fn temporary_filter_asked(&self, rec: &Rec) -> Asked {
        let measured = [RecordOp::Count, RecordOp::FindFirst];
        if temporary_here(rec) && measured.into_iter().any(|m| self.is_al_record_call(m, rec)) {
            Asked::TemporaryHolder
        } else {
            Asked::RecordFilter
        }
    }
}

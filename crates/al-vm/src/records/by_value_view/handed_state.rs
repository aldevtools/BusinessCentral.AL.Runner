//! The view states of a caller's record that the cells hand by value from a report's or a codeunit's code, and that the
//! older rules of `by_value_view` do not name (`Session::handed_state_fresh`, al-runner issue 12371). Each cell's parameter
//! got the view of a fresh record, the same as in every other by-value cell. Assumption `by-value-report-procedure`.

use super::{ByValueCall, Dispatch, Rec, declared_view, fetched_row, load_after_read};
use crate::Session;
use crate::reports::ITEM_VIEW_GROUP;
use al_builtins::value::RecordState;
use al_ir::ObjKind;

impl Session {
    /// Whether the copy of `s` (the state of `source`), handed by `call` to a callee `measured_callee` names, gets the view
    /// of `fresh_copy`: the caller and the callee are each a report or a codeunit, the call is by name, and the state is one
    /// of record/filters/ByValueRefSetTable.al (the corpus PR of the `by-value-report-procedure` entry): the data item's
    /// `where()` handed from a procedure below its `OnAfterGetRecord`, a field sorted descending by SetAscending, a filter in
    /// filter group 3, or a report's data item with SetAutoCalcFields (`measured_auto_calc`; the copy keeps the value) or a
    /// SetLoadFields and a fetched row in the plain view `declared_view` names (the copy keeps the loaded fields). Filters
    /// in group 1 are every record's of the table and stay refused.
    pub(super) fn handed_state_fresh(&self, source: &Rec, s: &RecordState, call: &ByValueCall) -> bool {
        let objects = &self.engine.program.objects;
        let report_or_codeunit = |o: usize| matches!(objects[o].kind, ObjKind::Report | ObjKind::Codeunit);
        let item_view = s.filters.iter().any(|f| f.group == ITEM_VIEW_GROUP) && self.item_view_handed_below(source);
        call.dispatch == Dispatch::Direct
            && report_or_codeunit(call.callee)
            && self.frames.last().is_some_and(|&o| report_or_codeunit(o))
            && s.filters
                .iter()
                .all(|f| matches!(f.group, -1 | 0 | 2 | 3 | 4) || (item_view && f.group == ITEM_VIEW_GROUP))
            && matches!(s.filter_group, 0 | 2)
            && (!load_after_read(s) || (fetched_row(s) && declared_view(s, item_view)))
            && (s.auto_calc.is_empty() || self.measured_auto_calc(s))
            && (s.read_isolation.assigned() == 0 || !s.filters.is_empty())
    }
}

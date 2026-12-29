//! The view states of a report's record that the cells hand by value to the report's own procedure, and that the older
//! rules of `by_value_view` do not name (`Session::handed_state_fresh`, al-runner issue 12371). Each cell's parameter got
//! the view of a fresh record, the same as in every other by-value cell. Assumption `by-value-report-procedure`.

use super::{ByValueCall, Dispatch, Rec, declared_view, fetched_row, load_after_read};
use crate::Session;
use crate::reports::ITEM_VIEW_GROUP;
use al_builtins::value::RecordState;
use al_ir::ObjKind;

impl Session {
    /// Whether the copy of `s` (the state of `source`), handed by `call` to a callee `measured_callee` names, gets the view
    /// of `fresh_copy`: a report's call by name to a procedure of the same report, on the calling instance or another one.
    /// Where the record comes from does not matter (a data item's record, a local or global variable, a `var` or by-value
    /// parameter handed on, a returned record; the `Source_*` cells), so the rule does not ask. The states are those a cell
    /// of record/filters/ByValueRefSetTable.al (corpus PR 3021, open) hands: filters in filter groups -1, 0, 2, 3 and 4,
    /// on Normal fields, a FlowFilter or a FlowField, the data item's `where()` handed from a procedure below its
    /// `OnAfterGetRecord`, the caller standing in group 0 or 2, an ad hoc key, SetAscending, `Ascending(false)`, marks with
    /// and without MarkedOnly, any ReadIsolation level with a filter, SetAutoCalcFields (`measured_auto_calc`; the copy
    /// keeps the value), SetLoadFields with no read, and SetLoadFields and a fetched row in the plain view `declared_view`
    /// names (the copy keeps the loaded fields). A filter in group 1 is every record's of the table and stays refused. A
    /// codeunit's own call is [`Session::session_caller_fresh`]'s.
    pub(super) fn handed_state_fresh(&self, source: &Rec, s: &RecordState, call: &ByValueCall) -> bool {
        let item_view = s.filters.iter().any(|f| f.group == ITEM_VIEW_GROUP) && self.item_view_handed_below(source);
        call.dispatch == Dispatch::Direct
            && self.frames.last() == Some(&call.callee)
            && self.engine.program.objects[call.callee].kind == ObjKind::Report
            && s.filters
                .iter()
                .all(|f| matches!(f.group, -1 | 0 | 2 | 3 | 4) || (item_view && f.group == ITEM_VIEW_GROUP))
            && matches!(s.filter_group, 0 | 2)
            && (!load_after_read(s) || (fetched_row(s) && declared_view(s, item_view)))
            && (s.auto_calc.is_empty() || self.measured_auto_calc(s))
            && (s.read_isolation.assigned() == 0 || !s.filters.is_empty())
    }
}

//! The hand-on shapes inside one table that two assumptions name (al-runner issues 8973 and 10500): the routine that hands
//! the record on, the code that runs it, the row the record holds and its view. `Session::measured_callee` (by_value_view.rs)
//! asks [`Session::hand_on_routines_plain`] and [`Session::own_rec_hand_on`] (which asks [`Session::hand_on_view`]); the
//! copy gets `primary_view` and holds the assumption of the [`RowOrigin`].
//! - `by-value-validate-hand-on` (corpus PR 1604 and corpus PR 2060, record/filters/ByValueHandOnView.al): Rec or xRec handed
//!   on from a field's OnValidate that a `Record.Validate` statement of AL code started, a Validate with one or both arguments run by a routine of the kinds the cells have (`Session::validate_statement_has_cells`).
//! - `by-value-hand-on-view`, groups A and E of corpus PR 1604 and PR 1729: Rec handed on from the table's OnInsert, OnModify
//!   or a global procedure run from the test codeunit's own code on a row that code read (the mark `RecordState::codeunit_read`
//!   is `codeunit_read.rs`'s), the line of a TestPage list a control's write validates, and a plain local of another table.
//!
//! The test method that runs the code carries `[Test]` and, as the cells of the local probe measure (standalone probe,
//! observed on BC 27.5, 28.5 and 29.0 with the same readings), `[HandlerFunctions('<one ConfirmHandler>')]` and
//! `[Scope('OnPrem')]` ([`Session::measured_test_method`]); the group A cells of corpus PR 1604 carry `[Test]` alone. The record
//! handed on is the instance's `Rec` or `xRec` ([`Session::own_rec_hand_on`]); the list page of the page-driven Validate
//! may carry an action group (`PinnedCode::action_groups`, `pages/controls.rs`); a report's item row reaches one subscriber
//! the same way (group B, `EventArg::ItemRow` in `by_value_view.rs`).

use super::*;
impl Session {
    /// Whether the frame `back` frames below the running one and every frame below it run the test codeunit's own code, the
    /// stack of every group A cell (corpus PR 1604, open: the `[Test]` method `A_Validate_Proc_Group0FindFirst` and its local
    /// `ValidateRow1`, ByValueHandOnView.al:681-697; corpus PR 1729, open: ByValueTriggerOwnProcView.al): the test method
    /// at the bottom ([`Session::measured_test_method`]) and procedures of the same codeunit without attributes above it, no
    /// event frame ([`Session::only_test_codeunit_frames_with`]). A subscriber of a platform table or page event stands on no
    /// event frame (`dispatch.rs`); its attribute, the frame of a subscriber below a helper, a handler's attribute and
    /// another object's frame each keep main's answer (review of PR 9775, round 3).
    pub(crate) fn test_codeunit_code_at(&self, back: usize) -> bool {
        let i = self.frames.len().checked_sub(back + 1);
        i.is_some_and(|i| {
            self.only_test_codeunit_frames_with(self.frames[i], back, |o, r| self.measured_test_method(o, r))
        })
    }

    /// Whether `r`, the test method of codeunit `o`, carries the attributes of a cell of the local probe (assumption
    /// `by-value-hand-on-view`, probe hand-off fix-lost-scm-8969-8973-probe, cells `R01`-`R06` of the second app):
    /// `[Test]` without arguments, and each of `[HandlerFunctions('<name>')]` with the name of one ConfirmHandler procedure of
    /// the codeunit and `[Scope('OnPrem')]` at most once, in any order. The group A cells of corpus PR 1604 carry `[Test]`
    /// alone. Any other attribute (TestPermissions, TransactionModel, another handler kind or several handlers) keeps main's
    /// answer.
    fn measured_test_method(&self, o: &ir::Object, r: &ir::Routine) -> bool {
        let named = |a: &ir::Attribute, n: &str| a.name.eq_ignore_ascii_case(n);
        let confirm_handler = |a: &ir::Attribute| match a.args.as_slice() {
            [ir::Const::Text(name)] => o
                .routines
                .iter()
                .any(|h| h.name.eq_ignore_ascii_case(name) && h.attributes.iter().any(|x| named(x, "ConfirmHandler"))),
            _ => false,
        };
        let count = |n: &str| r.attributes.iter().filter(|a| named(a, n)).count();
        count("Test") == 1
            && count("HandlerFunctions") <= 1
            && count("Scope") <= 1
            && r.attributes.iter().all(|a| {
                (named(a, "Test") && a.args.is_empty())
                    || (named(a, "HandlerFunctions") && confirm_handler(a))
                    || Self::scope_on_prem(a)
            })
    }

    /// Whether the caller's routine and the callee's routine of a group A or E hand-on declare no attributes, as every
    /// routine of the cells does (corpus PR 1604, open, record/filters/ByValueHandOnView.al: callers `CallOwn` :121 and
    /// `ApplyLines` :199, callees `CheckValue` :130 and `CheckValueRec` :136; corpus PR 1729, open:
    /// ByValueOwnTableOtherRecView.al `ApplyLines` :49, `ApplyGlobal` :69, `GetNextLineNo` :85, `ExtApplyLines` :118,
    /// `ExtNextLineNo` :134, ByValueTriggerOwnProcView.al `CheckUnique` :80, `CheckOne` :91, `ExtCheck` :120). A trigger
    /// declares none. `[TryFunction]` or another attribute on either keeps main's answer (review of PR 9775, round 5).
    pub(super) fn hand_on_routines_plain(&self, call: &ByValueCall) -> bool {
        let callee = &self.engine.program.objects[call.callee].routines[call.routine];
        callee.attributes.is_empty() && self.frame_back(0).is_some_and(|(_, r, _)| r.attributes.is_empty())
    }

    /// The hand-on `source` makes when it is Rec or xRec of the caller, handed to a procedure of the caller's own table on the
    /// caller's own instance (`Proc(Rec)`, `Rec.Proc(Rec)`, `Proc(xRec)`), and its view is one [`Session::hand_on_view`]
    /// names for it; `None` for every other hand-on.
    /// - [`RowOrigin::ValidateStatement`], assumption `by-value-validate-hand-on`: the caller is a field's OnValidate that a
    ///   `Record.Validate` statement of AL code started on Rec ([`Session::al_validates_at`]), run by a routine of the kinds
    ///   [`Session::validate_statement_has_cells`] names, a Validate with one or both arguments, and a row and a page the cells have. Corpus PR 1604 (record/filters/ByValueHandOnView.al, merged, not pinned)
    ///   measures the statement in the test method (`A_Validate_*`, :699-1239); corpus PR 2060 (the same file, open) in a
    ///   codeunit that is not a test codeunit, a second codeunit level, a TryFunction, subscribers to OnAfterInsertEvent and
    ///   OnAfterModifyEvent, a ModalPageHandler (:1630-1832, :2225-2266), a page action on the page's Rec (:2421-2466), and
    ///   the table's own OnInsert, OnModify, procedure and the OnValidate of another field (:2489-2564), the pages and reads of
    ///   :3897-5168 ([`Session::validate_rec_measured`]), over the rows of
    ///   :1630-1832, :1882-2206 and :2600-2946 (Get, SetFilter, Reset, Clear, Reset and Init, a TestField or a Validate
    ///   before, two hand-on Validates in a row, FindSet loops). xRec is
    ///   measured from an OnValidate no other Validate of the record runs around (`A_Validate_Proc_OwnTable_Xrec*`,
    ///   :2361-2401; local probe cells R01-R06 of `by-value-hand-on-view`).
    /// - Assumption `by-value-hand-on-view`, run by the test codeunit's own procedures
    ///   ([`Session::test_codeunit_code_at`]): the line of a TestPage list a control's write validates
    ///   ([`RowOrigin::ListLine`], corpus PR 1790), or, from the table's OnInsert or OnModify (`A_Insert_*`, `A_Modify_*`) or
    ///   a global procedure of the table (`CallOwn`, called as `Row.CallOwn()` in `A_OwnProcedure_*`), a row a read of that
    ///   code left ([`RowOrigin::CodeunitRead`]; Rec only from these, xRec from an OnValidate alone: review of PR 9888,
    ///   round 1).
    pub(super) fn own_rec_hand_on(&self, call: &ByValueCall, source: &Rec) -> Option<RowOrigin> {
        let objects = &self.engine.program.objects;
        let callee = &objects[call.callee];
        let (Some(&o), Some(f)) = (self.frames.last(), self.call_stack.last()) else {
            return None;
        };
        let r = &objects[o].routines[f.routine];
        // The Validate runs on the instance's Rec; `source` is Rec or xRec of it.
        let rec = match callee
            .rec_slot
            .and_then(|s| call.instance.borrow().globals.get(s).cloned())
        {
            Some(Value::Record(r)) => r,
            _ => return None,
        };
        let handed = |slot: Option<usize>| {
            slot.is_some_and(
                |s| matches!(call.instance.borrow().globals.get(s), Some(Value::Record(r)) if Rc::ptr_eq(r, source)),
            )
        };
        let own_frame = o == call.callee && !f.event && std::ptr::eq(f.instance, Rc::as_ptr(call.instance));
        if !own_frame || !(handed(callee.rec_slot) || handed(callee.xrec_slot)) {
            return None;
        }
        let view = |origin, item_view| {
            self.hand_on_view(&source.borrow(), HandOn::OwnRec(origin), item_view)
                .then_some(origin)
        };
        // The hand-on of a Validate statement: the row of Rec and of the record handed on came from a source the cells have, and
        // the page whose Rec it is, if any, opened on a route the cells have (`Session::validate_rec_measured`).
        let validated = || {
            (self.validate_rec_measured(&rec)
                // xRec handed on from a page's action: no page cell hands xRec on (the xRec cells run from codeunits and tables).
                && !(handed(callee.xrec_slot) && self.validate_runs_under_page_code())
                && source.borrow().row_source.is_measured())
            .then(|| view(RowOrigin::ValidateStatement, self.holds_item_view_filters(source)))
            .flatten()
        };
        let depth = self.call_stack.len() - 1;
        let handle = Rc::as_ptr(&rec) as usize;
        let on_validate = r.is_trigger && r.field.is_some() && r.name.eq_ignore_ascii_case("OnValidate");
        if on_validate {
            // xRec of a Validate nested in another Validate of the record: no cell has it.
            let by_statement = match self.al_validates_at(handle, depth) {
                Some(1) => validated(),
                Some(_) if handed(callee.rec_slot) => validated(),
                _ => None,
            };
            // What main serves keeps serving where the statement path above does not: the list line of a TestPage control and
            // the row the test codeunit's own read left, whatever the Validate's arguments (`by-value-hand-on-view`).
            let by_main = || {
                if !self.test_codeunit_code_at(1) {
                    return None;
                }
                if self.sole_validate_list_line_at(handle, depth) {
                    return view(RowOrigin::ListLine, false);
                }
                (self.sole_validate_from_al_at(handle, depth) && rec.borrow().codeunit_read.0)
                    .then(|| view(RowOrigin::CodeunitRead, false))
                    .flatten()
            };
            return by_statement.or_else(by_main);
        }
        let measured_routine = match (r.is_trigger, r.field) {
            (false, _) => !r.local,
            (true, Some(_)) => false,
            (true, None) => r.name.eq_ignore_ascii_case("OnInsert") || r.name.eq_ignore_ascii_case("OnModify"),
        };
        (measured_routine && handed(callee.rec_slot) && self.test_codeunit_code_at(1) && rec.borrow().codeunit_read.0)
            .then(|| view(RowOrigin::CodeunitRead, false))
            .flatten()
    }

    /// Whether the Rec `rec` of the instance a `Record.Validate` statement runs on is one the cells of assumption
    /// `by-value-validate-hand-on` measure, each fact by equality: the row it holds came from a source the cells have
    /// ([`RowSource::is_measured`], `records/row_source.rs`: `A_Validate_TabRead_*` and `A_Validate_HopRead_*` of corpus PR 2060
    /// at c8127ce14 and the cells :1630-3868), and every page whose Rec it is is one of the cells of `pages/hand_on_cells.rs`
    /// (`Session::page_has_hand_on_cell`); the Rec of no page is the codeunit cells' (:1630-3780). The temporary Rec of a
    /// request page is served on no row ([`Session::note_request_page_source`]).
    fn validate_rec_measured(&self, rec: &Rec) -> bool {
        let (temporary, row, request_page_source) = {
            let s = rec.borrow();
            (s.temporary, s.row_source, s.request_page_source)
        };
        self.pages.page_events_running == 0
            && row.is_measured()
            && !request_page_source
            && self.every_page_holding_rec(rec, |s| self.page_has_hand_on_cell(s, temporary))
    }

    /// Marks the temporary `Rec` among `globals`, the defaults of `object`'s slots, when `object` is a report
    /// (`RecordState::request_page_source`): the record of its request page's temporary SourceTable. No cell of
    /// `by-value-validate-hand-on` holds a view on it and moves to another row, where BC keeps the caller's view (al-runner
    /// issue 12264), so it keeps main's answer. Every builder of a report's `Rec` slot calls this: `Session::instance` (a new
    /// instance, also the one after a run) and `Session::clear_all_store` (`ClearAll()` in the report's own code, with the
    /// defaults of `cleared_slot_defaults`). A login image carries the mark with the record, and `Clear(Rec)` and an
    /// assignment to `Rec` write into the record it already has.
    pub(crate) fn note_request_page_source(&self, object: usize, globals: &[Value]) {
        let o = &self.engine.program.objects[object];
        if o.kind != ObjKind::Report {
            return;
        }
        if let Some(Value::Record(r)) = o.rec_slot.and_then(|s| globals.get(s)) {
            let mut r = r.borrow_mut();
            r.request_page_source = r.temporary;
        }
    }

    /// Marks the assumptions a copy holds when its view is read.
    pub(crate) fn mark_view_assumptions(&self, assumed: &std::collections::BTreeSet<Assumption>) {
        for &a in assumed {
            assumptions::assume(a);
        }
    }

    /// Corpus PR 3027, P92SetTable.al. The general rule already handles ordinary
    /// sources. Only the four additional sources pass here, on both sides of the pair.
    pub(super) fn validate_row_set_table(&self, call: &ByValueCall, source: &Rec) -> bool {
        use al_builtins::filter::FilterExpr;

        let Some((&object, frame)) = self.frames.last().zip(self.call_stack.last()) else {
            return false;
        };
        let table = &self.engine.program.objects[call.callee];
        let Some(def) = table.table.as_ref() else { return false };
        if object != call.callee
            || frame.event
            || call.receiver
            || !std::ptr::eq(frame.instance, Rc::as_ptr(call.instance))
            || !self.test_codeunit_code_at(1)
            || !def.extensions.is_empty()
            || self.engine.events.any_subscriber_of(object)
        {
            return false;
        }
        let caller = &table.routines[frame.routine];
        let Some(field) = caller.field else { return false };
        let callee = &table.routines[call.routine];
        if !caller.is_trigger
            || !caller.name.eq_ignore_ascii_case("OnValidate")
            || def.fields[field].ty != RtType::Integer
            || def.keys[0].contains(&field)
            || callee.local
            || !normal_field(Some(def), field)
            || callee.is_trigger
            || callee.by_var.as_slice() != [false, false]
            || callee.locals[..2]
                .iter()
                .any(|local| local.ty != RtType::Record(call.callee as u32, false))
            || !self.hand_on_routines_plain(call)
        {
            return false;
        }
        let instance = call.instance.borrow();
        let Some(Value::Record(rec)) = table.rec_slot.and_then(|slot| instance.globals.get(slot)) else {
            return false;
        };
        let handle = Rc::as_ptr(rec) as usize;
        if !self.sole_validate_from_al_at(handle, self.call_stack.len() - 1)
            || !self.sole_validate_run(handle).is_some_and(|run| run.with_value)
            || self.pages.page_events_running != 0
            || !self.every_page_holding_rec(rec, |_| false)
        {
            return false;
        }
        let measured = |row: &Rec| {
            let state = row.borrow();
            state.row_source == al_builtins::value::RowSource::ValidationPair
                && !state.temporary
                && !state.request_page_source
                && !state.change_company_called
                && state.key == 0
                && state.ascending
                && state.filter_group == 0
                && self.hand_on_view(&state, HandOn::OwnRec(RowOrigin::ValidateStatement), false)
                && matches!(state.filters.as_slice(), [f] if f.group == 0
                    && def.keys[0].contains(&f.field)
                    && matches!(def.fields[f.field].ty, RtType::Code(_))
                    && matches!(&f.expr, FilterExpr::Range(Some(from), Some(to)) if f.equal_ends.is_none() && from.identical(to)))
        };
        measured(rec) && measured(source)
    }

    /// Whether corpus PRs 1604 and 1729 measure the view facts of `s` for a hand-on of `shape` [`Session::measured_callee`]
    /// names under `by-value-hand-on-view`. Every cell gives the copy a fresh view (ByValueHandOnView.al header: `gs={} grp=0
    /// ... key=Id asc=Yes`). Every fact by equality:
    /// - Group A ([`HandOn::OwnRec`] of [`RowOrigin::CodeunitRead`]): filters on Normal fields in groups -1, 0, 2 and 4 (`A_Validate_Proc_Group0FindFirst`,
    ///   `_Group2Filter`, `_Group4Filter`, `_GroupMinus1Filter`), the caller in group 0 or 2 (`_CallerInGroup2`), no marks
    ///   and MarkedOnly off; Rec holds the row a `Get` or `FindFirst` of the codeunit read, with no Init or other record method
    ///   since (`RecordState::codeunit_read`, codeunit_read.rs).
    /// - Group E from a table ([`HandOn::OtherRec`] of [`ObjKind::Table`]): filters on Normal fields in groups 0 and 2, the
    ///   caller in group 0 (`E_OwnProcedure_Proc_Group0Init`, `_Group2Filter`, `_Group0FindFirst`, `_NoView`), no marks and
    ///   MarkedOnly off.
    /// - Group E from a table extension: the view of its one cell, `TableExtProc_TwoGroup0Filters_Init` (corpus PR 1729,
    ///   ByValueOwnTableOtherRecView.al): filters on Normal fields in group 0, the caller in group 0, the primary key
    ///   ascending, no row read, no marks and MarkedOnly off.
    /// - Group A of a TestPage list line ([`RowOrigin::ListLine`]): filters on Normal fields in groups 0 and 2 (`R04`, `R05` of the
    ///   local probe: the filter of `Page.Run(Page::X, Filtered)` in group 0, the page's OnOpenPage filter in group 2), the
    ///   caller in group 0, the primary key ascending, no marks, MarkedOnly off.
    /// - Groups A and E: the primary key ascending, or a declared secondary key descending (`_SecondaryKeyDescending` of
    ///   both groups); no SetLoadFields, SetAutoCalcFields, ReadIsolation, ad hoc key or field sorted by SetAscending.
    /// - [`RowOrigin::ValidateStatement`] (assumption `by-value-validate-hand-on`, ByValueHandOnView.al): the views of
    ///   group A, filters in groups -1, 0, 2 and 4 (`A_Validate_Proc_HelperCodeunit_GroupMinus1Filter` :1990, `_Group4Filter`
    ///   :2008, `_Group2Filter` :1756) and the caller in group 0 or 2 (`_StandingInGroup2` :2026, `_StandingInGroup2Group0Filter`
    ///   :2044), on any declared key in either order (`_SecondaryKeyRead` :1720, `_SecondaryKeyDescending` :2062,
    ///   `_PrimaryKeyDescending` :2080); the rest as for groups A and E. `item_view`: the filters in group
    ///   [`ITEM_VIEW_GROUP`] are the `where()` of the data item whose record this is (`Session::holds_item_view_filters`),
    ///   which BC has in group 2 and does not hand on (corpus PR 2962, `BVX_DataItemTableView_Where`).
    pub(super) fn hand_on_view(&self, s: &RecordState, shape: HandOn, item_view: bool) -> bool {
        let table = self.engine.program.objects[s.table as usize].table.as_ref();
        let unmarked = s.marks.is_empty() && !s.marked_only;
        let key = match shape {
            HandOn::OtherRec(ObjKind::TableExtension) | HandOn::OwnRec(RowOrigin::ListLine) => {
                (s.key, s.ascending) == (0, true)
            }
            HandOn::OwnRec(RowOrigin::ValidateStatement) => true,
            _ => matches!((s.key, s.ascending), (0, true) | (1.., false)),
        };
        let groups = match shape {
            HandOn::OwnRec(RowOrigin::CodeunitRead | RowOrigin::ValidateStatement) => {
                (s.filters.iter())
                    .all(|f| matches!(f.group, -1 | 0 | 2 | 4) || (item_view && f.group == ITEM_VIEW_GROUP))
                    && matches!(s.filter_group, 0 | 2)
            }
            HandOn::OwnRec(RowOrigin::ListLine) => {
                s.filters.iter().all(|f| matches!(f.group, 0 | 2)) && s.filter_group == 0 && !s.codeunit_read.0
            }
            HandOn::OtherRec(ObjKind::Table) => {
                s.filters.iter().all(|f| matches!(f.group, 0 | 2)) && s.filter_group == 0
            }
            HandOn::OtherRec(ObjKind::TableExtension) => {
                s.filters.iter().all(|f| f.group == 0) && s.filter_group == 0 && s.position.is_none()
            }
            HandOn::OtherRec(_) => false,
        };
        groups
            && key
            && unmarked
            && s.filters.iter().all(|f| normal_field(table, f.field))
            && s.adhoc.is_none()
            && s.field_descending == 0
            && s.load.list.request().is_none()
            && plain_state(s)
    }
}

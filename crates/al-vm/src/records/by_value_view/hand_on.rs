//! The hand-on shapes of assumption `by-value-hand-on-view` that group A and group E of corpus PR 1604 and PR 1729 measure
//! (al-runner issue 8973): the routine that hands the record on, the code below it (the test method and its helpers, or a
//! TestPage control's write), the row the record holds and its view. `Session::measured_callee` (by_value_view.rs) asks
//! [`Session::hand_on_routines_plain`], [`Session::own_rec_hand_on`] and [`Session::hand_on_view`]; the copy gets
//! `primary_view` and holds the assumption. The mark `RecordState::codeunit_read` is `codeunit_read.rs`'s.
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

    /// Whether `source` is Rec of the caller, handed to a procedure of the caller's own table on the caller's own instance
    /// (`Proc(Rec)` or `Rec.Proc(Rec)`), from a routine group A of corpus PR 1604 (record/filters/ByValueHandOnView.al,
    /// open) and corpus PR 1729 (record/filters/ByValueTriggerOwnProcView.al, open) calls from, each by equality: a field's
    /// OnValidate started by a `Record.Validate` statement, the table's OnInsert or OnModify (`A_Validate_*`, `A_Insert_*`,
    /// `A_Modify_*`), or a global procedure of the table (`CallOwn`, called as `Row.CallOwn()` in `A_OwnProcedure_*`); in
    /// each, the code below the routine is the test codeunit's own procedures ([`Session::test_codeunit_code_at`]).
    /// Assumption `by-value-hand-on-view`.
    pub(super) fn own_rec_hand_on(&self, call: &ByValueCall, source: &Rec) -> Option<RowOrigin> {
        let objects = &self.engine.program.objects;
        let callee = &objects[call.callee];
        let (Some(&o), Some(f)) = (self.frames.last(), self.call_stack.last()) else {
            return None;
        };
        // The frame below the caller's and every frame below it: the code that called the caller's routine, or ran the
        // statement that started its trigger (every cell: the test codeunit's own procedures).
        let from_test_code = self.test_codeunit_code_at(1);
        let r = &objects[o].routines[f.routine];
        // An OnValidate a `Record.Validate` statement of AL code started (`ValidateRow1`, ByValueHandOnView.al:683), the
        // trigger running in the caller's frame: a TestPage control's write is another site (review of PR 9775, round 2).
        // The Validate runs on the instance's Rec; `source` is Rec or xRec of it (`DeleteTranslationsConditionally(xRec, ..)`
        // of table 7501 in the local probe, R01-R06: xRec's copy is fresh too).
        let handle = match callee
            .rec_slot
            .and_then(|s| call.instance.borrow().globals.get(s).cloned())
        {
            Some(Value::Record(r)) => Rc::as_ptr(&r) as usize,
            _ => return None,
        };
        let al_validate = || self.sole_validate_from_al_at(handle, self.call_stack.len() - 1);
        let list_line = || self.sole_validate_list_line_at(handle, self.call_stack.len() - 1);
        let on_validate = r.is_trigger && r.field.is_some() && r.name.eq_ignore_ascii_case("OnValidate");
        let measured_routine = match (r.is_trigger, r.field) {
            (false, _) => !r.local,
            (true, Some(_)) => on_validate && (al_validate() || list_line()),
            (true, None) => r.name.eq_ignore_ascii_case("OnInsert") || r.name.eq_ignore_ascii_case("OnModify"),
        };
        // xRec is handed on from a field's OnValidate only (C04, R01-R06 of the local probe; corpus PR 1790
        // `Page_*_Full`): from OnInsert, OnModify or a global procedure it keeps main's answer (review of PR 9888, round 1).
        let xrec_slot = callee.xrec_slot.filter(|_| on_validate);
        let holds_rec = o == call.callee
            && from_test_code
            && !f.event
            && std::ptr::eq(f.instance, Rc::as_ptr(call.instance))
            && measured_routine
            && [callee.rec_slot, xrec_slot].into_iter().flatten().any(
                |s| matches!(call.instance.borrow().globals.get(s), Some(Value::Record(r)) if Rc::ptr_eq(r, source)),
            );
        if !holds_rec {
            return None;
        }
        if r.is_trigger && r.field.is_some() && list_line() {
            return Some(RowOrigin::ListLine);
        }
        // The row is the one the instance's Rec holds (`source` may be its xRec).
        let read = matches!(call.instance.borrow().globals.get(callee.rec_slot?), Some(Value::Record(rec)) if rec.borrow().codeunit_read.0);
        read.then_some(RowOrigin::CodeunitRead)
    }

    /// Corpus PR 2298, recordref-fieldref/recordref/P92SetTable.al, OnValidate:
    /// measure Rec for Decimal validation and xRec for Integer or Code validation.
    pub(super) fn validate_row_set_table(&self, call: &ByValueCall, source: &Rec, index: usize) -> bool {
        use al_builtins::filter::FilterExpr;

        let Some((&object, frame)) = self.frames.last().zip(self.call_stack.last()) else {
            return false;
        };
        let table = &self.engine.program.objects[call.callee];
        let caller = &self.engine.program.objects[object].routines[frame.routine];
        let callee = &table.routines[call.routine];
        if !call.rec_then_xrec
            || object != call.callee
            || frame.event
            || !std::ptr::eq(frame.instance, Rc::as_ptr(call.instance))
            || !caller.is_trigger
            || !caller.name.eq_ignore_ascii_case("OnValidate")
            || callee.is_trigger
            || callee.by_var.as_slice() != [false, false]
            || callee.locals[..2]
                .iter()
                .any(|local| local.ty != RtType::Record(call.callee as u32, false))
            || !self.hand_on_routines_plain(call)
        {
            return false;
        }
        let Some(def) = table.table.as_ref() else { return false };
        let Some(field) = caller.field else { return false };
        let Some(key) = def.keys.first() else { return false };
        let slot = match (index, &def.fields[field].ty) {
            (0, RtType::Decimal) => table.rec_slot,
            (1, RtType::Integer) => table.xrec_slot,
            // CodeValidateTwoRanges and TagValidateTwoRanges transfer xRec
            // without a preceding GetView. CodeValidateOneRange stays outside this rule.
            (1, RtType::Code(Some(10 | 20)))
                if !callee.local && !key.contains(&field) && source.borrow().filters.len() == 2 =>
            {
                table.xrec_slot
            }
            _ => return false,
        };
        if !call.rec_is(slot, source) {
            return false;
        }
        let instance = call.instance.borrow();
        let Some(Value::Record(rec)) = table.rec_slot.and_then(|slot| instance.globals.get(slot)) else {
            return false;
        };
        if !self.sole_validate_from_al_at(Rc::as_ptr(rec) as usize, self.call_stack.len() - 1) {
            return false;
        }
        let state = source.borrow();
        if !group0_view(&state) || state.change_company_called {
            return false;
        }
        let equality = |filter: &al_builtins::filter::FieldFilter| match &filter.expr {
            FilterExpr::Range(Some(from), Some(to)) if !filter.typed_equal_ends && from.identical(to) => {
                Some(from.clone())
            }
            _ => None,
        };
        match state.filters.as_slice() {
            [one] if index == 1 => {
                (one.field == field || key.first() == Some(&one.field))
                    && normal_field(Some(def), one.field)
                    && def.fields[one.field].ty == RtType::Integer
                    && matches!(equality(one), Some(Value::Integer(_)))
            }
            [first, second] => {
                key.windows(2).any(|fields| fields == [first.field, second.field])
                    && [first, second].into_iter().all(|f| {
                        matches!(def.fields[f.field].ty, RtType::Code(_)) && matches!(equality(f), Some(Value::Code(_)))
                    })
            }
            _ => false,
        }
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
    pub(super) fn hand_on_view(&self, s: &RecordState, shape: HandOn) -> bool {
        let table = self.engine.program.objects[s.table as usize].table.as_ref();
        let unmarked = s.marks.is_empty() && !s.marked_only;
        let key = match shape {
            HandOn::OtherRec(ObjKind::TableExtension) | HandOn::OwnRec(RowOrigin::ListLine) => {
                (s.key, s.ascending) == (0, true)
            }
            _ => matches!((s.key, s.ascending), (0, true) | (1.., false)),
        };
        let groups = match shape {
            HandOn::OwnRec(RowOrigin::CodeunitRead) => {
                s.filters.iter().all(|f| matches!(f.group, -1 | 0 | 2 | 4)) && matches!(s.filter_group, 0 | 2)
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

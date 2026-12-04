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
            && !f.event
            && std::ptr::eq(f.instance, Rc::as_ptr(call.instance))
            && measured_routine
            && [callee.rec_slot, xrec_slot].into_iter().flatten().any(
                |s| matches!(call.instance.borrow().globals.get(s), Some(Value::Record(r)) if Rc::ptr_eq(r, source)),
            );
        if !holds_rec {
            return None;
        }
        if from_test_code && r.is_trigger && r.field.is_some() && list_line() {
            return Some(RowOrigin::ListLine);
        }
        // The row is the one the instance's Rec holds (`source` may be its xRec).
        let rec = match call.instance.borrow().globals.get(callee.rec_slot?) {
            Some(Value::Record(rec)) => rec.clone(),
            _ => return None,
        };
        if from_test_code && rec.borrow().codeunit_read.0 {
            return Some(RowOrigin::CodeunitRead);
        }
        // Rec itself (not xRec), its OnValidate started by a Validate statement of plain codeunit code: the local probe of
        // assumption `by-value-validate-from-codeunit`.
        (on_validate && al_validate() && self.plain_codeunit_code_below_trigger() && Rc::ptr_eq(&rec, source))
            .then_some(RowOrigin::ValidateFromCodeunit)
    }

    /// Whether the frames below the running trigger are a `[Test]` method of a test codeunit, with no attribute but
    /// `[HandlerFunctions]`, and above it only procedures of codeunits without attributes and no trigger, or a
    /// subscriber to a table's OnAfterInsertEvent: the stacks of the local probe of assumption
    /// `by-value-validate-from-codeunit` (the test method, a helper codeunit's procedure, an Insert(true) whose
    /// subscriber calls the helper, then `Validate`).
    fn plain_codeunit_code_below_trigger(&self) -> bool {
        let base = self.test_frame_base();
        let end = self.frames.len().saturating_sub(1);
        if end <= base || self.call_stack.len() != self.frames.len() {
            return false;
        }
        let objects = &self.engine.program.objects;
        let test_method = |r: &ir::Routine| {
            r.attributes
                .iter()
                .filter(|a| a.name.eq_ignore_ascii_case("Test"))
                .count()
                == 1
                && r.attributes.iter().all(|a| {
                    (a.name.eq_ignore_ascii_case("Test") && a.args.is_empty())
                        || a.name.eq_ignore_ascii_case("HandlerFunctions")
                })
        };
        // `[EventSubscriber(ObjectType::Table, ..., OnAfterInsertEvent, ...)]` alone (BS1-BS3 of the probe); a
        // platform event's subscriber runs on no event frame.
        let after_insert_subscriber = |r: &ir::Routine| {
            matches!(r.attributes.as_slice(), [a] if a.name.eq_ignore_ascii_case("EventSubscriber") && {
                let args = crate::events::split_args(&a.text);
                matches!(args.as_slice(), [kind, _, event, ..]
                    if kind.eq_ignore_ascii_case("ObjectType::Table")
                        && crate::events::unquote(event).eq_ignore_ascii_case("OnAfterInsertEvent"))
            })
        };
        Self::is_test_codeunit(&objects[self.frames[base]])
            && (base..end).all(|i| {
                let (o, f) = (&objects[self.frames[i]], &self.call_stack[i]);
                o.kind == ObjKind::Codeunit
                    && !f.event
                    && o.routines.get(f.routine).is_some_and(|r| {
                        !r.is_trigger
                            && if i == base {
                                test_method(r)
                            } else {
                                r.attributes.is_empty() || after_insert_subscriber(r)
                            }
                    })
            })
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
            // The primary key or a declared secondary key, ascending (SetCurrentKey(Name) in the probe).
            HandOn::OwnRec(RowOrigin::ValidateFromCodeunit) => s.ascending,
            _ => matches!((s.key, s.ascending), (0, true) | (1.., false)),
        };
        let groups = match shape {
            HandOn::OwnRec(RowOrigin::CodeunitRead) => {
                s.filters.iter().all(|f| matches!(f.group, -1 | 0 | 2 | 4)) && matches!(s.filter_group, 0 | 2)
            }
            HandOn::OwnRec(RowOrigin::ListLine) => {
                s.filters.iter().all(|f| matches!(f.group, 0 | 2)) && s.filter_group == 0 && !s.codeunit_read.0
            }
            HandOn::OwnRec(RowOrigin::ValidateFromCodeunit) => {
                s.filters.iter().all(|f| f.group == 0) && s.filter_group == 0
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

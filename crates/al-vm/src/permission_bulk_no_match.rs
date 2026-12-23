//! A denied ModifyAll or DeleteAll whose filter matches no row of a table that holds rows (ADR-062 probe P2).
//!
//! BC denies it as it denies one that matches rows: corpus:"LT Y19 Perm Writes"/Op pins one shape, and
//! corpus:"LT NM No Match Shapes" and corpus:"LT NT No Match Triggers"
//! pin the denial in each shape they change. The measured shapes are allowlists of their facts here; every other no-match
//! shape is refused.

use crate::Session;
use crate::permissions::{Access, Op};
use al_builtins::filter::FilterExpr;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};

/// What a test method says of TestPermissions in a test codeunit with `TestPermissions = Disabled` (`Session::test_method_state`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum MethodState {
    /// The codeunit's property stands, or the method says Disabled too.
    Disabled,
    /// The method's attribute says Restrictive or NonRestrictive.
    Attribute,
}

/// Who calls a record method that the permission gate checks.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum RecordCaller {
    /// The runtime, on behalf of a page, report, xmlport or validation.
    Runtime,
    /// AL code, through a Record variable.
    Record,
    /// AL code, through a RecordRef.
    RecordRef,
}

impl RecordCall {
    /// A record call that is a statement (its return value not used).
    pub(crate) fn statement(
        method: RecordOp,
        caller: RecordCaller,
        table: usize,
        temporary: bool,
        run_trigger: bool,
    ) -> Self {
        RecordCall {
            method,
            caller,
            table,
            temporary,
            run_trigger,
            statement: true,
        }
    }
}

impl RecordCaller {
    /// AL code calls the method (a Record or RecordRef method).
    pub(crate) fn al(self) -> bool {
        self != RecordCaller::Runtime
    }
}

/// A record method that runs while the permission gate is on: the facts of the call that started a trigger.
#[derive(Clone, PartialEq, Eq, Debug)]
pub(crate) struct RecordCall {
    method: RecordOp,
    caller: RecordCaller,
    /// The table object of the record.
    table: usize,
    temporary: bool,
    /// The arguments are exactly `true` (RunTrigger).
    run_trigger: bool,
    /// The call is a statement: its return value is not used.
    statement: bool,
}

/// The rows of the target table and the facts of the record that the measured shapes compare.
pub(crate) struct Target {
    pub(crate) rows: usize,
    /// The one filter: (field position, value), a range of one value in filter group 0, whatever call set it (SetRange
    /// with one or two equal values, SetRecFilter, CopyFilters).
    pub(crate) filter: Option<(usize, Value)>,
    /// The field positions of each key, the primary key first.
    pub(crate) keys: Vec<Vec<usize>>,
    pub(crate) types: Vec<RtType>,
    /// The FieldClass of each field.
    pub(crate) classes: Vec<al_ir::FieldClass>,
    /// The table is per company (`DataPerCompany` is not false).
    pub(crate) per_company: bool,
}

impl Target {
    /// The primary key's field positions.
    pub(crate) fn key(&self) -> &[usize] {
        &self.keys[0]
    }
}

impl Session {
    /// A RecordRef's record method of AL code runs `record_op` next: the gate checks it as a RecordRef's call.
    pub(crate) fn recordref_permission_call(&mut self) {
        if self.permission_checks() {
            self.permission_from_al = true;
            self.permission_from_recordref = true;
        }
    }

    /// The permission gate of a record method `record_op` runs, while the gate is on: it checks the call and opens it in
    /// `record_calls`. Returns whether it opened it; the caller closes it with [`Session::close_record_call`] when the method
    /// returns, also with an error.
    pub(crate) fn permission_gate_and_open(
        &mut self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
    ) -> Result<bool, Signal> {
        let from_recordref = std::mem::take(&mut self.permission_from_recordref);
        if !self.permission_checks() {
            return Ok(false);
        }
        let caller = match (std::mem::take(&mut self.permission_from_al), from_recordref) {
            (false, _) => RecordCaller::Runtime,
            (true, false) => RecordCaller::Record,
            (true, true) => RecordCaller::RecordRef,
        };
        self.permission_gate_record(method, rec, args, caller)?;
        let (table, temporary) = {
            let r = rec.borrow();
            (r.table as usize, r.temporary)
        };
        self.record_calls.push(RecordCall {
            method,
            caller,
            table,
            temporary,
            run_trigger: matches!(args, [Value::Boolean(true)]),
            statement: !self.ret_used,
        });
        Ok(true)
    }

    /// Closes the record method [`Session::permission_gate_and_open`] opened.
    pub(crate) fn close_record_call(&mut self) {
        self.record_calls.pop();
    }

    /// Whether BC denies `method` (ModifyAll or DeleteAll) on `rec` whose filters match no row while the table holds `rows`
    /// rows, as it denies one that matches rows: true in the measured shapes, false (the caller refuses) in every other.
    /// `by` is the object whose code makes the access; `indirect` whether its Permissions property grants it.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn bulk_no_match_denied(
        &mut self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
        rows: usize,
    ) -> Result<bool, Signal> {
        let target = self.no_match_target(rec, rows)?;
        // Facts every measured shape shares: a Record variable (not a RecordRef), code whose object grants nothing on the
        // table, a table that runs no trigger (corpus:table:"LT Y19 Row" "LT Y19 Row"; corpus:table:"LT NM Target" "LT NM
        // Target", corpus:table:"LT NT Target" "LT NT Target").
        let table = rec.borrow().table as usize;
        if caller != RecordCaller::Record || indirect || !self.table_runs_no_trigger(table) {
            return Ok(false);
        }
        if self.pinned_no_match(method, args, access, by, &target) {
            return Ok(true);
        }
        if probed_no_match_write(method, args, &target)
            && self.levels_are(access, &[[1, 0, 0, 0], [1, 1, 0, 0]])
            && self.probed_sets(table)
            && self.probed_no_match_caller(by)
        {
            return Ok(true);
        }
        Ok(false)
    }

    /// The facts of `rec` and its table that the measured no-match shapes compare, the table holding `rows` rows.
    pub(crate) fn no_match_target(&mut self, rec: &crate::records::Rec, rows: usize) -> Result<Target, Signal> {
        let t = self.table(rec)?;
        let r = rec.borrow();
        let filter = match r.filters.as_slice() {
            [f] if f.group == 0 && !r.marked_only => match &f.expr {
                FilterExpr::Range(Some(a), Some(b))
                    if matches!(al_builtins::ops::compare_key_value(a, b), Ok(std::cmp::Ordering::Equal)) =>
                {
                    Some((f.field, a.clone()))
                }
                _ => None,
            },
            _ => None,
        };
        Ok(Target {
            rows,
            filter,
            keys: t.keys.clone(),
            types: t.fields.iter().map(|f| f.ty.clone()).collect(),
            classes: self.engine.field_facts[t.object as usize]
                .iter()
                .map(|f| f.class)
                .collect(),
            per_company: t.per_company,
        })
    }

    /// record/Y19PermWrites.al:294-307 (Y19_P2_SetR, Y19_P2_SetRI; BC 27, 28, 29): `Row.SetRange(Id, 100)` then
    /// `DeleteAll()`, `DeleteAll(true)`, `ModifyAll(Value, 99)` or `ModifyAll(Value, 99, true)` in local procedure `Op` of
    /// test codeunit 91950, called by the test method (RunCase, :257-265). The table "LT Y19 Row" has an Integer primary
    /// key Id and an Integer field Value (corpus:table:"LT Y19 Row") and two rows (Seed, Y19PermObjects.al:443-462); the sets
    /// are R and RI on it (Y19_P2_SetR :57, Y19_P2_SetRI :85).
    fn pinned_no_match(&self, method: RecordOp, args: &[Value], access: Access, by: usize, t: &Target) -> bool {
        let Some((field, value)) = &t.filter else {
            return false;
        };
        let written_ok = match method {
            RecordOp::DeleteAll => matches!(args, [] | [Value::Boolean(_)]),
            RecordOp::ModifyAll => match args {
                [Value::Integer(p), v] | [Value::Integer(p), v, Value::Boolean(_)] => {
                    let p = *p as usize;
                    !t.key().contains(&p) && t.types.get(p) == Some(&RtType::Integer) && matches!(v, Value::Integer(_))
                }
                _ => false,
            },
            _ => false,
        };
        written_ok
            && t.rows == 2
            && t.key() == [*field]
            && t.types.get(*field) == Some(&RtType::Integer)
            && matches!(value, Value::Integer(_))
            && self.levels_are(access, &[[1, 0, 0, 0], [1, 1, 0, 0]])
            && self.test_codeunit_code(by)
    }

    /// The sets the no-match probes measured: `Permissions Mock.Set(X)` assigned 'All Objects' and then one set X, declared by
    /// the app that declares table `table` (Y19PermNoMatchShapes.al:112-126, :296; corpus:permissionset:"LT NT R", corpus:"LT NT No Match Triggers"/Run),
    /// in a test codeunit with `TestPermissions = Disabled` (Y19PermNoMatchShapes.al:131, Y19PermNoMatchTriggers.al:172).
    pub(crate) fn probed_sets(&self, table: usize) -> bool {
        let heads = self.engine.program.objects.heads();
        let set_app = self.mock_set_one().map(|s| heads[s].app);
        set_app == Some(heads[table].app) && self.test_permissions_disabled()
    }

    /// The one set X of `Permissions Mock.Set(X)`: the session's roles are 'All Objects' and then X, and one permission set
    /// object declares X. Its object index.
    pub(crate) fn mock_set_one(&self) -> Option<usize> {
        let [all, set] = self.permission_roles.as_slice() else {
            return None;
        };
        if all != "ALL OBJECTS" {
            return None;
        }
        self.declaring_set(set)
    }

    /// The one permission set object that declares role `set` (upper case), by its object index; `None` when no object or
    /// more than one declares it.
    pub(crate) fn declaring_set(&self, set: &str) -> Option<usize> {
        let heads = self.engine.program.objects.heads();
        let mut declaring = heads
            .iter()
            .enumerate()
            .filter(|(_, o)| o.kind == al_ir::ObjKind::PermissionSet && o.id.is_some() && o.name.to_uppercase() == set);
        match (declaring.next(), declaring.next()) {
            (Some((i, _)), None) => Some(i),
            _ => None,
        }
    }

    /// What the running test method says of TestPermissions in a test codeunit with `TestPermissions = Disabled` (the method's attribute
    /// wins for the runner, `effective_test_permissions`, and decides whether the runner assigns its sets): `Disabled` is the state of
    /// every cell of corpus PR 2136 but cell 28, `Attribute` that of cell 28 (`[TestPermissions(Restrictive)]` and `(NonRestrictive)`,
    /// Twin10 G5_28 :3246-:3345; BC's answer to the attribute differs by host, No on a local Windows BC 29.0 container and Yes on the Linux CI container, so it is not measurable and stays refused). A codeunit without the property, and any other value, is no cell's state: `None`. Outside a test method
    /// of the running test codeunit, the codeunit's property alone.
    pub(crate) fn test_method_state(&self) -> Option<MethodState> {
        if !self.test_permissions_disabled() {
            return None;
        }
        match &self.test_method_permissions {
            Some((object, v)) if *object == self.test_object() => match v.to_ascii_lowercase().as_str() {
                "disabled" => Some(MethodState::Disabled),
                "restrictive" | "nonrestrictive" => Some(MethodState::Attribute),
                _ => None,
            },
            _ => Some(MethodState::Disabled),
        }
    }

    /// The test codeunit has `TestPermissions = Disabled` and the running method does not override it: the state of the lowered arm's
    /// cells (corpus PR 2075) and of the unlowered arm's but cell 28 (`test_method_state`).
    pub(crate) fn test_method_permissions_disabled(&self) -> bool {
        self.test_method_state() == Some(MethodState::Disabled)
    }

    /// The running test method has the TestPermissions of its codeunit or `Disabled`: its own attribute brings no other value (a value
    /// that only repeats the codeunit's reaches the platform as the codeunit's does, `effective_test_permissions`). True outside a test
    /// method (an install, an OnRun). `[TestPermissions(Restrictive)]` and `(NonRestrictive)` in a codeunit of another value are cell 28
    /// of corpus PR 2136 (`test_method_state`): what a read-permission call answers there differs by host.
    pub(crate) fn test_method_adds_no_permissions(&self) -> bool {
        match &self.test_method_permissions {
            Some((object, v)) if *object == self.test_object() => {
                v.eq_ignore_ascii_case("Disabled") || v.eq_ignore_ascii_case(self.codeunit_test_permissions())
            }
            _ => true,
        }
    }

    /// Whether the test codeunit of the running test (its first frame) has `TestPermissions = Disabled`.
    pub(crate) fn test_permissions_disabled(&self) -> bool {
        self.codeunit_test_permissions().eq_ignore_ascii_case("Disabled")
    }

    /// The TestPermissions of the test codeunit of the running test (its first frame).
    fn codeunit_test_permissions(&self) -> &str {
        let heads = self.engine.program.objects.heads();
        let codeunit = self.frames.get(self.test_frame_base()).map(|&t| &heads[t]);
        crate::test_runner_host::codeunit_test_permissions(codeunit.map_or(&[], |c| c.properties.as_slice()))
    }

    /// The code that makes the access in a shape the no-match probes measured:
    /// - a procedure of the test codeunit, with only procedures of it below, while no record method runs
    ///   (corpus:"LT NM No Match Shapes"/Op, ops 1-6);
    /// - a procedure of a codeunit of the app without properties, called by procedures of the test codeunit while no record
    ///   method runs (corpus:"LT NM App Writer", corpus:"LT NM No Match Shapes"/Op, ops 21 and 22);
    /// - the OnDelete trigger of a table, called by procedures of the test codeunit through one of the record calls in
    ///   [`probed_delete_start`], the one record method that runs (corpus:"LT NM No Match Shapes"/Op, ops 11-14;
    ///   corpus:"LT NT No Match Triggers"/Op, ops 31-34, 51-102, 131);
    /// - a subscriber of a codeunit without properties to the OnBeforeDeleteEvent of a table and to no other event, raised by
    ///   the statement `Delete(true)` of a Record variable of that table in a procedure of the test codeunit, the one record
    ///   method that runs (corpus:"LT NT P12 Subscriber", corpus:"LT NT No Match Triggers"/Op, op 122).
    fn probed_no_match_caller(&self, by: usize) -> bool {
        if self.test_codeunit_code(by) {
            return true;
        }
        let engine = self.engine.clone();
        let o = &engine.program.objects[by];
        let (Some(&last), Some(f)) = (self.frames.last(), self.call_stack.last()) else {
            return false;
        };
        let Some(routine) = o.routines.get(f.routine) else {
            return false;
        };
        let start = match self.record_calls.as_slice() {
            [c] => Some(c),
            _ => None,
        };
        let app_procedure = o.kind == al_ir::ObjKind::Codeunit
            && o.properties.is_empty()
            && !routine.is_trigger
            && self.record_calls.is_empty();
        let trigger = self.delete_trigger_of(by).is_some() && start.is_some_and(|c| probed_delete_start(c, by));
        // A subscriber runs right above the frame of the code whose Delete raised the event (no publisher frame).
        let subscriber = o.kind == al_ir::ObjKind::Codeunit
            && o.properties.is_empty()
            && start.is_some_and(|c| {
                *c == probed_subscriber_start(c.table)
                    && engine.events.subscriptions_of(by, f.routine) == [(c.table, "onbeforedeleteevent")]
            });
        last == by && !f.event && (app_procedure || trigger || subscriber) && self.only_test_codeunit_frames(by, 1)
    }

    /// Whether the session's levels Read, Insert, Modify and Delete on the accessed table are one of `allowed`.
    pub(crate) fn levels_are(&self, access: Access, allowed: &[[u8; 4]]) -> bool {
        let Some(eff) = &self.permissions else {
            return false;
        };
        let levels = [Op::Read, Op::Insert, Op::Modify, Op::Delete].map(|op| eff.level(Access { op, ..access }));
        allowed.contains(&levels)
    }

    /// The routine of the running frame when it is the OnDelete trigger of table object `by`.
    fn delete_trigger_of(&self, by: usize) -> Option<usize> {
        let engine = self.engine.clone();
        let o = &engine.program.objects[by];
        let f = self.call_stack.last()?;
        let is_delete = o.kind == al_ir::ObjKind::Table
            && self.frames.last() == Some(&by)
            && !f.event
            && o.routines
                .get(f.routine)
                .is_some_and(|r| r.is_trigger && r.field.is_none() && r.name.eq_ignore_ascii_case("OnDelete"));
        is_delete.then_some(f.routine)
    }

    /// The access is made by a procedure of test codeunit `by` with only its procedures below, while no record method runs
    /// (corpus:"LT Y19 Perm Writes"/RunCase, corpus:"LT Y19 Perm Writes"/Op; corpus:"LT NM No Match Shapes"/RunAll, corpus:"LT NM No Match Shapes"/RunCase, corpus:"LT NM No Match Shapes"/Seed, corpus:"LT NM No Match Shapes"/Op).
    pub(crate) fn test_codeunit_code(&self, by: usize) -> bool {
        self.record_calls.is_empty() && self.only_test_codeunit_frames(by, 0)
    }

    /// Whether every frame of the test, but the last `skip`, is a procedure of one test codeunit, which is `by` when `skip`
    /// is 0: the first frame the test method, with the one attribute `[Test]`, and each frame above it a procedure without
    /// attributes (no subscriber, handler or try function), as the measured RunCase and Op (corpus:"LT Y19 Perm Writes"/RunCase;
    /// corpus:"LT NM No Match Shapes"/RunAll, corpus:"LT NM No Match Shapes"/RunCase, corpus:"LT NM No Match Shapes"/Seed, corpus:"LT NM No Match Shapes"/Op; corpus:"LT NT No Match Triggers"/NT_31_ParentFilteredDeleteAllTrue, corpus:"LT NT No Match Triggers"/NT_32_ParentDeleteAllTrue, corpus:"LT NT No Match Triggers"/NT_33_RecordRefDeleteTrue, corpus:"LT NT No Match Triggers"/NT_34_TemporaryParentDeleteTrue, corpus:"LT NT No Match Triggers"/NT_51_TargetUsedBeforeModifyAll, corpus:"LT NT No Match Triggers"/NT_61_BlankParentCode, corpus:"LT NT No Match Triggers"/NT_71_SecondaryKeyFilterField, corpus:"LT NT No Match Triggers"/NT_81_Code20FilterField, corpus:"LT NT No Match Triggers"/NT_91_CommitBeforeAssign, corpus:"LT NT No Match Triggers"/NT_101_LiteralFilter, corpus:"LT NT No Match Triggers"/NT_102_OtherFieldOfParentFilter, corpus:"LT NT No Match Triggers"/NT_121_TableExtensionOnDelete, corpus:"LT NT No Match Triggers"/NT_122_OnBeforeDeleteSubscriber, corpus:"LT NT No Match Triggers"/NT_131_DeleteFalseInsertDeleteTrue, corpus:"LT NT No Match Triggers"/Run, corpus:"LT NT No Match Triggers"/Seed).
    pub(crate) fn only_test_codeunit_frames(&self, by: usize, skip: usize) -> bool {
        self.only_test_codeunit_frames_with(
            by,
            skip,
            |_, r| matches!(r.attributes.as_slice(), [a] if a.name.eq_ignore_ascii_case("Test") && a.args.is_empty()),
        )
    }

    /// [`Session::only_test_codeunit_frames`] with the test method's own attributes decided by `test_method` (the routine of
    /// the test codeunit and the routine of the bottom frame) instead of the one `[Test]`; every other frame is as there.
    pub(crate) fn only_test_codeunit_frames_with(
        &self,
        by: usize,
        skip: usize,
        test_method: impl Fn(&al_ir::Object, &al_ir::Routine) -> bool,
    ) -> bool {
        let base = self.test_frame_base();
        let end = self.frames.len().saturating_sub(skip);
        if end <= base || self.call_stack.len() != self.frames.len() {
            return false;
        }
        let engine = self.engine.clone();
        let first = self.frames[base];
        let o = &engine.program.objects[first];
        Self::is_test_codeunit(o)
            && (skip != 0 || first == by)
            && (base..end).all(|i| {
                let f = &self.call_stack[i];
                let attributes_ok = |r: &al_ir::Routine| {
                    if i == base {
                        test_method(o, r)
                    } else {
                        r.attributes.is_empty()
                    }
                };
                self.frames[i] == first
                    && !f.event
                    && o.routines
                        .get(f.routine)
                        .is_some_and(|r| !r.is_trigger && attributes_ok(r))
            })
    }
}

/// The record calls the no-match probes measured as the start of the OnDelete trigger of table `table`, each a statement on that
/// table with RunTrigger true: `Delete(true)` of a Record variable (corpus:"LT NM No Match Shapes"/Op,
/// corpus:"LT NT No Match Triggers"/Op), also of a temporary one (corpus:"LT NT No Match Triggers"/Op, op 34); `DeleteAll(true)`
/// of a Record variable, filtered or not (corpus:"LT NT No Match Triggers"/Op, ops 31 and 32); `Delete(true)` of a RecordRef
/// (corpus:"LT NT No Match Triggers"/Op, op 33).
fn probed_delete_start(c: &RecordCall, table: usize) -> bool {
    let call = |method, caller, temporary| RecordCall {
        method,
        caller,
        table,
        temporary,
        run_trigger: true,
        statement: true,
    };
    [
        call(RecordOp::Delete, RecordCaller::Record, false),
        call(RecordOp::Delete, RecordCaller::Record, true),
        call(RecordOp::DeleteAll, RecordCaller::Record, false),
        call(RecordOp::Delete, RecordCaller::RecordRef, false),
    ]
    .contains(c)
}

/// The record call the no-match probes measured as the start of an OnBeforeDeleteEvent subscriber: the statement `Delete(true)`
/// of a Record variable, not temporary, of table `table` (corpus:"LT NT No Match Triggers"/Op, op 122).
fn probed_subscriber_start(table: usize) -> RecordCall {
    RecordCall {
        method: RecordOp::Delete,
        caller: RecordCaller::Record,
        table,
        temporary: false,
        run_trigger: true,
        statement: true,
    }
}

/// The written shape of a no-match bulk write the probes measured (corpus:table:"LT NM Target" "LT NM Target", one
/// key; corpus:table:"LT NT Target" "LT NT Target", a second key on the Code[10] field "Parent Code"; both an Integer
/// primary key Id as first field; per company), one or two rows, none matching (Seed, corpus:"LT NM No Match Shapes"/Seed),
/// and one filter, a range of one value in filter group 0, on a field of FieldClass Normal:
/// - the primary key to 100 (ops 1, 13, 22: `SetRange(Id, 100)`), or a Code[10] or Code[20] field outside the primary key
///   to 'P1' or '' (the other ops: the parent's Code 'P1', corpus:"LT NM No Match Shapes"/Seed, corpus:"LT NT No Match Triggers"/Seed;
///   blank in corpus:"LT NT No Match Triggers" op 61, corpus:"LT NT No Match Triggers"/Seed; Code[20] op 81);
/// - `DeleteAll()` (ops 6 and 14), or `ModifyAll` of a field of FieldClass Normal outside the primary key: an Integer field
///   to 99 (ops 1, 2, 13, 22: `ModifyAll(Value, 99)`), or a Code[10] or Code[20] field to '' or 'Y' (ops 3, 4, 11, 12, 21,
///   81); with RunTrigger true as third argument (op 5) or no third argument.
fn probed_no_match_write(method: RecordOp, args: &[Value], t: &Target) -> bool {
    let Some((field, value)) = &t.filter else {
        return false;
    };
    let normal = |p: usize| t.classes.get(p) == Some(&al_ir::FieldClass::Normal);
    let int = |p: usize| normal(p) && t.types.get(p) == Some(&RtType::Integer);
    let code = |p: usize| normal(p) && matches!(t.types.get(p), Some(RtType::Code(Some(10 | 20))));
    let outside_key = |p: usize| !t.key().contains(&p);
    let table_ok = t.key() == [0]
        && int(0)
        && match t.keys.as_slice() {
            [_] => true,
            [_, k2] => matches!(k2.as_slice(), [p] if t.types.get(*p) == Some(&RtType::Code(Some(10)))),
            _ => false,
        };
    let filter_ok = (t.key() == [*field] && matches!(value, Value::Integer(100)))
        || (outside_key(*field)
            && code(*field)
            && matches!(value, Value::Code(s) if s.as_str().is_empty() || s.as_str() == "P1"));
    let written_ok = match (method, args) {
        (RecordOp::DeleteAll, []) => true,
        (RecordOp::ModifyAll, [Value::Integer(p), v] | [Value::Integer(p), v, Value::Boolean(true)]) => {
            let p = *p as usize;
            outside_key(p)
                && ((int(p) && matches!(v, Value::Integer(99)))
                    || (code(p)
                        && matches!(v, Value::Text(s) | Value::Code(s) if s.as_str().is_empty() || s.as_str() == "Y")))
        }
        _ => false,
    };
    table_ok && t.per_company && filter_ok && written_ok && matches!(t.rows, 1 | 2)
}

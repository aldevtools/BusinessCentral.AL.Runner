//! What the client reads from the page's own Boolean OnInsertRecord or OnModifyRecord (al-runner issue 7628).
//!
//! - An `exit(value)` that ran is the answer: `exit(false)` vetoes (corpus:"TRT Tests"/OnInsertRecord_ReturningFalse_SuppressesTheInsert
//!   OnInsertRecord_ReturningFalse_SuppressesTheInsert, corpus:"LT OnInsertRecord False").
//! - A trigger without any `exit(value)` and without a named return value does not veto (pages/currpage/
//!   corpus:page:"ALT Page Update New Row Card": OnInsertRecord assigns the key and exits nothing, and the row is saved).
//! - A named return value that ends true saves (corpus:"PG6 RT Trigger Return"/True_Insert_OpenNewSetValueClose, corpus:"PG6 RT Trigger Return"/True_Insert_OpenNewSetValueNext, corpus:"PG6 RT Trigger Return"/True_Modify_SetValueNext, corpus:"PG6 RT Trigger Return"/True_Modify_SetValueClose, the True cells; the rule
//!   main had).
//! - An `exit(value)` that did not run, without a named return value, saves (corpus:"PG6 RT Trigger Return", the Cond cells; corpus
//!   corpus:"LT CC Page Leads"/ModifyRecord_AssignsAnotherRecord), and a named return value assigned false vetoes (the False cells).
//!   Both are pinned in the shapes of `probe_cell` and `mod_mode_cell`. The first runs in every other shape under the
//!   assumption page-trigger-answer-starts-yes (corpus PR 3020), except in those of `saves_unlike_bc`.
//! - A named return value that is never assigned saves.
//!
//! The same rule holds for a page extension's trigger. Entry points: `own_record_trigger_answer` (from
//! `page_trigger_answer`; `PageClients::own_end` notes how the trigger ended) and `note_ext_trigger_answer`. A named No
//! outside the pinned cells is refused for the page. An extension without an `exit(value)` is refused only when the No
//! follows a read of the preset, and not read otherwise.

use super::pinned_shape::{PinnedCode, TestCall, code_stmts, rec_text_log_call, text_log_routine, without_pos};
use super::*;
use crate::state::RoutineEnd;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The probe's cards (corpus:page:"PG6 RT Cond Card" "PG6 RT Cond Card", corpus:page:"PG6 RT False Card" "PG6 RT False Card"): the three record triggers,
/// fields of Rec in a group, no action, plain properties; the table logs in OnInsert and OnModify (:34, :41).
const CODE: PinnedCode = PinnedCode {
    triggers: &["oninsertrecord", "onmodifyrecord", "ondeleterecord"],
    control_triggers: &[],
    properties: &[],
    action_props: None,
    part_props: None,
    table_triggers: &["oninsert", "onmodify"],
    action_groups: false,
};

impl Session {
    /// Before the modify triggers run: has code changed the stored row since the page read it (xRec)?
    pub(super) fn note_row_changed_before_modify(&mut self, st: &St, rec: &Rec) -> Result<(), Signal> {
        let read = self.page_xrec_fields(st);
        let stored = self.stored_row(rec)?;
        self.pages.row_changed_before_modify = stored.is_some_and(|s| !Self::same_values(&s, &read));
        Ok(())
    }

    /// The shapes where a Yes from a trigger whose exit(value) did not run ends another way than in BC, which raises an
    /// error: a row changed by code since the page read it, an earlier call that raised on the page (a SetValue BC
    /// accepts), and an OnInsertRecord that stored the row itself (BC raises its duplicate as a TestValidation error). The
    /// last one holds for that row's later modify too, where BC never arrives.
    /// corpus PR 3020, measured on a 28 series container; the SetValue case by a standalone probe only.
    fn saves_unlike_bc(&mut self, st: &St, name: &str) -> Result<bool, Signal> {
        let earlier_raised = st
            .borrow()
            .tree_calls
            .split_last()
            .is_some_and(|(_, e)| e.iter().any(|c| c.failed));
        if earlier_raised {
            return Ok(true);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        if name != "oninsertrecord" {
            let stored_before = st.borrow().stored_before_insert.iter().any(|k| Self::same_key(k, &key));
            return Ok(stored_before || self.pages.row_changed_before_modify);
        }
        let stored = self.stored_row(&rec)?.is_some();
        if stored {
            st.borrow_mut().stored_before_insert.push(key);
        }
        Ok(stored)
    }

    /// The answer of the page's own trigger `name` (`routine`), which returned `v`; `None` lets the row be saved. The page's
    /// own call noted in `PageClients::own_end` how it ended.
    pub(super) fn own_record_trigger_answer(
        &mut self,
        st: &St,
        name: &str,
        routine: Option<usize>,
        v: Option<Value>,
    ) -> Result<Option<bool>, Signal> {
        let (Some(r), Some(Value::Boolean(b))) = (routine, v) else {
            return Ok(None);
        };
        if self.pages.own_end == RoutineEnd::Value {
            return Ok(Some(b));
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let routine = &engine.program.objects[object].routines[r];
        let Some(local) = routine.ret_local else {
            if !super::has_value_exit(&routine.body) {
                return Ok(None);
            }
            // corpus:"PG6 RT Trigger Return"/Cond_Insert_OpenNewSetValueClose, corpus:"PG6 RT Trigger Return"/Cond_Insert_OpenNewSetValueNext _Next, corpus:"PG6 RT Trigger Return"/Cond_Modify_SetValueNext,
            // corpus:"PG6 RT Trigger Return"/Cond_Modify_SetValueClose _Close: `if Blocked then exit(false);` with Blocked false saves.
            // corpus:"LT CC Page Leads"/ModifyRecord_AssignsAnotherRecord agrees: its `case` runs no exit and sets Rec to
            // row 2, and the save leaves both rows as they were (`row1` a, `row2` b).
            if !self.probe_cell(st, name, ProbeForm::Cond)? && !self.mod_mode_cell(st, name)? {
                if self.saves_unlike_bc(st, name)? {
                    return unsupported(format!(
                        "the page's {name} trigger ended without running its exit(value) (measured only for the probe's Card)"
                    ));
                }
                assume(Assumption::PageTriggerAnswerStartsYes);
            }
            return Ok(None);
        };
        // A named return value answers with the value it ends with, also next to an `exit(value)` that did not run.
        // The preset it ends with is refused where the unnamed Yes is.
        let unlike_bc = b && self.pages.own_end == RoutineEnd::Preset && self.saves_unlike_bc(st, name)?;
        if !unlike_bc && (b || !assigned_by_code(&routine.body, local)) {
            return Ok(None);
        }
        // corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueClose, corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueNext _Next, corpus:"PG6 RT Trigger Return"/False_Modify_SetValueNext,
        // corpus:"PG6 RT Trigger Return"/False_Modify_SetValueClose _Close: `Ok := false;` vetoes.
        if !unlike_bc && self.probe_cell(st, name, ProbeForm::False)? {
            self.pages.named_false_insert = name == "oninsertrecord";
            return Ok(Some(false));
        }
        refuse_named_no(name)
    }

    /// Whether the page, its code, its open and the test's calls are those of a cell of the probe:
    /// - a top-level Card over a stored table, without parts, with the probe's code (`CODE`), opened by the test, not modal;
    /// - the page has no routine beside its three record triggers, and each one has the body `form` (:72-90 the Cond card,
    ///   :117-135 the False card), so the trigger that runs earlier in the cell (OnInsertRecord before OnModifyRecord on
    ///   OpenNew) has it too;
    /// - OnInsertRecord on OpenNew after the calls `SetValue` of the key field, then `SetValue` of a field outside the key
    ///   (:258-261: the second SetValue inserts);
    /// - OnModifyRecord on OpenNew after those two calls and `Next` or `Close` (:283-287, :259-262), or on OpenEdit after
    ///   `GoToKey`, `SetValue` of a field outside the key and `Next` or `Close` (:308-312, :333-336);
    /// - at a `Next`, a row follows Rec's key in the view, so the Next moves as the measured ones do;
    /// - every call before the one that saves ended as the measured ones do (`test_calls_all_succeeded`): the GoToKey found
    ///   its row (:308, :333, :404, :428 call it as a statement for R1), no SetValue raised, and test code wrote nothing to the
    ///   store between two calls.
    fn probe_cell(&mut self, st: &St, name: &str, form: ProbeForm) -> Result<bool, Signal> {
        let mode = st.borrow().mode;
        if !self.top_card_of_test(st) {
            return Ok(false);
        }
        if !self.page_code_is(st, &CODE)? {
            return Ok(false);
        }
        let bodies = {
            let engine = self.engine();
            let program = &engine.program;
            let object = st.borrow().object as usize;
            let triggers = &page_of(&engine, st).triggers;
            let object_code = &program.objects[object];
            object_code.written_routines().count() == triggers.len()
                && object_code
                    .written_routines()
                    .all(|r| r.is_trigger && r.field.is_none())
                && triggers
                    .iter()
                    .all(|(_, r)| probe_form(program, object, *r) == Some(form))
        };
        if !bodies {
            return Ok(false);
        }
        let Some(calls) = Self::test_calls_all_succeeded(st) else {
            return Ok(false);
        };
        let key = |c: &TestCall| matches!(c, TestCall::Write(i) if !self.control_outside_key(st, *i));
        let other = |c: &TestCall| matches!(c, TestCall::Write(i) if self.control_outside_key(st, *i));
        // The call that saves the row, `None` for the SetValue that inserts.
        let save = match (name, mode, calls.as_slice()) {
            ("oninsertrecord", PageMode::New, [a, b]) if key(a) && other(b) => None,
            ("onmodifyrecord", PageMode::New, [a, b, TestCall::Page(m)]) if key(a) && other(b) => Some(*m),
            ("onmodifyrecord", PageMode::Edit, [TestCall::Page(PageMethod::GoToKey), b, TestCall::Page(m)])
                if other(b) =>
            {
                Some(*m)
            }
            _ => return Ok(false),
        };
        Ok(match save {
            None | Some(PageMethod::Close) => true,
            // The measured Next moves: a row follows Rec's key in the view (:276 from N1 to R1, :301 from R1 to R2; :373, :397
            // the same on the False card).
            Some(PageMethod::Next) => {
                let rec = self.page_rec(st);
                self.neighbor_row(&rec, 1)?.is_some()
            }
            Some(_) => false,
        })
    }
}

impl Session {
    /// Whether the page is corpus:page:"LT CC Mod Mode" "LT CC Mod Mode" (a Card over a stored table, OnModifyRecord its
    /// only trigger, fields of Rec, no table code), at the top level, opened by the test with OpenEdit, after the calls
    /// `GoToKey`, `SetValue` of a field outside the key and `Close` (corpus:"LT CC Page Leads"/ModifyWithMode), the first two ended as measured
    /// (`test_calls_all_succeeded`: the GoToKey found its row, the SetValue did not raise), and the trigger ran its branch
    /// that sets Rec to another stored row (`assign_branch_ran`), the one run corpus:"LT CC Page Leads"/ModifyRecord_AssignsAnotherRecord measures.
    fn mod_mode_cell(&mut self, st: &St, name: &str) -> Result<bool, Signal> {
        const MOD_MODE: PinnedCode = PinnedCode {
            triggers: &["onmodifyrecord"],
            control_triggers: &[],
            properties: &[],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        if name != "onmodifyrecord" || st.borrow().mode != PageMode::Edit || !self.top_card_of_test(st) {
            return Ok(false);
        }
        if !self.page_code_is(st, &MOD_MODE)? || !self.mod_mode_body(st) {
            return Ok(false);
        }
        let calls = match Self::test_calls_all_succeeded(st).as_deref() {
            Some(
                [
                    TestCall::Page(PageMethod::GoToKey),
                    TestCall::Write(i),
                    TestCall::Page(PageMethod::Close),
                ],
            ) => self.control_outside_key(st, *i),
            _ => false,
        };
        Ok(calls && self.assign_branch_ran(st)?)
    }

    /// The branch `Other.Get(..); Rec := Other;` of the fixture's `case` ran (corpus:page:"LT CC Mod Mode"/OnModifyRecord; the two other branches run
    /// an exit, and with no branch run Rec stays the edited row): Rec has another primary key than xRec, the row the page read
    /// at the GoToKey (the cell requires that the GoToKey found its row), and Rec is the stored row of its own key.
    fn assign_branch_ran(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let read = self.table(&rec)?.primary_key(&self.page_xrec_fields(st));
        if Self::same_key(&key, &read) {
            return Ok(false);
        }
        let stored = self.stored_row(&rec)?;
        Ok(stored.is_some_and(|row| Self::same_values(&row, &rec.borrow().fields)))
    }

    /// The page has no routine beside its OnModifyRecord, whose body is the fixture's (corpus:page:"LT CC Mod Mode"/OnModifyRecord).
    fn mod_mode_body(&self, st: &St) -> bool {
        let engine = self.engine();
        let program = &engine.program;
        let object = st.borrow().object as usize;
        let routines = program.objects[object].written_routines().count();
        let [(_, r)] = page_of(&engine, st).triggers.as_slice() else {
            return false;
        };
        routines == 1 && mod_mode_form(program, object, *r)
    }

    /// Notes what a page extension's trigger `(object, routine)`, the call that just returned, answered with `v`
    /// (`PageClients::ext_answers`): the rule of the page's own trigger (corpus PR 3020). Where that rule refuses an unnamed
    /// exit not run (`saves_unlike_bc`), an extension keeps the default value it returned, a veto.
    pub(super) fn note_ext_trigger_answer(
        &mut self,
        st: &St,
        name: &str,
        (object, routine): (usize, usize),
        v: Value,
    ) -> Result<(), Signal> {
        let Value::Boolean(b) = v else {
            return Ok(());
        };
        let engine = self.engine();
        let routine = &engine.program.objects[object].routines[routine];
        let end = self.routine_end;
        if !super::has_value_exit(&routine.body) {
            // Not read, as on main, except a No that follows a read of the preset: BC vetoes it (corpus PR 3020, cells
            // Modify_NamedNegatedInExtension_Vetoes and Insert_NamedNegatedInExtension_Vetoes).
            if !b && end == RoutineEnd::ReadThenAssigned {
                return refuse_named_no(name);
            }
            return Ok(());
        }
        let by_default = match routine.ret_local {
            Some(_) if b => end == RoutineEnd::Preset,
            // Never named in the body. A body that reads it starts with an assignment of the preset.
            Some(l) => !assigns(&routine.body, l),
            None => true,
        };
        if end == RoutineEnd::Value || !by_default || !matches!(name, "oninsertrecord" | "onmodifyrecord") {
            self.pages.ext_answers.push(b);
        } else if self.saves_unlike_bc(st, name)? {
            self.pages.ext_answers.push(false);
        } else {
            assume(Assumption::PageTriggerAnswerStartsYes);
            self.pages.silent_ext_default |= name == "oninsertrecord";
        }
        Ok(())
    }

    /// Runs the insert a write makes; the insert trigger's answer can depend on that route.
    pub(super) fn insert_draft_by_write(&mut self, st: &St) -> Result<(), Signal> {
        self.pages.insert_by_write = true;
        let inserted = self.insert_draft(st);
        self.pages.insert_by_write = false;
        inserted
    }

    /// The page's own unnamed No beside an extension trigger that states nothing, off a list: main refused the extension's
    /// default veto, and that stays unless the runner's silent veto is BC's. It is for a key-only entry that a Card over a
    /// stored table leaves by Close (corpus PR 3020, standalone run, cell `exitfalse+none:N k1 C`). A write raises an error
    /// in BC that nothing here serves (cell `exitfalse+none:N k1 nb`).
    pub(super) fn own_no_keeps_mains_ext_veto(&self, st: &St) -> bool {
        self.pages.silent_ext_default
            && !self.pages.named_false_insert
            && (!self.is_list(st) || st.borrow().host.is_some())
            && (self.pages.insert_by_write
                || self.page_property_true(st, "DelayedInsert")
                || !self.top_card_of_test(st))
    }

    /// A Card over a stored table at the top level, without parts, opened by the test, not modal, not a lookup.
    fn top_card_of_test(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.open && s.opened_by_test && !s.modal && !s.lookup && s.host.is_none() && s.parts.is_empty()
        };
        shape && self.is_card(st) && self.has_source(st) && !self.page_rec(st).borrow().temporary
    }
}

/// A record trigger's named No outside the pinned cells.
fn refuse_named_no<T>(name: &str) -> Result<T, Signal> {
    unsupported(format!(
        "the page's {name} trigger ended with its named return value set to false (measured only for the probe's Card)"
    ))
}

/// The body forms of the probe's record triggers.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum ProbeForm {
    /// corpus:page:"PG6 RT Cond Card"/OnInsertRecord, corpus:page:"PG6 RT Cond Card"/OnModifyRecord, corpus:page:"PG6 RT Cond Card"/OnDeleteRecord: `Log.Add(..); if Blocked then exit(false);`, no named return value.
    Cond,
    /// corpus:page:"PG6 RT False Card"/OnInsertRecord, corpus:page:"PG6 RT False Card"/OnModifyRecord, corpus:page:"PG6 RT False Card"/OnDeleteRecord: `Log.Add(..); Ok := false;`, `Ok` the named return value.
    False,
}

/// The form of routine `r` of page `object`: one log call (`rec_text_log_call`), then the last statement of the form; `None`
/// for every other body.
fn probe_form(program: &ir::Program, object: usize, r: usize) -> Option<ProbeForm> {
    let routine = &program.objects[object].routines[r];
    let stmts = code_stmts(program, object, r);
    let [ir::Stmt::Expr(call), last] = stmts.as_slice() else {
        return None;
    };
    if !rec_text_log_call(program, object, call) {
        return None;
    }
    let false_const = |e: &ir::Expr| matches!(e, ir::Expr::Const(ir::Const::Boolean(false)));
    match (last, routine.ret_local) {
        (ir::Stmt::If(cond, then, otherwise), None) => {
            let flag = matches!(cond, ir::Expr::Load(ir::Place::Global(g))
                if program.objects[object].globals.get(*g).is_some_and(|s| s.ty == RtType::Boolean));
            let exit_false = matches!(without_pos(then).as_slice(), [ir::Stmt::Exit(Some(e))] if false_const(e));
            (flag && exit_false && otherwise.is_empty()).then_some(ProbeForm::Cond)
        }
        (ir::Stmt::Assign(ir::Place::Local(l), e), Some(local)) => {
            (*l == local && false_const(e)).then_some(ProbeForm::False)
        }
        _ => None,
    }
}

/// Routine `r` of page `object` has the body of corpus:page:"LT CC Mod Mode"/OnModifyRecord, with `Log` a local codeunit and `Other` a local record,
/// the only locals:
/// - `Log.Add(<text>)`: a procedure that only appends text (`text_log_routine`, corpus:"LT CC Log"/Add), the text built with `+`
///   of constants, fields of Rec and `Format(Log.GetMode())` (corpus:"LT CC Page Leads"/QueryClose_NoExit_PageExtension_RunModalOk);
/// - `case Log.GetMode() of`, the procedure the exit of one global (corpus:"LT CC Log"/GetMode), without `else`, with exactly the
///   branches `1: exit(false);`, `2: begin Other.Get(<constant>); Rec := Other; end;` and `3: exit(true);` (corpus:"LT CC Page Leads"/QueryClose_NoExit_PageExtension_RunModalOk).
fn mod_mode_form(program: &ir::Program, object: usize, r: usize) -> bool {
    use al_builtins::builtin_id::ids;
    let o = &program.objects[object];
    let locals = &o.routines[r].locals;
    let Some(rec) = o.rec_slot else {
        return false;
    };
    let stmts = code_stmts(program, object, r);
    let [
        ir::Stmt::Expr(ir::Expr::Call {
            object: log_object,
            routine: add,
            instance: Some(log),
            args,
            try_call: false,
        }),
        ir::Stmt::Case {
            scrutinee,
            branches,
            otherwise,
        },
    ] = stmts.as_slice()
    else {
        return false;
    };
    // `Log.GetMode()` on the same local codeunit as the first call.
    let mode_of_log = matches!(scrutinee, ir::Expr::Call { object: c, routine: get, instance: Some(inst), args, try_call: false }
        if c == log_object && inst == log && args.is_empty() && exits_one_global(program, *c, *get));
    let local_log = matches!(&**log, ir::Expr::Load(ir::Place::Local(l))
        if locals.get(*l).is_some_and(|s| matches!(s.ty, RtType::Codeunit(_))));
    fn text(rec: usize, mode: &ir::Expr, e: &ir::Expr) -> bool {
        match e.unconverted() {
            ir::Expr::Const(ir::Const::Text(_)) => true,
            ir::Expr::Load(ir::Place::Field(base, _)) => matches!(**base, ir::Place::Global(g) if g == rec),
            ir::Expr::Binary(ir::BinOp::Add, a, b) => text(rec, mode, a) && text(rec, mode, b),
            ir::Expr::Builtin {
                id,
                receiver: None,
                args,
                ..
            } => {
                id.written_base() == ids::SYSTEM_FORMAT_1 && matches!(args.as_slice(), [ir::Arg::Value(v)] if v == mode)
            }
            _ => false,
        }
    }
    let log_call = text_log_routine(program, *log_object, *add)
        && matches!(args.as_slice(), [ir::Arg::Value(v)] if text(rec, scrutinee, v));
    let selects = |set: &[ir::SetElem], n: i32| matches!(set, [ir::SetElem::One(ir::Expr::Const(ir::Const::Integer(i)))] if *i == n);
    let exits = |body: &[ir::Stmt], value: bool| {
        matches!(without_pos(body).as_slice(), [ir::Stmt::Exit(Some(e))]
            if matches!(e.unconverted(), ir::Expr::Const(ir::Const::Boolean(b)) if *b == value))
    };
    // `Other.Get(<constant>); Rec := Other;` with `Other` a local record.
    let assigns_other = |body: &[ir::Stmt]| match without_pos(body).as_slice() {
        [
            ir::Stmt::Expr(ir::Expr::Builtin {
                id,
                receiver: Some(receiver),
                args,
                ..
            }),
            ir::Stmt::Assign(ir::Place::Global(g), ir::Expr::Convert(_, from)),
        ] => {
            let ir::Arg::Ref(ir::Place::Local(other)) = &**receiver else {
                return false;
            };
            *id == ids::RECORD_GET_1
                && matches!(args.as_slice(), [ir::Arg::Value(ir::Expr::Const(_))])
                && locals.get(*other).is_some_and(|s| matches!(s.ty, RtType::Record(..)))
                && *g == rec
                && matches!(&**from, ir::Expr::Load(ir::Place::Local(l)) if l == other)
        }
        _ => false,
    };
    let the_branches = matches!(branches.as_slice(), [(one, a), (two, b), (three, c)]
        if selects(one, 1) && exits(a, false) && selects(two, 2) && assigns_other(b) && selects(three, 3) && exits(c, true));
    locals.len() == 2 && local_log && log_call && mode_of_log && otherwise.is_empty() && the_branches
}

/// Routine `routine` of codeunit `callee` is `exit(<global>)` without parameters and locals (corpus:"LT CC Log"/GetMode).
fn exits_one_global(program: &ir::Program, callee: usize, routine: usize) -> bool {
    let o = &program.objects[callee];
    o.kind == ir::ObjKind::Codeunit
        && o.routines
            .get(routine)
            .is_some_and(|r| !r.is_trigger && r.locals.is_empty())
        && matches!(code_stmts(program, callee, routine).as_slice(), [ir::Stmt::Exit(Some(e))]
            if matches!(e, ir::Expr::Load(ir::Place::Global(g)) if o.globals.get(*g).is_some()))
}

/// Whether the AL code of a trigger assigns local `local`: the preset the lowering puts in front of the body does not count.
fn assigned_by_code(body: &[ir::Stmt], local: usize) -> bool {
    match body {
        // The stored preset (al-sema lower/trigger_answer.rs): an assignment alone in an `if true`.
        [
            ir::Stmt::If(ir::Expr::Const(ir::Const::Boolean(true)), then, _),
            code @ ..,
        ] if matches!(then.as_slice(), [ir::Stmt::Assign(..)]) => assigns(code, local),
        code => assigns(code, local),
    }
}

/// Whether a statement of `body`, at any depth, assigns local `local`.
fn assigns(body: &[ir::Stmt], local: usize) -> bool {
    use ir::Stmt;
    body.iter().any(|s| match s {
        Stmt::Assign(ir::Place::Local(l), _) => *l == local,
        Stmt::If(_, a, b) => assigns(a, local) || assigns(b, local),
        Stmt::While(_, b) | Stmt::Repeat(b, _) | Stmt::AssertError(b) => assigns(b, local),
        Stmt::For { body, .. } | Stmt::Foreach { body, .. } => assigns(body, local),
        Stmt::Case {
            branches, otherwise, ..
        } => branches.iter().any(|(_, b)| assigns(b, local)) || assigns(otherwise, local),
        _ => false,
    })
}

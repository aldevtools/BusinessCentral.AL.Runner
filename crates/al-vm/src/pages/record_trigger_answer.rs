//! What the client reads from the Boolean OnInsertRecord and OnModifyRecord of a page and its extensions (al-runner
//! issues 7628, 12341), and where a No or a changed row ends.
//!
//! The return value starts as Yes and is read when the trigger ends (`starts_yes`; OnQueryClosePage too):
//! - An `exit(value)` that ran is the answer (corpus:"TRT Tests"/OnInsertRecord_ReturningFalse_SuppressesTheInsert,
//!   corpus:"LT OnInsertRecord False"); `Session::exited_with_value` notes it in `PageClients::own_exited`.
//! - Without one, the answer is the value left in the return value: Yes after no exit, a bare `exit;` or an `exit(value)`
//!   that did not run, No when a named value was left false (corpus:"PG6 RT Trigger Return", the Cond and False cells;
//!   corpus-pr3020:"PTA Trigger Rule Tests"/ModifyClearOnPage).
//! - The pinned cells (`probe_cell`, `mod_mode_cell`) stay clean; every other shape served from the preset is flagged
//!   (assumption `page-trigger-answer-starts-yes`).
//!
//! What keeps the earlier answer:
//! - Every save outside the measured pages, opens and keys (`measured_save.rs`), and a row that changed before
//!   OnModifyRecord, except `test_changed_row_cell`: a refusal, or the extension's veto.
//! - A No of the page's own `exit(value)` alone: the silent veto (`only_own_exit`).
//!
//! Where another No ends: `vetoed_insert.rs` (the insert a write makes) and `refuse_unmeasured_veto` (the other calls).
//! Where a changed row raises BC's not-up-to-date at a Close: `version_held_at_close` and `written_by_trigger`.
//!
//! Entry points: `own_record_trigger_answer` and `note_ext_trigger_answer` (from `page_trigger_answer`), the veto and
//! version functions (from `insert_draft` and the draft's save).

use super::pinned_shape::{PinnedCode, TestCall, code_stmts, rec_text_log_call, text_log_routine, without_pos};
use super::tree_gap::TreeGap;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// Whether routine `r` is one of the page triggers whose Boolean return value starts as Yes.
pub(crate) fn starts_yes(r: &ir::Routine) -> bool {
    r.is_trigger
        && r.ret == Some(RtType::Boolean)
        && ["OnInsertRecord", "OnModifyRecord", "OnQueryClosePage"]
            .iter()
            .any(|n| r.name.eq_ignore_ascii_case(n))
}

/// Gives the named return value of such a trigger its Yes. A record trigger of an unmeasured save keeps the default No: its
/// hidden `__given` is set instead, so that no mark of the preset runs (al-sema lower/trigger_answer.rs).
pub(crate) fn preset_trigger_answer(r: &ir::Routine, unmeasured_save: bool, locals: &mut [Value]) {
    let Some(ret) = r.ret_local.filter(|_| starts_yes(r)) else {
        return;
    };
    let slot = if unmeasured_save && !r.name.eq_ignore_ascii_case("OnQueryClosePage") {
        r.locals.iter().position(|s| s.name == "__given")
    } else {
        Some(ret)
    };
    if let Some(slot) = slot {
        locals[slot] = Value::Boolean(true);
    }
}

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
    /// `Op::Assume`: the body ran the assumption `a`, and the running page trigger notes when that is its preset Yes.
    pub(crate) fn assume_in_body(&mut self, a: Assumption) {
        self.pages.preset_ran |= a == Assumption::PageTriggerAnswerStartsYes;
        assume(a);
    }

    /// The answer of the page's own trigger `name` (`routine`), which returned `v`; `None` lets the row be saved. The page's
    /// own call noted in `PageClients::own_exited` whether an `exit(value)` ran.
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
        if self.pages.own_exited {
            return Ok(Some(b));
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let routine = &engine.program.objects[object].routines[r];
        if routine.ret_local.is_none() {
            if !super::has_value_exit(&routine.body) {
                return Ok(None);
            }
            // corpus:"PG6 RT Trigger Return"/Cond_Insert_OpenNewSetValueClose, corpus:"PG6 RT Trigger Return"/Cond_Insert_OpenNewSetValueNext _Next, corpus:"PG6 RT Trigger Return"/Cond_Modify_SetValueNext,
            // corpus:"PG6 RT Trigger Return"/Cond_Modify_SetValueClose _Close: `if Blocked then exit(false);` with Blocked false saves.
            // corpus:"LT CC Page Leads"/ModifyRecord_AssignsAnotherRecord agrees: its `case` runs no exit and sets Rec to
            // row 2, and the save leaves both rows as they were (`row1` a, `row2` b).
            if !self.probe_cell(st, name, ProbeForm::Cond)? && !self.mod_mode_cell(st, name)? {
                if self.pages.unmeasured_save || self.pages.unmeasured_answers.yes {
                    return unsupported(format!(
                        "the page's {name} trigger ended without running its exit(value) (measured only for the probe's Card)"
                    ));
                }
                self.pages.preset_ran = true;
                assume(Assumption::PageTriggerAnswerStartsYes);
            }
            return Ok(None);
        }
        // A named return value answers with the value it ends with (al-sema lower/trigger_answer.rs marks a Yes that is the
        // preset). An unmeasured save starts it as No, where only a value some `:=` can give is read, as before.
        let answers = self.pages.unmeasured_answers;
        let unmeasured = match b {
            true => self.pages.preset_ran && answers.yes,
            false => answers.no,
        };
        if unmeasured && assigns(routine) {
            return refuse_named_no(name);
        }
        if b || (self.pages.unmeasured_save || answers.no) && !assigns(routine) {
            return Ok(None);
        }
        // corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueClose, corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueNext _Next, corpus:"PG6 RT Trigger Return"/False_Modify_SetValueNext,
        // corpus:"PG6 RT Trigger Return"/False_Modify_SetValueClose _Close: `Ok := false;` vetoes.
        if !self.probe_cell(st, name, ProbeForm::False)? {
            if self.pages.unmeasured_save {
                return refuse_named_no(name);
            }
            self.pages.preset_ran = true;
            assume(Assumption::PageTriggerAnswerStartsYes);
        }
        Ok(Some(false))
    }

    /// Notes what a page extension's trigger `(object, routine)`, the call that just returned, answered with `v`. Main did
    /// not read an extension without an `exit(value)`, and took one whose exit did not run as a veto (corpus PR 3020).
    pub(super) fn note_ext_trigger_answer(&mut self, name: &str, (object, routine): (usize, usize), v: Value) {
        let Value::Boolean(b) = v else { return };
        let engine = self.engine();
        let routine = &engine.program.objects[object].routines[routine];
        let states = super::has_value_exit(&routine.body);
        if matches!(name, "oninsertrecord" | "onmodifyrecord") {
            let preset = states && !self.exited_with_value && routine.ret_local.is_none();
            let answers = self.pages.unmeasured_answers;
            if self.pages.unmeasured_save || preset && answers.yes || !b && answers.no {
                // Main's answer: an exit that did not run is a veto, and a trigger without one is not read.
                if states {
                    self.pages.ext_answers.push(b && !preset);
                }
                return;
            }
            self.pages.ext_preset |= preset;
            if preset || (!states && !b) {
                self.pages.preset_ran = true;
                assume(Assumption::PageTriggerAnswerStartsYes);
            } else if !states {
                return;
            }
        } else if !states {
            return;
        }
        self.pages.ext_answers.push(b);
    }

    /// The No that just vetoed the insert of `st` is the pinned one: the page's own named return value, in the cell of
    /// corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueClose, whose SetValue raises the filtered-view error.
    pub(super) fn insert_veto_pinned(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(!self.pages.own_exited
            && !self.pages.ext_vetoed
            && self.probe_cell(st, "oninsertrecord", ProbeForm::False)?)
    }

    /// The No that just vetoed the insert of the list `st` is the pinned one of an extension: every trigger ended with an
    /// `exit(value)`, after `New()` on the page opened with OpenEdit, a SetValue of the key and one outside it
    /// (corpus:"LT UE Trigger Tests"/NewRow_FirstExtensionAnswersFalse).
    pub(super) fn ext_insert_veto_pinned(&self, st: &St) -> bool {
        let Some(calls) = Self::test_calls_all_succeeded(st) else {
            return false;
        };
        self.pages.own_exited
            && self.pages.ext_vetoed
            && !self.pages.ext_preset
            && matches!(calls.as_slice(), [TestCall::Page(PageMethod::New), TestCall::Write(k), TestCall::Write(f)]
                if !self.control_outside_key(st, *k) && self.control_outside_key(st, *f))
    }

    /// The No is that of the page's own `exit(value)` alone, the one veto that always ran: it keeps its silent end.
    pub(super) fn only_own_exit(&self) -> bool {
        self.pages.own_exited && !self.pages.ext_vetoed && !self.pages.ext_preset
    }

    /// A No that vetoed the insert a write outside the key makes, on a page `hold_vetoed_insert` did not hold. The page's
    /// own `exit(value)` keeps the silent veto it always had, and so does a row the trigger stored itself.
    pub(super) fn refuse_unmeasured_write_veto(&mut self, rec: &Rec) -> Result<(), Signal> {
        if self.only_own_exit() || self.stored_row(rec)?.is_some() {
            return Ok(());
        }
        unsupported("OnInsertRecord vetoed the insert of a SetValue on a page not opened with OpenNew (not pinned)")
    }

    /// A No that vetoed the insert at a call other than a write: BC and the runner agree at Close, at New and at a built-in
    /// action as OK (corpus PR 3020). At an action of the page and at a move they end differently on some page types, so
    /// a No the runner did not know before (all but the page's own `exit(value)`) is refused there.
    pub(super) fn refuse_unmeasured_veto(&mut self, st: &St) -> Result<(), Signal> {
        if self.only_own_exit() {
            return Ok(());
        }
        let root = Self::root_page(st);
        // BC inserts before an action runs, the runner after it: the answer comes too late.
        let acted = root
            .borrow()
            .tree_calls
            .iter()
            .any(|c| c.call == TestCall::Other(PageMethod::Invoke) && c.control.is_some());
        let served = !acted
            && matches!(
                root.borrow().tree_calls.last().map(|c| (c.call, c.control)),
                Some(
                    (TestCall::Page(PageMethod::Close | PageMethod::New), _)
                        | (TestCall::Other(PageMethod::Invoke), None)
                )
            );
        if served {
            return Ok(());
        }
        unsupported(
            "OnInsertRecord vetoed the insert at a call other than Close, New or a built-in action (not pinned)",
        )
    }

    /// The version of the stored row that `rec` holds, when the page's own save at a TestPage.Close on a top-level Card opened
    /// with OpenEdit is measured (corpus PR 3020); `None` keeps the save as it is.
    pub(super) fn version_held_at_close(&mut self, st: &St, rec: &Rec) -> Result<Option<i64>, Signal> {
        if !self.top_card_of_test(st) || st.borrow().mode != PageMode::Edit {
            return Ok(None);
        }
        let closes = matches!(
            st.borrow().tree_calls.last().map(|c| c.call),
            Some(TestCall::Page(PageMethod::Close))
        );
        if !closes || rec.borrow().temporary {
            return Ok(None);
        }
        let t = self.table(rec)?;
        let held = crate::stale_rename::row_version(&t, &rec.borrow().fields);
        if !self.row_is_stale(rec)? || self.test_changed_row_cell(st)? {
            return Ok(held);
        }
        Ok(None)
    }

    /// Whether `rec` has a stored row with another version than the one it holds.
    fn row_is_stale(&mut self, rec: &Rec) -> Result<bool, Signal> {
        if rec.borrow().temporary {
            return Ok(false);
        }
        let t = self.table(rec)?;
        let held = crate::stale_rename::row_version(&t, &rec.borrow().fields);
        let stored = self
            .stored_row(rec)?
            .and_then(|s| crate::stale_rename::row_version(&t, &s));
        Ok(matches!((held, stored), (Some(held), Some(stored)) if held != stored))
    }

    /// Whether the row went stale before the page's own OnModifyRecord in a way nobody measured: the answers that rest on
    /// the preset Yes then end as on main (a refusal, or the extension's veto).
    pub(super) fn unmeasured_stale_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        Ok(self.row_is_stale(&rec)? && !self.test_changed_row_cell(st)?)
    }

    /// corpus PR 3020 `CondStoredRowChangedEdit`: the Cond card opened with OpenEdit, after `GoToKey`, one `Modify(false)`
    /// of a row of its table by test code, `SetValue` of a field outside the key and `Close`.
    fn test_changed_row_cell(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.top_card_of_test(st) || st.borrow().mode != PageMode::Edit || !self.page_code_is(st, &CODE)? {
            return Ok(false);
        }
        if !self.probe_bodies(st, ProbeForm::Cond) {
            return Ok(false);
        }
        let s = st.borrow();
        let [goto, write, close] = s.tree_calls.as_slice() else {
            return Ok(false);
        };
        let ended = |c: &crate::pages::pinned_shape::TreeCall| !c.no && !c.failed;
        Ok(s.tree_gap == (TreeGap::OneModify { after: 1 })
            && goto.call == TestCall::Page(PageMethod::GoToKey)
            && matches!(write.call, TestCall::Write(i) if self.control_outside_key(st, i))
            && close.call == TestCall::Page(PageMethod::Close)
            && ended(goto)
            && ended(write))
    }

    /// The page has no routine beside its three record triggers, and each one has the body `form`.
    fn probe_bodies(&self, st: &St, form: ProbeForm) -> bool {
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
    }

    /// Whether OnModifyRecord code wrote the row through another record variable: `rec` still holds version `held`, the
    /// stored row has a newer one. BC runs the table's OnModify, then the write raises the stale-write error.
    pub(super) fn written_by_trigger(&mut self, rec: &Rec, held: Option<i64>) -> Result<bool, Signal> {
        let Some(held) = held else { return Ok(false) };
        let t = self.table(rec)?;
        if crate::stale_rename::row_version(&t, &rec.borrow().fields) != Some(held) {
            return Ok(false);
        }
        let stored = self.stored_row(rec)?;
        Ok(stored
            .and_then(|s| crate::stale_rename::row_version(&t, &s))
            .is_some_and(|v| v != held))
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
        if !self.probe_bodies(st, form) {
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

    /// A Card over a stored table at the top level, without parts, opened by the test, not modal, not a lookup.
    fn top_card_of_test(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.open && s.opened_by_test && !s.modal && !s.lookup && s.host.is_none() && s.parts.is_empty()
        };
        shape && self.is_card(st) && self.has_source(st) && !self.page_rec(st).borrow().temporary
    }
}

/// Main's refusal of a named return value that ends as No in a save no cell measures.
fn refuse_named_no<T>(name: &str) -> Result<T, Signal> {
    unsupported(format!(
        "the page's {name} trigger ended with its named return value set to false (measured only for the probe's Card)"
    ))
}

/// Whether `routine` has a `:=` to its named return value.
fn assigns(routine: &ir::Routine) -> bool {
    let Some(local) = routine.ret_local else { return false };
    let mut assigns = false;
    al_ir::types::stmt_assigns(&routine.body, &mut |p, _| assigns |= *p == ir::Place::Local(local));
    assigns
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

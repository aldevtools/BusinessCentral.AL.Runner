//! What `ClearAll()` does with a report variable of a store it resets ([`Session::report_gets_new_instance`], called by
//! `Session::reset`), and `Clear` of such a store ([`Session::cleared_store_reports`]). A report that does not run gets a
//! new instance for the measured uses and keeps its instance for every other (main's answer); [`measured_use`] names the
//! measured report methods, `reports/excel_sheets.rs` `report_call` records a variable that had any other one.
//!
//! For a report that runs, its [`Stage`] decides: where the report itself is at that moment, never a trigger of another
//! report. The effect waits in [`ClearedRunning`] until the running call ends, and is dropped when the report touches a
//! temporary record of its own before that: such a report keeps main's answer.

use super::*;
use crate::reports::{Flow, TrigKind};
use al_builtins::builtin_id::ids;
use al_builtins::value::RecordState;

/// Whether the call `id` with `args` on a report variable is a use of it the reset is measured after: `SetTableView`,
/// `UseRequestPage(false)` and `Run()` (open corpus pull request 2845, ClearAllReportVarTests.al
/// Single_Rows_SetTableView_NewReport :55, Single_Rows_UseRequestPage_NewReport :61, Single_Rows_Run_NewReport :67). A
/// procedure of the report is no such call, and is measured too (Single_Rows_Procedure_NewReport :49).
pub(crate) fn measured_use(id: al_ir::BuiltinId, args: &[Value]) -> bool {
    match id {
        ids::REPORT_SETTABLEVIEW_1 | ids::REPORT_RUN_1 => true,
        ids::REPORT_USEREQUESTPAGE_1 => matches!(args.first(), Some(Value::Boolean(false))),
        _ => false,
    }
}

/// The handler that has a report while no code of that report runs.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum HandlerOf {
    /// The `[RequestPageHandler]` of its request page, of a run or of RunRequestPage.
    RequestPage,
    /// The `[ReportHandler]` that took its run over.
    Report,
}

/// The reports that run and whose store was cleared (`ReportState::cleared_running`).
#[derive(Default)]
pub(crate) struct ClearedRunning {
    pending: RefCell<Vec<Pending>>,
    /// The reports a handler has now, innermost last, each with the call stack's length before the handler's frame.
    handlers: Vec<(Weak<RefCell<Instance>>, HandlerOf, usize)>,
}

impl ClearedRunning {
    /// Whether the end of a call or the use of a record can matter here.
    #[inline]
    pub(crate) fn any(&self) -> bool {
        !self.pending.borrow().is_empty()
    }
}

/// What happens to a cleared report that runs when the call `serial` ends.
struct Pending {
    report: Weak<RefCell<Instance>>,
    serial: u64,
    /// The call is OnPreDataItem or OnAfterGetRecord: the run fails after it.
    item: bool,
    /// The store and its global that gets a new instance; `None` for `Clear`, which gives the variable a new store.
    global: Option<(Weak<RefCell<Instance>>, usize)>,
    /// The temporary records of the report.
    records: Vec<Weak<RefCell<RecordState>>>,
}

/// Where a report is when the store that holds it is cleared.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Stage {
    /// None of its code runs and no handler has it.
    Idle,
    /// OnPreDataItem or OnAfterGetRecord, the call with this serial: "The record is not open." when it returns.
    Item(u64),
    /// A procedure or the report handler, the call with this serial: the variable is new afterwards.
    GoesOn(u64),
    /// Every other place keeps main's answer: OnInitReport and OnPostReport, where that is the measured one, and the
    /// places not measured or not confirmed.
    Kept,
}

/// Whether a global of type `t` is a report, or an array of reports.
pub(super) fn is_report(program: &al_ir::Program, t: &RtType) -> bool {
    match t {
        RtType::Codeunit(c) => program.objects[*c as usize].kind == al_ir::ObjKind::Report,
        RtType::Array(_, e) => is_report(program, e),
        _ => false,
    }
}

/// The report instances `v` is or holds.
fn reports_of(v: &Value, out: &mut Vec<Rc<RefCell<Instance>>>) {
    match v {
        Value::Codeunit(n) => out.push(n.clone()),
        Value::Array(items) => items.borrow().iter().for_each(|e| reports_of(e, out)),
        _ => {}
    }
}

/// The temporary records `v` is or holds.
fn temporary_records(v: &Value, out: &mut Vec<Weak<RefCell<RecordState>>>) {
    match v {
        Value::Record(r) if r.borrow().temporary => out.push(Rc::downgrade(r)),
        Value::Array(items) => items.borrow().iter().for_each(|e| temporary_records(e, out)),
        _ => {}
    }
}

/// The temporary records the globals of report `n` and of its extensions hold.
fn report_records(n: &Rc<RefCell<Instance>>) -> Vec<Weak<RefCell<RecordState>>> {
    let mut records = Vec::new();
    let inst = n.borrow();
    inst.globals.iter().for_each(|g| temporary_records(g, &mut records));
    for (_, e) in &inst.exts {
        let ext = e.borrow();
        ext.globals.iter().for_each(|g| temporary_records(g, &mut records));
    }
    records
}

impl Session {
    /// Whether `ClearAll()` gives the report global `at` (store, global), which holds `old`, a new instance, like a page
    /// variable: its globals, view, temporary rows and bindings are gone, and a record outside that shared its temporary
    /// table keeps the rows (open corpus pull request 2845, ClearAllReportVarTests.al Single_Rows_Procedure_NewReport :49,
    /// Array_Rows_Procedure_NewReport :152, Single_Rows_Shared_OutsideKeepsRows :252, Single_Rows_Bound_SubscriberGone
    /// :399; ClearAllVariableTests.al ReportUsed :71, ClearAllWalkReportTests.al ArrayProcedure :159). `false` keeps the
    /// instance: a variable that had an unmeasured report method ([`measured_use`]), an array of a store with rows that
    /// another variable holds too (`shared_rows_store`; one report there is measured, TwoGlobals_Procedure_NewReport
    /// :587), and a report that runs: it goes on with its instance (CTRVRunning Method Tests
    /// Single_Rows_Running_OldInstanceGoesOn :496), and the variable gets the new one when the call ends.
    pub(super) fn report_gets_new_instance(
        &mut self,
        old: &Value,
        shared_rows_store: bool,
        at: (&Rc<RefCell<Instance>>, usize),
    ) -> bool {
        if shared_rows_store && matches!(old, Value::Array(_)) {
            return false;
        }
        let mut reports = Vec::new();
        reports_of(old, &mut reports);
        if reports.iter().any(|n| self.had_unmeasured_use(n)) {
            return false;
        }
        if let Value::Codeunit(n) = old {
            let stage = self.report_stage(n);
            self.note_cleared_running(n, stage, Some((Rc::downgrade(at.0), at.1)));
            return stage == Stage::Idle;
        }
        reports.iter().all(|n| self.report_stage(n) == Stage::Idle)
    }

    fn had_unmeasured_use(&self, n: &Rc<RefCell<Instance>>) -> bool {
        (self.report.unmeasured_use.iter()).any(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(n)))
    }

    /// `Clear` of the variable at `place` that holds store `rc`, which gets a new store from the caller: a report of the
    /// old store that runs an item trigger fails as after a `ClearAll()`. Only for a declared variable whose store nothing
    /// else holds: `rc` is then held by the variable, by the value being cleared and by its running calls.
    pub(super) fn cleared_store_reports(&mut self, place: ClearPlace, rc: &Rc<RefCell<Instance>>) {
        let engine = self.engine.clone();
        let slots = &engine.program.objects[rc.borrow().object as usize].globals;
        if place != ClearPlace::Measured || !slots.iter().any(|s| is_report(&engine.program, &s.ty)) {
            return;
        }
        let calls = (self.call_stack.iter()).filter(|f| f.instance == Rc::as_ptr(rc)).count();
        if Rc::strong_count(rc) > 2 + calls {
            return;
        }
        for (v, slot) in rc.borrow().globals.iter().zip(slots) {
            if let (true, Value::Codeunit(n)) = (is_report(&engine.program, &slot.ty), v) {
                let stage = self.report_stage(n);
                if matches!(stage, Stage::Item(_)) && !self.had_unmeasured_use(n) {
                    self.note_cleared_running(n, stage, None);
                }
            }
        }
    }

    fn note_cleared_running(
        &self,
        n: &Rc<RefCell<Instance>>,
        stage: Stage,
        global: Option<(Weak<RefCell<Instance>>, usize)>,
    ) {
        let (serial, item) = match stage {
            Stage::Item(serial) => (serial, true),
            Stage::GoesOn(serial) => (serial, false),
            Stage::Idle | Stage::Kept => return,
        };
        self.report.cleared_running.pending.borrow_mut().push(Pending {
            report: Rc::downgrade(n),
            serial,
            item,
            global,
            records: report_records(n),
        });
    }

    /// The [`Stage`] of report `n`, from its own frames (a procedure one of its triggers called counts as that trigger)
    /// or from the handler that has it. Measured with a temporary record in the report; its triggers in a run of a report
    /// with one data item and no reportextension.
    fn report_stage(&self, n: &Rc<RefCell<Instance>>) -> Stage {
        let inst = n.borrow();
        let base = |f: &&crate::CallFrame| f.instance == Rc::as_ptr(n);
        let of_ext = |f: &crate::CallFrame| inst.exts.iter().any(|(_, e)| f.instance == Rc::as_ptr(e));
        let ext_runs = self.call_stack.iter().any(of_ext);
        let outermost = self.call_stack.iter().find(base);
        let handlers = &self.report.cleared_running.handlers;
        let handler = (handlers.iter().rev()).find(|(w, ..)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(n)));
        if outermost.is_none() && handler.is_none() && !ext_runs {
            return Stage::Idle;
        }
        if ext_runs || report_records(n).is_empty() {
            return Stage::Kept;
        }
        let first = match (outermost, handler) {
            (Some(f), None) => f,
            (None, Some((_, HandlerOf::Report, depth))) => {
                return (self.call_stack.get(*depth)).map_or(Stage::Kept, |f| Stage::GoesOn(f.serial));
            }
            _ => return Stage::Kept,
        };
        let object = &self.engine.program.objects[inst.object as usize];
        let trigger = |f: &&crate::CallFrame| object.routines.get(f.routine).is_some_and(|r| r.is_trigger);
        let Some(t) = self.call_stack.iter().rev().filter(base).find(trigger) else {
            return Stage::GoesOn(first.serial);
        };
        match object.report.as_ref().map(|r| (r, r.items.as_slice())) {
            Some((r, [item]))
                if inst.exts.is_empty()
                    && r.extensions.is_empty()
                    && self.report.dataset.is_none()
                    && (item.on_pre == Some(t.routine) || item.on_after_get == Some(t.routine)) =>
            {
                Stage::Item(t.serial)
            }
            _ => Stage::Kept,
        }
    }

    /// Runs `call`, the handler `kind` that has the report `inst`.
    pub(crate) fn in_handler_of<T>(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        kind: HandlerOf,
        call: impl FnOnce(&mut Session) -> T,
    ) -> T {
        let entry = (Rc::downgrade(inst), kind, self.call_stack.len());
        self.report.cleared_running.handlers.push(entry);
        let r = call(self);
        self.report.cleared_running.handlers.pop();
        r
    }

    /// The call of frame `left` ended: a cleared report it was a procedure or the handler of gets its new instance. A
    /// call an error left keeps main's answer. The item triggers are [`Session::item_trigger_call`]'s.
    #[cold]
    pub(crate) fn cleared_report_call_ends(&mut self, left: Option<crate::CallFrame>, returned: bool) {
        let Some(left) = left else { return };
        let ended: Vec<Pending> = (self.report.cleared_running.pending.borrow_mut())
            .extract_if(.., |p| !p.item && p.serial == left.serial)
            .collect();
        for p in ended.into_iter().filter(|_| returned) {
            self.give_new_instance(&p);
        }
    }

    /// Puts a new instance into the global `p` names, when it still holds the report.
    fn give_new_instance(&self, p: &Pending) {
        assume(Assumption::ClearAllKeepsTempRows);
        let Some((store, i)) = p.global.as_ref().and_then(|(s, i)| Some((s.upgrade()?, *i))) else {
            return;
        };
        let mut store = store.borrow_mut();
        if let Some(Value::Codeunit(n)) = store.globals.get(i)
            && std::ptr::eq(p.report.as_ptr(), Rc::as_ptr(n))
        {
            let object = n.borrow().object;
            store.globals[i] = Value::default_for(&RtType::Codeunit(object));
        }
    }

    /// Calls the OnPreDataItem or OnAfterGetRecord `routine` of report `inst`. When the store that holds the report was
    /// cleared in it, the run fails with "The record is not open." after the trigger ([`Stage::Item`]); a Skip, Break,
    /// Quit or error in the same trigger is not measured and keeps main's answer.
    pub(crate) fn item_trigger_call(
        &mut self,
        object: usize,
        routine: usize,
        inst: Rc<RefCell<Instance>>,
        kind: TrigKind,
    ) -> Result<Option<Flow>, Signal> {
        let flow = self.report_trigger_call(object, routine, inst.clone(), kind);
        if !self.report.cleared_running.any() {
            return flow;
        }
        let cleared: Vec<Pending> = (self.report.cleared_running.pending.borrow_mut())
            .extract_if(.., |p| p.item && std::ptr::eq(p.report.as_ptr(), Rc::as_ptr(&inst)))
            .collect();
        if cleared.is_empty() || !matches!(flow, Ok(None)) {
            return flow;
        }
        cleared.iter().for_each(|p| self.give_new_instance(p));
        Err(crate::unopened_refs::record_not_open())
    }

    /// A cleared report that runs touches its temporary record `rec`: what follows is not confirmed, so the report keeps
    /// its instance and goes on, main's answer.
    #[inline]
    pub(crate) fn cleared_report_record_used(&self, rec: &Rc<RefCell<RecordState>>) {
        if self.report.cleared_running.any() {
            let of = |p: &Pending| p.records.iter().any(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(rec)));
            self.report.cleared_running.pending.borrow_mut().retain(|p| !of(p));
        }
    }
}

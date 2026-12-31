//! What `ClearAll()` does with a report variable of a store it resets ([`Session::report_gets_new_instance`], called by
//! `Session::reset`). A report that does not run gets a new instance for the measured uses and keeps its instance for
//! every other (main's answer); [`measured_use`] names the measured report methods, `reports/excel_sheets.rs`
//! `report_call` records a variable that had any other one.
//!
//! For a report that runs or is called, its [`Stage`] decides: the trigger the report itself is in and how that trigger
//! ends, never the route that started the run, its extensions, data item count or records (open corpus pull request
//! 2845, ClearAllRunningReportRouteTests.al "CARMRunning Route Tests", named below by test). The effect waits in
//! [`ClearedRunning`] until the call ends, and is dropped when the report touches a temporary record of its own before
//! that: such a report keeps main's answer.
//!
//! - OnPreDataItem, OnAfterGetRecord (Site_PreItem, Site_AfterGet; a child or sibling item too: Item_NPC_After,
//!   Item_SB_After, Item_SA_After) and a reportextension's triggers around them: "The record is not open." when the
//!   whole group of the item has run (Item_XT_BeforePre, Item_XT_After), also after `exit` or Skip (End_PreItem_Exit,
//!   End_PreItem_Skip, End_AfterGet_Skip); with Quit the run goes on and the variable is new (End_AfterGet_Quit,
//!   End_PreItem_Quit). The same holds with two reportextensions on the item and with a base item without its own
//!   trigger (neighbor cells Two_X1BeforePre, Two_X2AfterAfter, NoBase_BeforePre, measured on a local BC; not tests of
//!   corpus PR 2845).
//! - The request page's OnQueryClosePage: the variable is new; a Run or RunModal that goes on from OK fails with that
//!   error (Close_run_OK, Close_runmodal_OK), after Cancel and after RunRequestPage nothing fails
//!   (Close_runmodal_Cancel_T, Close_reqpage_OK_T). A trigger that returns false keeps main's answer.
//! - OnPostReport (Site_PostReport), a procedure (Site_Proc, P1_runmodal_Proc, End_Proc_ExitValue) and a report
//!   handler that calls one (RpOn_P1_runmodal_Handler): the variable is new.
//!
//! Every other place, OnInitReport too, keeps main's answer: there Business Central ends with a NullReferenceException (OnPreReport,
//! OnPostDataItem, OnOpenPage, Break, and OnAfterGetRecord of a data item with a column or a child item), or nothing is
//! measured.

use super::*;
use crate::reports::Flow;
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

    /// Takes out the pending entries `matches` names.
    fn take(&self, matches: impl Fn(&Pending) -> bool) -> Vec<Pending> {
        let mut pending = self.pending.borrow_mut();
        let (taken, kept) = std::mem::take(&mut *pending).into_iter().partition(|p| matches(p));
        *pending = kept;
        taken
    }
}

/// What happens to a cleared report that runs when the call `serial` ends.
struct Pending {
    report: Weak<RefCell<Instance>>,
    serial: u64,
    ends: Ends,
    /// The store and its global that gets a new instance.
    global: (Weak<RefCell<Instance>>, usize),
    /// The temporary records of the report.
    records: Vec<Weak<RefCell<RecordState>>>,
}

/// What the end of the call that cleared a report's holder does.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Ends {
    /// The variable is new when the call returns.
    Call,
    /// OnPreDataItem or OnAfterGetRecord: [`Session::item_trigger_call`] reads how it ended.
    ItemTrigger,
    /// OnQueryClosePage: the run fails when its request page closed ([`Session::cleared_report_request_closed`]).
    QueryClose,
    /// OnQueryClosePage returned false after it: main's answer when the request page closes.
    Vetoed,
}

/// Where a report is when the store that holds it is cleared.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Stage {
    /// None of its code runs and no handler has it.
    Idle,
    /// A measured place: the call with this serial, and what its end does.
    Runs(u64, Ends),
    /// Every other place keeps main's answer.
    Kept,
}

/// Whether OnAfterGetRecord of data item `at` of the report is measured to run on: the item has no column and no child
/// item, and no reportextension adds a column or a data item. Else Business Central ends with a NullReferenceException
/// (L1_run_PreItem has the column beside it), or nothing is measured.
fn after_get_runs_on(program: &al_ir::Program, report: &al_ir::Report, at: usize) -> bool {
    let adds = |e: &usize| {
        (program.objects[*e].report_ext.as_ref()).is_some_and(|x| !x.adds.is_empty() || !x.added.is_empty())
    };
    report.items[at].columns.is_empty()
        && report.items.iter().all(|i| i.parent != Some(at))
        && !report.extensions.iter().any(adds)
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
    /// :587), and a report that runs: it goes on with its instance ("CTRVRunning Method Tests" Rows_InProcedure,
    /// ClearAllReportVarTests.al :496), and the variable gets the new one when the call ends. A report that runs or is
    /// called does so whatever it was used for before (L1_runmodal_Proc, P1_xml_Proc).
    pub(super) fn report_gets_new_instance(
        &mut self,
        old: &Value,
        shared_rows_store: bool,
        at: (&Rc<RefCell<Instance>>, usize),
    ) -> bool {
        if shared_rows_store && matches!(old, Value::Array(_)) {
            return false;
        }
        if let Value::Codeunit(n) = old {
            let stage = self.report_stage(n);
            self.note_cleared_running(n, stage, (Rc::downgrade(at.0), at.1));
            return stage == Stage::Idle && !self.had_unmeasured_use(n);
        }
        let mut reports = Vec::new();
        reports_of(old, &mut reports);
        (reports.iter()).all(|n| self.report_stage(n) == Stage::Idle && !self.had_unmeasured_use(n))
    }

    fn had_unmeasured_use(&self, n: &Rc<RefCell<Instance>>) -> bool {
        (self.report.unmeasured_use.iter()).any(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(n)))
    }

    fn note_cleared_running(&self, n: &Rc<RefCell<Instance>>, stage: Stage, global: (Weak<RefCell<Instance>>, usize)) {
        let Stage::Runs(serial, ends) = stage else { return };
        self.report.cleared_running.pending.borrow_mut().push(Pending {
            report: Rc::downgrade(n),
            serial,
            ends,
            global,
            records: report_records(n),
        });
    }

    /// The [`Stage`] of report `n`, from its own frames (a procedure one of its triggers called counts as that trigger)
    /// or from the handler that has it. Code of a reportextension on the stack is not measured.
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
        if ext_runs {
            return match outermost {
                None => self.ext_item_trigger_stage(&inst),
                Some(_) => Stage::Kept,
            };
        }
        let of_request_page = matches!(handler, Some((_, HandlerOf::RequestPage, _)));
        let Some(first) = outermost else {
            return match handler {
                Some((_, HandlerOf::Report, depth)) => {
                    (self.call_stack.get(*depth)).map_or(Stage::Kept, |f| Stage::Runs(f.serial, Ends::Call))
                }
                _ => Stage::Kept,
            };
        };
        let program = &self.engine.program;
        let object = &program.objects[inst.object as usize];
        let trigger = |f: &crate::CallFrame| {
            Some((
                f.serial,
                f.routine,
                object.routines.get(f.routine).filter(|r| r.is_trigger)?,
            ))
        };
        let Some((serial, routine, t)) = self.call_stack.iter().rev().filter(base).find_map(trigger) else {
            // A procedure that a request page handler calls is not measured.
            return if of_request_page {
                Stage::Kept
            } else {
                Stage::Runs(first.serial, Ends::Call)
            };
        };
        if t.name.eq_ignore_ascii_case("onqueryclosepage") {
            return Stage::Runs(serial, Ends::QueryClose);
        }
        let Some(report) = &object.report else {
            return Stage::Kept;
        };
        let at = Some(routine);
        // OnInitReport keeps main's answer: it runs at the variable's first use, and the run that follows goes on with
        // that instance (Site_Init, End_Init_Exit; a finished Run() gives the new one).
        if report.on_post == at {
            return Stage::Runs(serial, Ends::Call);
        }
        let item_trigger = report
            .items
            .iter()
            .enumerate()
            .any(|(i, item)| item.on_pre == at || item.on_after_get == at && after_get_runs_on(program, report, i));
        if item_trigger {
            Stage::Runs(serial, Ends::ItemTrigger)
        } else {
            Stage::Kept
        }
    }

    /// The [`Stage`] when only reportextension code of report `inst` runs: in a `modify` block's OnBefore/OnAfter
    /// PreDataItem or AfterGetRecord trigger of a base data item it is that item's trigger (Item_XT_BeforePre,
    /// Item_XT_AfterPre, Item_XT_BeforeAfter, Item_XT_AfterAfter); every other extension code is not measured.
    fn ext_item_trigger_stage(&self, inst: &Instance) -> Stage {
        let program = &self.engine.program;
        let innermost = self.call_stack.iter().rev().find_map(|f| {
            let (_, ext) = inst.exts.iter().find(|(_, e)| f.instance == Rc::as_ptr(e))?;
            let object = &program.objects[ext.borrow().object as usize];
            object.routines.get(f.routine).filter(|r| r.is_trigger)?;
            Some((f.serial, Some(f.routine), object))
        });
        let report = program.objects[inst.object as usize].report.as_ref();
        let (Some((serial, at, object)), Some(report)) = (innermost, report) else {
            return Stage::Kept;
        };
        let measured = object.report_ext.iter().flat_map(|x| &x.modifies).any(|m| {
            let al_ir::ItemAnchor::Base(i) = m.item else {
                return false;
            };
            m.before_pre == at
                || m.after_pre == at
                || (m.before == at || m.after == at) && after_get_runs_on(program, report, i)
        });
        if measured {
            Stage::Runs(serial, Ends::ItemTrigger)
        } else {
            Stage::Kept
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

    /// The call of frame `left` ended: a cleared report it was a procedure, a handler or OnPostReport of
    /// gets its new instance. A call an error left keeps main's answer, an OnQueryClosePage too.
    #[cold]
    pub(crate) fn cleared_report_call_ends(&mut self, left: Option<crate::CallFrame>, returned: bool) {
        let Some(left) = left else { return };
        let page_end = |e| matches!(e, Ends::QueryClose | Ends::Vetoed);
        let ended = (self.report.cleared_running)
            .take(|p| p.serial == left.serial && (p.ends == Ends::Call || page_end(p.ends) && !returned));
        for p in ended.into_iter().filter(|p| returned && p.ends == Ends::Call) {
            self.give_new_instance(&p);
        }
    }

    /// Puts a new instance into the global `p` names, when it still holds the report.
    fn give_new_instance(&self, p: &Pending) {
        assume(Assumption::ClearAllKeepsTempRows);
        let (store, i) = (&p.global.0, p.global.1);
        let Some(store) = store.upgrade() else {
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

    /// Runs `group`, the OnPreDataItem or OnAfterGetRecord of a data item of report `inst` with the reportextensions'
    /// triggers around it, and returns what the base trigger asked for. When the store that holds the report was cleared
    /// in one of them, the others still run (Item_XT_After), then the run fails with "The record is not open.", also
    /// after a Skip; after a Quit the variable is new and the run goes on. A Break or an error keeps main's answer.
    pub(crate) fn report_item_group(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        group: impl FnOnce(&mut Session) -> Result<Option<Flow>, Signal>,
    ) -> Result<Option<Flow>, Signal> {
        let flow = group(self);
        if !self.report.cleared_running.any() {
            return flow;
        }
        let cleared = self.take_cleared(inst, Ends::ItemTrigger);
        if cleared.is_empty() || !matches!(flow, Ok(None | Some(Flow::Skip | Flow::Quit))) {
            return flow;
        }
        cleared.iter().for_each(|p| self.give_new_instance(p));
        match flow {
            Ok(Some(Flow::Quit)) => flow,
            _ => Err(crate::unopened_refs::record_not_open()),
        }
    }

    /// The request page of report `inst` closed. When its OnQueryClosePage cleared the report's holder, the variable is
    /// new, and a Run or RunModal that goes on from an OK (`runs`) fails with "The record is not open."
    /// (Close_run_OK, Close_runmodal_OK); after a Cancel and after RunRequestPage nothing fails
    /// (Close_run_Cancel_T, Close_reqpage_OK_T). `runs` is None when the page ended with an error, and a trigger that
    /// returned false after the ClearAll() stays recorded: main's answer for both.
    pub(crate) fn cleared_report_request_closed(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        runs: Option<bool>,
    ) -> Result<(), Signal> {
        if !self.report.cleared_running.any() {
            return Ok(());
        }
        let mut cleared = self.take_cleared(inst, Ends::QueryClose);
        let vetoed = self.take_cleared(inst, Ends::Vetoed);
        let Some(runs) = runs else { return Ok(()) };
        if !vetoed.is_empty() {
            cleared.clear();
        }
        if cleared.is_empty() {
            return Ok(());
        }
        cleared.iter().for_each(|p| self.give_new_instance(p));
        if runs {
            return Err(crate::unopened_refs::record_not_open());
        }
        Ok(())
    }

    /// An OnQueryClosePage of the page over `inst` returned false. Business Central crashes when it cleared that
    /// report's holder first, so the report keeps its instance however its request page closes later: main's answer.
    /// The false answer of any other page marks nothing (neighbor rows OtherVeto_testpage, OtherVeto_runmodal).
    pub(crate) fn cleared_report_close_vetoed(&mut self, inst: &Rc<RefCell<Instance>>) {
        for p in self.report.cleared_running.pending.borrow_mut().iter_mut() {
            if p.ends == Ends::QueryClose && std::ptr::eq(p.report.as_ptr(), Rc::as_ptr(inst)) {
                p.ends = Ends::Vetoed;
            }
        }
    }

    fn take_cleared(&self, inst: &Rc<RefCell<Instance>>, ends: Ends) -> Vec<Pending> {
        (self.report.cleared_running).take(|p| p.ends == ends && std::ptr::eq(p.report.as_ptr(), Rc::as_ptr(inst)))
    }

    /// A cleared report that runs touches its temporary record `rec`: what follows is not confirmed, so the report keeps
    /// its instance and goes on, main's answer.
    #[inline]
    pub(crate) fn cleared_report_record_used(&self, rec: &Rc<RefCell<RecordState>>) {
        if self.report.cleared_running.any() {
            let of = |p: &Pending| p.records.iter().any(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(rec)));
            (self.report.cleared_running.pending.borrow_mut()).retain(|p| p.ends == Ends::Vetoed || !of(p));
        }
    }
}

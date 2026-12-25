//! Which report runs a test's `[ReportHandler]` takes over, and the hand-over itself.
//!
//! A run that shows the request page goes to `Session::report_handler_answers` (corpus:"LT AE Report Handler"/Seed, corpus:"LT AE Report Handler"/Run_StaticCall, corpus:"LT AE Report Handler"/PlainHandler, corpus:"LT AE Report Handler"/Run_VariableRun, corpus:"LT AE Report Handler"/Run_VariableRunModal, corpus:"LT AE Report Handler"/Run_UseRequestPageFalse, corpus:"LT AE Report Handler"/Run_UseRequestPageTrue, corpus:"LT AE Report Handler"/Run_Twice_HandlerCalledTwice, corpus:"LT AE Report Handler"/Execute_WithReportHandler, corpus:"LT AE Report Handler"/SaveAs_WithReportHandler, corpus:"LT AE Report Handler"/RunRequestPage_WithReportHandler).
//! A plain Run or RunModal without the page of a report that renders output (not processing-only) calls the handler bound for
//! it too, and the run ends there: Run is pinned by corpus:"LT Y43 SP Request Page Tests"/Y43_G411_Layout_Run_ReqFalse_Sp_ReportHandler
//! Y43_G411_Layout_Run_ReqFalse_Sp_ReportHandler (`ok / handler;`, no OnPreReport, no data item); RunModal by
//! reports/reporthandler/AeReportHandler.al:237 Report_RunModal_RdlcReportCallsRegisteredHandler (corpus pull request 1199,
//! al-runner issue 7269: `Report.RunModal(Report::"Assembly Order", false, false)` logs only what the handler adds). Execute and SaveAs keep not calling it (corpus:"LT AE Report Handler"/Execute_WithReportHandler,
//! corpus:"LT AE Report Handler"/SaveAs_WithReportHandler). A processing-only report run without its page is left as it was: whether the handler is called there is not pinned.

use std::cell::RefCell;
use std::rc::{Rc, Weak};

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{Instance, RecordState, Value};
use al_ir::Place;

use crate::named_places::{stmts_name, stmts_read_marks};
use crate::reports::{Schema, report_view_record};
use crate::ui::UiKind;
use crate::{Session, Signal};

type Inst = Rc<RefCell<Instance>>;
type Rec = Rc<RefCell<RecordState>>;

/// A view of a record argument that a hand-over dropped, until the report gets a view for the same data item.
pub(crate) struct DroppedView {
    /// The report instance.
    pub(crate) inst: Weak<RefCell<Instance>>,
    /// The record of the data item that would have got the view.
    record: Weak<RefCell<RecordState>>,
    /// A record of the database with MarkedOnly, as it was at the call, until the hand-over takes it (`HandedOver`).
    marked_only: Option<RecordState>,
    /// The view is its marks and nothing else, over a data item that has no view: without MarkedOnly they choose no row and
    /// stand in no filter text, so only code that reads marks sees them.
    only_marks: bool,
}

/// A run whose `[ReportHandler]` runs now.
pub(crate) struct HandedOver {
    /// The report (object index).
    report: usize,
    /// The report instance the handler got.
    inst: Weak<RefCell<Instance>>,
    /// The run showed its request page.
    with_page: bool,
    /// The call depth of the handler's own statements.
    own: usize,
    /// The record argument of the run, where it is a record of the database with MarkedOnly: a SaveAs of the report in the
    /// handler's own body reads its view (`handler_record_saved`).
    marked_only: Option<RecordState>,
    /// A handler got `inst` again, from an Execute, Print, Run or RunModal: that run has no record, so no SaveAs reads
    /// `marked_only` from there on.
    record_ended: bool,
    /// The instances an Execute or Print gave to the handler again while this one ran (`handler_executes`).
    executed: Vec<Weak<RefCell<Instance>>>,
}

/// How a run that a `[ReportHandler]` gets was started.
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum HandedRun {
    /// Without the request page.
    NoPage,
    /// With the request page.
    WithPage,
    /// A `RunRequestPage`.
    RequestPageOnly,
}

impl DroppedView {
    /// Whether the view was dropped for a run of this report instance.
    fn is_of(&self, inst: &Inst) -> bool {
        self.inst.ptr_eq(&Rc::downgrade(inst))
    }
}

impl HandedOver {
    /// Whether the handler got this report instance.
    fn is_of(&self, inst: &Inst) -> bool {
        self.inst.ptr_eq(&Rc::downgrade(inst))
    }

    /// Whether an Execute or Print of this instance called the handler again.
    fn executed(&self, inst: &Weak<RefCell<Instance>>) -> bool {
        self.executed.iter().any(|e| e.ptr_eq(inst))
    }
}

/// What `report_set_view` copies to a data item record besides the marks, each at its value in a new variable.
fn has_no_view_but_marks(r: &RecordState) -> bool {
    r.filters.is_empty()
        && r.filter_group == 0
        && r.key == 0
        && r.adhoc.is_none()
        && r.ascending
        && r.field_descending == 0
        && !r.marked_only
}

impl Session {
    /// Whether the test's `[ReportHandler]` took this run over (and ran): see the module comment.
    pub(crate) fn report_handler_takes_run(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        shows_page: bool,
        save_as: bool,
    ) -> Result<bool, Signal> {
        if shows_page {
            return self.report_handler_answers(inst, schema, HandedRun::WithPage);
        }
        let with_parameters = self.report.execute_parameters.is_some();
        let taken = !save_as && (!with_parameters || self.in_handler_of(schema.object));
        if !taken || !self.report_handler_gets_run(schema, shows_page) {
            return Ok(false);
        }
        if self.has_page_handler(UiKind::RequestPage, schema.object as u32) {
            return Err(Signal::unsupported(format!(
                "a [ReportHandler] and a [RequestPageHandler] for report \"{}\" in one test, run without its request page (not pinned)",
                schema.name()
            )));
        }
        if with_parameters {
            assume(Assumption::ReportHandlerNestedRun);
            self.report.execute_parameters = None;
        }
        self.hand_run_to_report_handler(inst, schema, HandedRun::NoPage)
    }

    /// Whether the bound `[ReportHandler]` gets a Run or RunModal of this report: with the request page every report
    /// (corpus:"LT RHK Tests"), without it only one that is not processing-only (the module comment).
    fn report_handler_gets_run(&self, schema: &Schema, shows_page: bool) -> bool {
        self.has_page_handler(UiKind::Report, schema.object as u32) && (shows_page || !schema.report().processing_only)
    }

    /// The record argument of a static `Report.Run` or `RunModal`. Where the handler gets the run (not after a Quit in
    /// OnInitReport) a Record or RecordRef is dropped: its view does not reach the report, and a record of another table raises
    /// no error (`report-handler-record-argument`). The run rests on that entry only once something sees the difference: here
    /// where applying the record would raise or refuse, else at the reader of the dropped view (`dropped_view_runs`,
    /// `dropped_view_named`). Where nobody gets the run the record goes to `report_set_view`.
    pub(crate) fn report_static_record(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        record: &Value,
        shows_page: bool,
        quit: bool,
    ) -> Result<(), Signal> {
        if quit || !self.report_handler_gets_run(schema, shows_page) {
            return self.report_set_view(inst, schema, Some(record));
        }
        let view = report_view_record(Some(record))?;
        let target = match self.report_view_target(inst, schema, &view) {
            Err(_) => {
                assume(Assumption::ReportHandlerRecordArgument);
                return Ok(());
            }
            Ok(target) => target,
        };
        let view = view.borrow();
        let only_marks = has_no_view_but_marks(&view) && has_no_view_but_marks(&target.borrow());
        if only_marks && view.marks.is_empty() && target.borrow().marks.is_empty() {
            return Ok(());
        }
        self.report.dropped_views.retain(|d| d.inst.strong_count() > 0);
        self.report.dropped_views.push(DroppedView {
            inst: Rc::downgrade(inst),
            record: Rc::downgrade(&target),
            marked_only: (view.marked_only && !view.temporary).then(|| view.clone()),
            only_marks,
        });
        Ok(())
    }

    /// Whether the innermost running `[ReportHandler]` is one of this report.
    fn in_handler_of(&self, report: usize) -> bool {
        (self.report.handed_over.last()).is_some_and(|h| h.report == report)
    }

    /// The run whose `[ReportHandler]` runs now, where it is one of this report and has a MarkedOnly record.
    fn handler_with_record(&self, report: usize) -> Option<&HandedOver> {
        let handed = self.report.handed_over.last();
        handed.filter(|h| h.report == report && h.marked_only.is_some())
    }

    /// Whether the running handler got its report from a static `RunModal(id, false)` or a `Run` without the page.
    pub(crate) fn handed_without_page(&self, report: usize) -> bool {
        (self.report.handed_over.last()).is_some_and(|h| h.report == report && !h.with_page)
    }

    /// An Execute or Print of a report variable starts. In the handler of a run of that report, one that is not processing-only,
    /// it calls the handler again and the report does not run: until the handler ends it does not count as run, and one a SaveAs
    /// ran before does not stop it (`report-handler-nested-run`). Returns whether that is so.
    pub(crate) fn handler_executes(&mut self, inst: &Inst, schema: &Schema, ran: bool) -> bool {
        let again = ran || self.handler_executed(inst);
        let handed = self.report.handed_over.last_mut();
        let Some(handed) = handed.filter(|h| h.report == schema.object && !schema.report().processing_only) else {
            return false;
        };
        handed.executed.push(Rc::downgrade(inst));
        if again {
            assume(Assumption::ReportHandlerNestedRun);
        }
        true
    }

    /// Whether an Execute or Print of this instance called a handler again that still runs.
    pub(crate) fn handler_executed(&self, inst: &Inst) -> bool {
        let inst = Rc::downgrade(inst);
        self.report.handed_over.iter().any(|h| h.executed(&inst))
    }

    /// Whether `inst` is the report a running handler got, in a run with a MarkedOnly record.
    pub(crate) fn handler_report_with_record(&self, inst: &Inst) -> bool {
        let report = inst.borrow().object as usize;
        self.handler_with_record(report).is_some_and(|h| h.is_of(inst))
    }

    /// A SaveAs of a report starts, by a variable or static. As a statement of the handler's own body it reads the MarkedOnly
    /// record of the run the handler took over: the whole view (marks, filters, key and direction), over any view the report
    /// has, for every instance of that report. In a procedure the handler calls it does not: there the report's own view counts.
    /// The record ends when the handler gets its own report again (`HandedOver::record_ended`).
    /// Only the first SaveAs of the handed report without the request page and without another view always read it: that does
    /// not rest on the entry. Returns whether there was one.
    pub(crate) fn handler_record_saved(&mut self, inst: &Inst, schema: &Schema) -> Result<bool, Signal> {
        let depth = self.call_stack.len();
        let Some(handed) = self.handler_with_record(schema.object).filter(|h| h.own == depth) else {
            return Ok(false);
        };
        let as_before = !handed.with_page && self.report.dropped_views.iter().any(|d| d.is_of(inst));
        if as_before == handed.record_ended {
            assume(Assumption::ReportHandlerRecordArgument);
        }
        if handed.record_ended {
            return Ok(false);
        }
        let view = handed
            .marked_only
            .clone()
            .map(|r| Value::Record(Rc::new(RefCell::new(r))));
        // Where the SaveAs is the first use of the instance, the request page's OnInit runs before and sees no view.
        if self.request_page_init_unshown(inst, schema)? {
            self.report.rp_init_done.push(Rc::downgrade(inst));
        }
        self.report_set_view(inst, schema, view.as_ref())?;
        Ok(true)
    }

    /// A method that does not run the report (SetTableView, UseRequestPage, ObjectId) is the first use of `inst` and ran its
    /// OnInitReport. In a handler with a MarkedOnly record the request page's OnInit runs right after it, before the method does
    /// anything: it sees no view, and SetTableView replaces a filter it sets. Everywhere else it runs with the report, as before
    /// (issue 11933).
    pub(crate) fn handler_first_use(&mut self, inst: &Inst) -> Result<(), Signal> {
        let report = inst.borrow().object as usize;
        if self.handler_with_record(report).is_some() {
            self.request_page_init_at_first_use(inst)?;
            if self.request_page_init_done(inst) {
                assume(Assumption::ReportHandlerRecordArgument);
            }
        }
        Ok(())
    }

    /// The report runs its data items: a view a hand-over dropped is missing there.
    pub(crate) fn dropped_view_runs(&mut self, inst: &Inst) {
        self.dropped_view_seen(|d| !d.only_marks && d.is_of(inst));
    }

    /// Code of a report or of its extension starts while the view is missing (`call_inner`): it sees that where it names the
    /// data item, or where it reads marks when nothing else is missing. Each procedure it calls comes here on its own.
    pub(crate) fn dropped_view_named(&mut self, instance: &Inst, object: usize, routine: usize) {
        let engine = self.engine.clone();
        let code = instance.borrow();
        let base = code.base.as_ref().and_then(Weak::upgrade);
        self.dropped_view_seen(|d| {
            let holds = |globals: &[Value], slot: usize| {
                matches!(globals.get(slot), Some(Value::Record(r)) if d.record.ptr_eq(&Rc::downgrade(r)))
            };
            let of_report = |i: &Inst| d.is_of(i);
            (of_report(instance) || base.as_ref().is_some_and(of_report))
                && engine.program.objects[object].routines[routine].body.read(|stmts| {
                    let sees = if d.only_marks { stmts_read_marks } else { stmts_name };
                    sees(stmts, &|p| match p {
                        Place::Global(n) => holds(&code.globals, *n),
                        Place::BaseGlobal(n) => base.as_ref().is_some_and(|b| holds(&b.borrow().globals, *n)),
                        // A variable of another extension: which record it holds is not looked up.
                        Place::ExtGlobal(..) => true,
                        _ => false,
                    })
                })
        });
    }

    /// Marks the assumption for the dropped views `sees` accepts, and forgets them: the test is marked from there on.
    fn dropped_view_seen(&mut self, sees: impl Fn(&DroppedView) -> bool) {
        let views = &mut self.report.dropped_views;
        let before = views.len();
        views.retain(|d| !sees(d));
        if views.len() < before {
            assume(Assumption::ReportHandlerRecordArgument);
        }
    }

    /// The data item over `target` got a view (`report_set_view`), which replaces the dropped one.
    pub(crate) fn dropped_view_replaced(&mut self, target: &Rec) {
        let target = Rc::downgrade(target);
        self.report.dropped_views.retain(|d| !d.record.ptr_eq(&target));
    }

    /// The report was cleared: it holds no view, as if none had been given.
    pub(crate) fn dropped_view_cleared(&mut self, inst: &Inst) {
        self.report.dropped_views.retain(|d| !d.is_of(inst));
    }

    /// The request page's OnInit, then the handler gets the report, and the run ends there. A run the handler of a report that
    /// is not processing-only starts of that report goes to the handler again (`report-handler-nested-run`, where this run or
    /// one of the outer ones shows its request page: the others always went there).
    pub(crate) fn hand_run_to_report_handler(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        started: HandedRun,
    ) -> Result<bool, Signal> {
        let with_page = started != HandedRun::NoPage;
        let shows = |h: &HandedOver| h.report == schema.object && (with_page || h.with_page);
        if !schema.report().processing_only && self.report.handed_over.iter().any(shows) {
            assume(Assumption::ReportHandlerNestedRun);
        }
        self.runner_log_other_step(crate::storage_checkpoint::NotKept::ReportPage);
        let mut dropped = self.report.dropped_views.iter_mut();
        let marked_only = dropped.find(|d| d.is_of(inst)).and_then(|d| d.marked_only.take());
        self.request_page_init_unshown(inst, schema)?;
        self.report.rp_init_by_handler.push(Rc::downgrade(inst));
        let (o, r, hi) = self.bind_page_handler(UiKind::Report, schema.object as u32)?;
        // The handler takes the run over: its Run or RunModal of the instance runs it (corpus:"LT AE Report Handler Calls"/Handler_RunsReport, corpus:"LT AE Report Handler Calls"/Handler_RunsReportModal), so the
        // instance does not count as running while the handler runs.
        let running = std::mem::take(&mut self.report.report_running);
        for handed in self.report.handed_over.iter_mut().filter(|h| h.is_of(inst)) {
            handed.record_ended = true;
        }
        let outer = self.report.handed_over.len();
        self.report.handed_over.push(HandedOver {
            report: schema.object,
            inst: Rc::downgrade(inst),
            with_page,
            own: self.call_stack.len() + 1,
            marked_only,
            record_ended: false,
            executed: Vec::new(),
        });
        // In the handler of a RunRequestPage of a processing-only report no write is measured: it writes, as before.
        let no_transaction = match started {
            HandedRun::NoPage => false,
            HandedRun::WithPage => true,
            HandedRun::RequestPageOnly => !schema.report().processing_only,
        };
        let argument = vec![Value::Codeunit(inst.clone())];
        let called = self.in_report_handler(schema.object, no_transaction, |s| s.call(o, r, hi, argument));
        // After the handler an instance it gave to an Execute counts as run: not measured, and as before.
        let ended = self.report.handed_over.drain(outer..).flat_map(|h| h.executed);
        self.report.report_executed.extend(ended);
        self.report.report_running = running;
        called?;
        Ok(true)
    }
}

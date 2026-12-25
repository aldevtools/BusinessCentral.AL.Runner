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
use al_builtins::value::{Instance, RecordState, RtType, Value};
use al_ir::Place;

use crate::named_places::{stmts_name, stmts_read_marks};
use crate::reports::{Schema, report_view_record};
use crate::ui::UiKind;
use crate::var_option::ArrayOf;
use crate::{Frame, Session, Signal};

type Inst = Rc<RefCell<Instance>>;
type Rec = Rc<RefCell<RecordState>>;

/// A view of a record argument that a hand-over dropped, until the report gets a view for the same data item.
pub(crate) struct DroppedView {
    /// The report instance.
    pub(crate) inst: Weak<RefCell<Instance>>,
    /// The record of the data item that would have got the view.
    record: Weak<RefCell<RecordState>>,
    /// A record of the database with MarkedOnly, as it was at the call: a SaveAs of the instance still reads its view
    /// (`dropped_view_saved`).
    marked_only: Option<RecordState>,
    /// The view is its marks and nothing else, over a data item that has no view: without MarkedOnly they choose no row and
    /// stand in no filter text, so only code that reads marks sees them.
    only_marks: bool,
    /// The run showed its request page.
    with_page: bool,
    /// The data item got another view, or the report was saved or cleared: only a SaveAs still reads this one.
    ended: bool,
    /// The instance is the one a `Clear` in the handler gave (`dropped_view_outlives_clear`), and its page's OnInit has not run.
    after_clear: bool,
}

impl DroppedView {
    /// Whether the view was dropped for a run of this report instance.
    fn is_of(&self, inst: &Inst) -> bool {
        self.inst.ptr_eq(&Rc::downgrade(inst))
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
            return self.report_handler_answers(inst, schema);
        }
        let plain_run = !save_as && self.report.execute_parameters.is_none();
        if !plain_run || !self.report_handler_gets_run(schema, shows_page) {
            return Ok(false);
        }
        if self.has_page_handler(UiKind::RequestPage, schema.object as u32) {
            return Err(Signal::unsupported(format!(
                "a [ReportHandler] and a [RequestPageHandler] for report \"{}\" in one test, run without its request page (not pinned)",
                schema.name()
            )));
        }
        self.hand_run_to_report_handler(inst, schema, false)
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
            with_page: shows_page,
            ended: false,
            after_clear: false,
        });
        Ok(())
    }

    /// A SaveAs of the instance starts. A record argument with MarkedOnly was not dropped for it: its whole view (marks, filters,
    /// key and direction) is in force from here on, also over a view the handler set, after a Clear of the report and for a
    /// SaveAs after an earlier one and a Clear. The first SaveAs without the request page and without those always read it here:
    /// that does not rest on the entry. Returns whether there was one.
    pub(crate) fn dropped_view_saved(&mut self, inst: &Inst, schema: &Schema) -> Result<bool, Signal> {
        let views = &mut self.report.dropped_views;
        let Some(dropped) = views.iter_mut().find(|d| d.marked_only.is_some() && d.is_of(inst)) else {
            return Ok(false);
        };
        if dropped.with_page || dropped.ended {
            assume(Assumption::ReportHandlerRecordArgument);
        }
        dropped.ended = true;
        let view = dropped
            .marked_only
            .clone()
            .map(|r| Value::Record(Rc::new(RefCell::new(r))));
        self.report_set_view(inst, schema, view.as_ref())?;
        Ok(true)
    }

    /// The handler clears its report parameter, which gives `v` a fresh instance: a SaveAs of that one still reads the MarkedOnly
    /// record. The instance is made here, so that the native `Clear` finds an unused one and keeps it.
    pub(crate) fn dropped_view_outlives_clear(&mut self, p: &Place, v: &mut Value, f: &Frame) {
        let (Value::Codeunit(old), ArrayOf::VarParameter) = (&*v, self.array_of(p, f)) else {
            return;
        };
        let views = &mut self.report.dropped_views;
        views.retain(|d| d.inst.strong_count() > 0);
        let Some(d) = views.iter().find(|d| d.marked_only.is_some() && d.is_of(old)) else {
            return;
        };
        let fresh = Value::default_for(&RtType::Codeunit(old.borrow().object));
        let Value::Codeunit(inst) = &fresh else { return };
        let outlives = DroppedView {
            inst: Rc::downgrade(inst),
            record: Weak::new(),
            marked_only: d.marked_only.clone(),
            only_marks: false,
            with_page: d.with_page,
            ended: true,
            after_clear: true,
        };
        views.push(outlives);
        *v = fresh;
    }

    /// A method that does not run the report (SetTableView, UseRequestPage, ObjectId) is the first use of `inst` and ran its
    /// OnInitReport. Where a `Clear` in the handler gave the instance, the request page's OnInit runs right after it, before the
    /// method does anything: it sees no view, and SetTableView replaces a filter it sets. A report variable without a kept view
    /// keeps the order it had (issue 11933).
    pub(crate) fn dropped_view_page_init(&mut self, inst: &Inst) -> Result<(), Signal> {
        let cleared = self.report.dropped_views.iter().any(|d| d.after_clear && d.is_of(inst));
        if cleared && !self.request_page_init_done(inst) {
            self.request_page_init_at_first_use(inst)?;
            if self.request_page_init_done(inst) {
                assume(Assumption::ReportHandlerRecordArgument);
            }
        }
        Ok(())
    }

    /// The request page's OnInit of the instance runs: a later SetTableView does not run it again.
    pub(crate) fn dropped_view_page_opened(&mut self, inst: &Inst) {
        let views = self.report.dropped_views.iter_mut();
        views.filter(|d| d.is_of(inst)).for_each(|d| d.after_clear = false);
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

    /// Marks the assumption for the dropped views `sees` accepts, and forgets them: the test is marked from there on. Only a
    /// view a SaveAs still reads stays.
    fn dropped_view_seen(&mut self, sees: impl Fn(&DroppedView) -> bool) {
        let mut seen = false;
        self.report.dropped_views.retain(|d| {
            let sees = !d.ended && sees(d);
            seen |= sees;
            !sees || d.marked_only.is_some()
        });
        if seen {
            assume(Assumption::ReportHandlerRecordArgument);
        }
    }

    /// The data item over `target` got a view (`report_set_view`), which replaces the dropped one.
    pub(crate) fn dropped_view_replaced(&mut self, target: &Rec) {
        self.dropped_view_ends(|d| d.record.ptr_eq(&Rc::downgrade(target)));
    }

    /// The report was cleared: it holds no view, as if none had been given.
    pub(crate) fn dropped_view_cleared(&mut self, inst: &Inst) {
        self.dropped_view_ends(|d| d.is_of(inst));
    }

    /// Nothing can see any more that the views `ends` accepts were dropped, except a SaveAs, which reads a MarkedOnly one.
    fn dropped_view_ends(&mut self, ends: impl Fn(&DroppedView) -> bool) {
        self.report.dropped_views.retain_mut(|d| {
            let ends = ends(d);
            d.ended |= ends;
            !ends || d.marked_only.is_some()
        });
    }

    /// The request page's OnInit, then the handler gets the report, and the run ends there. A run the handler of a report that
    /// is not processing-only starts of that report goes to the handler again (`report-handler-nested-run`, where this run or
    /// one of the outer ones shows its request page: the others always went there).
    pub(crate) fn hand_run_to_report_handler(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        with_page: bool,
    ) -> Result<bool, Signal> {
        let shows = |(report, page): &(usize, bool)| *report == schema.object && (with_page || *page);
        if self.report.handed_over.iter().any(shows) {
            assume(Assumption::ReportHandlerNestedRun);
        }
        self.runner_log_other_step(crate::storage_checkpoint::NotKept::ReportPage);
        self.request_page_init_unshown(inst, schema)?;
        self.report.rp_init_by_handler.push(Rc::downgrade(inst));
        let (o, r, hi) = self.bind_page_handler(UiKind::Report, schema.object as u32)?;
        // The handler takes the run over: its Run or RunModal of the instance runs it (corpus:"LT AE Report Handler Calls"/Handler_RunsReport, corpus:"LT AE Report Handler Calls"/Handler_RunsReportModal), so the
        // instance does not count as running while the handler runs.
        let running = std::mem::take(&mut self.report.report_running);
        let outer = self.report.handed_over.len();
        if !schema.report().processing_only {
            self.report.handed_over.push((schema.object, with_page));
        }
        let called = self.in_report_handler(|s| s.call(o, r, hi, vec![Value::Codeunit(inst.clone())]));
        self.report.handed_over.truncate(outer);
        self.report.report_running = running;
        called?;
        Ok(true)
    }
}

//! The transaction of a running `[RequestPageHandler]`: its own code has none, so a write or a LockTable of it raises
//! `DB:BWTMissing`; what it starts has one of its own and writes (assumption `request-page-handler-no-transaction`).
//!
//! Own code is the handler and what it calls: a procedure of another codeunit, a subscriber, a table trigger, and the UI handler its
//! Message, Confirm, StrMenu, notification, Hyperlink, Page.Run, Page.RunModal, FilterPageBuilder, session settings or Report.Run
//! reaches. Started are the page's
//! triggers and a TestPage ([`Session::outside_request_handler`]), and a Codeunit.Run, a report and an import, which run in a
//! transaction world of their own (`Tx::tx_world`). Under TransactionModel::AutoRollback the test's transaction stays open, so
//! everything writes. One rule for `Run`, `RunModal` and `RunRequestPage`, with and without TransactionType = Snapshot (corpus PR
//! 2494, ReportRequestHandlerWrites.al; corpus PR 2472, ReportSnapshotWritePlaces.al: Snapshot_Handler_*).
//!
//! The same rule holds for a `[ReportHandler]` that gets a run with the request page (assumption `report-handler-report-kinds`,
//! [`Session::in_report_handler`]).

use crate::transactions::{TxModel, no_transaction_error};
use crate::{Session, Signal};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// The `[RequestPageHandler]` that runs (`ReportState::request_handler`), or a `[ReportHandler]` in its place.
#[derive(Clone, Copy)]
pub(crate) struct RequestHandler {
    /// The report object whose request page it handles, or which it got.
    report: usize,
    /// It is a `[ReportHandler]` that got a run with the request page ([`Session::in_report_handler`]).
    report_handler: bool,
    /// `RunRequestPage` opened the page, not a run of the report.
    pub(crate) run_request_page: bool,
    /// The call stack's length before the handler's frame.
    depth: usize,
    /// The transaction world the handler runs in.
    world: usize,
    /// The handler's code has control, not a page operation it called; never under AutoRollback.
    own_code: bool,
    /// The own code called a static Page.Run or Page.RunModal: the handler of that page is own code too, its triggers are not.
    runs_page: bool,
}

impl RequestHandler {
    /// Marks what says that the handler's own code has no transaction.
    fn assume_no_transaction(&self) {
        assume(Assumption::RequestPageHandlerNoTransaction);
        if self.report_handler {
            assume(Assumption::ReportHandlerReportKinds);
        }
    }
}

impl Session {
    /// Runs the `[RequestPageHandler]` of `report`'s request page through `call`.
    pub(crate) fn in_request_handler_call<T>(
        &mut self,
        report: usize,
        run_request_page: bool,
        call: impl FnOnce(&mut Session) -> T,
    ) -> T {
        let handler = RequestHandler {
            report,
            report_handler: false,
            run_request_page,
            depth: self.call_stack.len(),
            world: self.tx.tx_world,
            own_code: self.tx_model != TxModel::AutoRollback,
            runs_page: false,
        };
        let outer = self.report.request_handler.replace(handler);
        let r = call(self);
        self.report.request_handler = outer;
        r
    }

    /// Runs what a handler starts and what has no transaction world of its own: a page operation, whose triggers write, and an
    /// XmlPort export. `static_page_run`: it is a `Page.Run(id)` or `Page.RunModal(id)` ([`Session::in_page_handler`]).
    pub(crate) fn outside_request_handler<T>(
        &mut self,
        static_page_run: bool,
        body: impl FnOnce(&mut Session) -> T,
    ) -> T {
        let Some(handler) = self.report.request_handler else {
            return body(self);
        };
        self.report.request_handler = Some(RequestHandler {
            own_code: false,
            runs_page: handler.own_code && static_page_run,
            ..handler
        });
        let r = body(self);
        self.report.request_handler = Some(handler);
        r
    }

    /// Runs the `[PageHandler]` or `[ModalPageHandler]` of an open page, with a TestPage parameter: own code of the request page handler
    /// that ran the page (corpus PR 2514, ReportHandlerReachedWrites.al, N5 and N6). A page a trigger or a page action ran, and a
    /// Page-typed handler, are not measured and write as before.
    pub(crate) fn in_page_handler<T>(&mut self, call: impl FnOnce(&mut Session) -> T) -> T {
        let handler = self.report.request_handler;
        if let Some(h) = self.report.request_handler.as_mut().filter(|h| h.runs_page) {
            h.own_code = true;
            h.runs_page = false;
        }
        let r = call(self);
        self.report.request_handler = handler;
        r
    }

    /// The running handler, when its own code runs now.
    fn own_request_handler(&self) -> Option<&RequestHandler> {
        (self.report.request_handler.as_ref()).filter(|h| h.own_code && h.world == self.tx.tx_world)
    }

    /// Whether the own code of a `[RequestPageHandler]` runs now.
    pub(crate) fn in_request_handler(&self) -> bool {
        self.own_request_handler().is_some()
    }

    /// Whether a write now finds no transaction because a handler's own code makes it. In a TryFunction whose result the handler
    /// uses the write raises that error instead (`gate_used_try_write`), unless such writes are allowed. Not marked: what answers as
    /// before (the own code of a `RunRequestPage`'s handler, corpus:"PA Report Contracts"/RequestPage_TableWriteInsideHandler; what
    /// the handler of a report run starts), and [`Session::pinned_handler_write`].
    pub(crate) fn request_handler_refuses_write(&self, method: RecordOp) -> bool {
        let Some(handler) = self.report.request_handler else {
            return false;
        };
        let own = self.in_request_handler();
        let in_try = own && !self.engine.write_in_try_allowed && self.used_try_in_this_world();
        // On `main` the isolated subscriber of a Snapshot report's handler finds no transaction; it writes (corpus PR 2504, A4).
        let snapshot = self.report.report_running.last().is_some_and(|r| r.is_snapshot());
        let as_before = own == handler.run_request_page && !(snapshot && self.isolated_subscriber_in_own_world());
        if in_try || !(as_before || own && self.pinned_handler_write(method, &handler)) {
            handler.assume_no_transaction();
        }
        own && !in_try
    }

    /// The write the corpus pins: an Insert of a record variable in the body of the handler of a static `Report.Run` of a report without a
    /// TransactionType (corpus:"LT AZ Handler Tests"/RequestPageHandler_InsertBeforeOk).
    fn pinned_handler_write(&self, method: RecordOp, handler: &RequestHandler) -> bool {
        let run = &self.report;
        method == RecordOp::Insert
            && !handler.report_handler
            && !self.through_recordref
            && handler.depth + 1 == self.call_stack.len()
            && run.run_bare
            && !run.run_modal
            && !run.run_by_variable
            && run.report_running.last().is_none_or(|r| r.typed_world.is_none())
    }

    /// `LockTable()` by the own code of a handler, on a table that is not temporary.
    pub(crate) fn request_handler_lock_check(&self) -> Result<(), Signal> {
        match self.own_request_handler() {
            Some(handler) if !self.used_try_in_this_world() => handler.assume_no_transaction(),
            _ => return Ok(()),
        }
        Err(no_transaction_error())
    }

    /// The report whose request page the running routine handles, as a TryFunctionWrite error names it: it calls the handler
    /// (`used_try_name.rs`; corpus PR 2494).
    pub(crate) fn request_handler_report(&self) -> Option<String> {
        let handler = self
            .own_request_handler()
            .filter(|h| h.depth + 1 == self.call_stack.len() && !h.report_handler)?;
        let report = &self.engine.program.objects[handler.report];
        Some(format!("Report {} - {}", report.id.unwrap_or_default(), report.name))
    }

    /// Runs the `[ReportHandler]` that takes over a run of `report`. In a request page handler that made the run it is own code of
    /// that one (corpus PR 2523, H4), though the run has a transaction world of its own already. Elsewhere its own code has no
    /// transaction either where `no_transaction`: `report-handler-report-kinds`.
    pub(crate) fn in_report_handler<T>(
        &mut self,
        report: usize,
        no_transaction: bool,
        call: impl FnOnce(&mut Session) -> T,
    ) -> T {
        let outer = self.report.request_handler;
        let world = self.tx.tx_world;
        if let Some(h) = (self.report.request_handler.as_mut()).filter(|h| h.own_code && h.world + 1 == world) {
            h.world = world;
        } else if no_transaction {
            self.report.request_handler = Some(RequestHandler {
                report,
                report_handler: true,
                run_request_page: false,
                depth: self.call_stack.len(),
                world,
                own_code: self.tx_model != TxModel::AutoRollback,
                runs_page: false,
            });
        }
        let r = call(self);
        self.report.request_handler = outer;
        r
    }

    /// Runs the `[HttpClientHandler]`, which no cell measures below a request page handler: it writes as before.
    pub(crate) fn in_http_handler<T>(&mut self, call: impl FnOnce(&mut Session) -> T) -> T {
        self.outside_request_handler(false, call)
    }
}

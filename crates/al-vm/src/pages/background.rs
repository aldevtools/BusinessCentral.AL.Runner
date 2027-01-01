//! Page background tasks under the test client: `CurrPage.EnqueueBackgroundTask`,
//! `TestPage.RunPageBackgroundTask`, `Page.GetBackgroundParameters` and
//! `Page.SetBackgroundTaskResult`. BC's test framework runs the worker synchronously, so the task
//! has completed, and its trigger has run, when the TestPage call that caused it returns (corpus
//! corpus:"Test Page BgTask Tests", header). Every rule cites the corpus test that pins it.
//!
//! Page background tasks under the test client; the worker runs in a child session (own
//! `SessionId()`, fresh SingleInstance state, no manual bindings, its own filter group 1, last error,
//! error collection and count of caught errors, assumptions `bg-task-worker-filter-group-one` and
//! `bg-task-worker-last-error`; al-runner issues 7342, 8670, 8697); a failing worker's error is the
//! test session's last error once it leaves a routine of the test session. Entry points: `BgWorker`,
//! `Session::bg_note_last_error_read` (by `Ctx::last_error`), `bg_note_worker_collection` (by
//! `errorcollect.rs`), `bg_error_left_routine` (by `callstack.rs` `add_leaving_frame`),
//! `bg_catch_keeps_last_error` (by `catch_error`), `bg_worker_without_error` (by
//! `Ctx::session_without_error`, GetLastErrorObject).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::describe::Describe;
use al_builtins::page_op::{PageMethod, PageOp};
use al_builtins::value::Value as V;

/// A worker codeunit that is running for a page background task.
pub(crate) struct BgWorker {
    params: V,
    result: Option<V>,
    /// The test session held a last error when the worker started: what the worker reads of its own last error differs from
    /// what it read before issue 8697, when it shared the test session's (`Session::bg_note_last_error_read`).
    test_had_last_error: bool,
    /// The test session collected errors when the worker started (`Session::bg_note_worker_collection`).
    test_collecting: bool,
    /// The worker runs for a part of the page with code (`code_inserted_coded.rs`), whose worker is the probe's line for line: a
    /// read of a table the test session changed and has not committed is refused (`bg_watched_read`).
    watch: bool,
}

/// The test session's state a worker's child session does not have, kept aside while it runs.
struct ChildParked {
    singletons: std::collections::HashMap<usize, Rc<RefCell<al_builtins::value::Instance>>>,
    si_track: Option<Box<crate::single_track::Track>>,
    bindings: Vec<crate::dispatch::Binding>,
    session_id_override: Option<i32>,
    /// The test session's last error and its collecting scopes (assumption `bg-task-worker-last-error`).
    last_error: AlError,
    error_scopes: crate::errorcollect::Scopes,
    /// The test session's count of caught errors (`caught_errors.rs`): what the worker catches is not counted there.
    caught_errors: u64,
    /// The test session's group 1 filters, kept aside while the worker runs (`Group1Filters::enter_worker`).
    group1: crate::group1_sessions::Filters,
    language: crate::session_language::ParkedLanguage,
}

/// A new dictionary with the entries of `v` (the worker gets its own copy of the parameters).
fn copy_dictionary(v: &V) -> V {
    match v {
        V::Dictionary(d) => V::Dictionary(Rc::new(RefCell::new(d.borrow().clone()))),
        _ => V::Dictionary(Default::default()),
    }
}

impl Session {
    /// `CurrPage.EnqueueBackgroundTask(var TaskId; CodeunitId; [var Parameters]; [Timeout]; [ErrorLevel])`: the task
    /// waits in the queue until the client call that is running ends. A task that succeeds runs the same under every
    /// ErrorLevel (pages/background-tasks/BjNoGuiDialogs.al:86 with Error, EnqueueBackgroundTask_WithHandlers); what the
    /// level changes for a failing worker is in `bg_drain`.
    pub(super) fn bg_enqueue(&mut self, st: &St, args: &mut [Value]) -> Result<Value, Signal> {
        let level = match args.get(4) {
            None => None,
            Some(Value::Option(o, members)) if al_builtins::sysenum::is_page_background_task_error_level(members) => {
                Some(*o)
            }
            Some(other) => {
                return unsupported(format!(
                    "EnqueueBackgroundTask with the ErrorLevel {}",
                    other.describe()
                ));
            }
        };
        let Some(Value::Integer(codeunit)) = args.get(1).cloned() else {
            return unsupported("EnqueueBackgroundTask without a codeunit id");
        };
        // The Timeout (4th argument, or 3rd when the parameters are left out) does not matter to a
        // synchronous run.
        let params = match args.get(2) {
            Some(d @ V::Dictionary(_)) => copy_dictionary(d),
            _ => V::Dictionary(Default::default()),
        };
        // Every enqueue runs its task, also a second one a page part enqueues for the record of its previous enqueue: BC logs a
        // new enqueue and its completion each time OnAfterGetCurrRecord enqueues (pending pin, corpus pull request 1332:
        // pages/background-tasks/BgTaskPartReenqueue.al GoToRecord_TheSameRowTwice, BC 27.5, 28.5 and 29.0; al-runner issue
        // 7576). Microsoft's tests need it (Tests-SCM 137275, 137033, 137285, 137035, 137014; Tests-ERM-Purchase 133772). When
        // TestPage.GoToRecord runs the part's OnAfterGetCurrRecord is a separate rule (same probe file).
        let id = {
            let mut s = st.borrow_mut();
            let id = s.bg_next_id;
            s.bg_next_id += 1;
            s.bg_tasks.push_back((id, codeunit, params, level));
            id
        };
        args[0] = Value::Integer(id);
        // Under a TestPage the task runs at once: its completion trigger has run when this call returns, so a
        // cancel right after it cannot stop it (corpus:"Probe Page Cancel Task":
        // Cancel_RightAfterEnqueue_ReturnsTrue_ButTheTaskHasCompleted: `completed` is logged before the
        // cancel's answer; corpus:"W2 Bg Tests"/CancelPreviousTask_OnRowMove: `done` before `enqueued`).
        // The task runs after the call has stored the id in its `var TaskId` argument, so the completion trigger
        // sees the page variable already set: its TaskId equals the variable the enqueue filled
        // (pages/background-tasks/W2BackgroundTasks.al:QP_CompletedTaskId_AgainstPageVariable_OpenView, page 87144 at :283-332).
        self.pages.bg_drain_after_call = Some(st.clone());
        Ok(Value::Null)
    }

    /// The client runs the page's background tasks before a call on the page returns (corpus
    /// corpus:"Test Page BgTask Tests"/EnqueueBackgroundTask_CompletesBeforeOpenViewReturns). The tasks an
    /// `EnqueueBackgroundTask` call queued run once it wrote its task id back ([`Self::bg_drain_after_call`]).
    pub(super) fn bg_drain_after_page_op(&mut self, st: &St, name: PageMethod) -> Result<(), Signal> {
        if name != PageMethod::EnqueueBackgroundTask {
            self.bg_drain(st)?;
        }
        Ok(())
    }

    /// Runs the tasks an `EnqueueBackgroundTask` call queued, after the call wrote its arguments back.
    pub(crate) fn bg_drain_after_call(&mut self) -> Result<(), Signal> {
        let Some(st) = self.pages.bg_drain_after_call.take() else {
            return Ok(());
        };
        self.bg_drain(&st)
    }

    /// `CurrPage.CancelBackgroundTask(TaskId)`: true for the id of a task this page enqueued, also after it
    /// completed and again on a second call; false for an id nobody enqueued (9999, or 0 before any
    /// enqueue); it raises nothing (corpus:"Probe Page Cancel Task").
    pub(super) fn bg_cancel(&mut self, st: &St, args: &mut [Value]) -> Result<Value, Signal> {
        let Some(Value::Integer(id)) = args.first().cloned() else {
            return unsupported("CancelBackgroundTask without a task id");
        };
        let enqueued = id >= 1 && id < st.borrow().bg_next_id;
        Ok(Value::Boolean(enqueued))
    }

    /// Runs the worker codeunit `codeunit` with `params`: the dictionary it set as its result (empty when it
    /// set none), or the error it raised. Its session may not write to a table of the database (corpus
    /// corpus:"Test Page BgTask Tests"/EnqueueBackgroundTask_WorkerInsert_RefusedByReadOnlySession and
    /// the Modify and Rename arms). It reads the caller's rows, the uncommitted ones too, and is
    /// outside the caller's write transaction (corpus:"Test Page BgTask Tx Tests"): see
    /// `in_write_transaction` and `codeunit_run`. A direct `Commit` and an unguarded `Codeunit.Run`
    /// are not pinned and end the run as unsupported.
    fn bg_run_worker(&mut self, codeunit: i32, params: V, watch: bool) -> Result<Result<V, AlError>, Signal> {
        let engine = self.engine();
        let Some(object) = engine
            .program
            .objects
            .heads()
            .iter()
            .position(|o| o.is_kind(al_ir::ObjKind::Codeunit) && o.id == Some(codeunit as u32))
        else {
            // A codeunit of a dependency app that nothing reached is not compiled (ADR-013); BC has it.
            if engine
                .program
                .objects
                .heads()
                .iter()
                .any(|o| o.is_shell_of(al_ir::ObjKind::Codeunit) && o.id == Some(codeunit as u32))
            {
                return unsupported(format!(
                    "background task of codeunit {codeunit}, which belongs to a dependency app and was not compiled (no code the workspace reaches uses it)"
                ));
            }
            return unsupported(format!(
                "background task of codeunit {codeunit}, which no object declares"
            ));
        };
        let Some(on_run) = engine.program.objects[object]
            .routines
            .iter()
            .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"))
        else {
            return Ok(Ok(V::Dictionary(Default::default())));
        };
        if self.pages.bg_worker.is_some() {
            return unsupported("a background task started from a background task");
        }
        self.pages.bg_worker = Some(BgWorker {
            params,
            result: None,
            test_had_last_error: false,
            test_collecting: false,
            watch,
        });
        self.sync_no_client_test_session();
        let parked = self.bg_enter_child_session();
        let inst = self.instance(object);
        let ran = self.call(object, on_run, inst, Vec::new());
        self.bg_leave_child_session(parked);
        let worker = self.pages.bg_worker.take().expect("the worker is still set");
        self.sync_no_client_test_session();
        // A `Signal::Uncatchable` is no error of the task: no OnPageBackgroundTaskError, the caller gets it, through a
        // TryFunction too (assumption `module-info-read-after-failed-lookup`).
        match ran {
            Ok(_) => Ok(Ok(worker.result.unwrap_or_else(|| V::Dictionary(Default::default())))),
            Err(Signal::Error(e)) => Ok(Err(*e)),
            Err(other) => Err(other),
        }
    }

    /// The worker runs in a child session (al-runner issue 7342; corpus master
    /// corpus:"PBT Child Session Tests", measured on BC 27.5, 28.5 and 29.0): its `SessionId()` is not the test
    /// session's (corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_RunsInOtherSessionThanTest, corpus:"PBT Child Session Tests"/RunPageBackgroundTask_Worker_ChildSessionFacts); its SingleInstance codeunits start empty in every task and what it sets there is
    /// not seen by the test afterwards (corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_DoesNotSeeSingleInstanceStateOfTest, corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_SecondTask_SingleInstanceCounter `1;1;1;`); a manual binding of the test does not answer there
    /// while an automatic subscriber does (corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_ManualBindingOfTestNotApplied, corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_AutomaticSubscriberAnswers, corpus:"PBT Child Session Tests"/RunPageBackgroundTask_Worker_ChildSessionFacts), so a worker that needs the binding fails and raises
    /// OnPageBackgroundTaskError with ErrorCode `Dialog` (corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_WorkerNeedingManualBinding_RaisesErrorTrigger). The Completed and Error triggers run in the test
    /// session (corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_RunsInOtherSessionThanTest, corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_WorkerNeedingManualBinding_RaisesErrorTrigger): the state is put back before they run. Its filters in filter group 1 start empty and end with it
    /// (`group1_sessions.rs`). The database and the transaction stay as they were:
    /// what the worker reads and may not write is pinned by corpus:"Test Page BgTask Tx Tests" and corpus:"Test Page BgTask Tests".
    ///
    /// Its last error and its error collection are its own (corpus PR 1516, pages/background-tasks/BgTaskWorkerLastError.al,
    /// assumption `bg-task-worker-last-error`): it starts with no last error (:266, :280, :292, :426) and outside any
    /// collecting scope (:409, :451, :472, :481, :510); what it catches or clears stays in it (:303, :320, :333, :394); the test
    /// session reads its own again after the task (:303, :333, :437), in the completion and error triggers too (:359, :376).
    /// Its count of caught errors is its own too: a PageHandler whose worker caught an error closes the page as one that
    /// caught nothing (BgTaskWorkerSessionShapes.al:191, :198, :205).
    fn bg_enter_child_session(&mut self) -> ChildParked {
        let id = self.next_background_session_id();
        let last_error = self.park_last_error();
        let collecting = self.collect_error_if_collecting();
        if let Some(w) = self.pages.bg_worker.as_mut() {
            w.test_had_last_error = last_error != AlError::default();
            w.test_collecting = collecting;
        }
        ChildParked {
            singletons: std::mem::take(&mut self.singletons),
            si_track: self.si_track.take(),
            bindings: std::mem::take(&mut self.events.bindings),
            session_id_override: self.session_id_override.replace(id),
            last_error,
            error_scopes: std::mem::take(&mut self.error_scopes),
            caught_errors: std::mem::take(&mut self.caught_errors),
            group1: self.global_group1.enter_worker(),
            language: self.language_enter_worker(),
        }
    }

    /// Puts the test session's state back after a worker ran ([`Session::bg_enter_child_session`]). Where the worker set a
    /// last error of its own, the test session read that one before issue 8697: the reads of the test session's own are
    /// noted.
    fn bg_leave_child_session(&mut self, parked: ChildParked) {
        self.singletons = parked.singletons;
        self.si_track = parked.si_track;
        self.events.bindings = parked.bindings;
        self.session_id_override = parked.session_id_override;
        self.global_group1.leave_worker(parked.group1);
        self.language_leave_worker(
            parked.language,
            al_builtins::assumptions::Assumption::HttpMockedStatusRefused,
        );
        self.error_scopes = parked.error_scopes;
        // A handler's close compares the count from before the handler ran (`caught_errors.rs`); where the worker caught an
        // error, it takes the cell of a handler that caught none, where the shared count took another path.
        if std::mem::replace(&mut self.caught_errors, parked.caught_errors) > 0 && self.ui_state.page_handler_depth > 0
        {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BgTaskWorkerLastError);
        }
        let worker_error = self.unpark_last_error(parked.last_error);
        if worker_error != AlError::default() && worker_error != *self.last_error {
            *self.pages.bg_kept_last_error.borrow_mut() = Some((*self.last_error).clone());
        }
    }

    /// A read of the last error (GetLastErrorText, GetLastErrorCode, GetLastErrorCallStack and the rest of
    /// `Ctx::last_error`) that the worker's own last error decides: a worker's that has set none of its own yet while the test
    /// session held one, or the test session's after a worker set its own, until it changes (the first read of another
    /// error ends it). It runs through the assumption.
    pub(crate) fn bg_note_last_error_read(&self) {
        let in_worker = (self.pages.bg_worker.as_ref()).is_some_and(|w| w.test_had_last_error)
            && *self.last_error == AlError::default();
        let kept = self.pages.bg_worker.is_none() && {
            let mut kept = self.pages.bg_kept_last_error.borrow_mut();
            let same = kept.as_ref() == Some(&*self.last_error);
            if !same {
                *kept = None;
            }
            same
        };
        if in_worker || kept {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BgTaskWorkerLastError);
        }
    }

    /// The code runs in a page background task's worker that has had no error of its own: `GetLastErrorObject` answers null,
    /// as after ClearLastError (BgTaskWorkerLastErrorObject.al:91, :103), where the test session's would refuse. It runs
    /// through the assumption.
    pub(crate) fn bg_worker_without_error(&self) -> bool {
        let fresh = self.pages.bg_worker.is_some() && *self.last_error == AlError::default();
        if fresh {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BgTaskWorkerLastError);
        }
        fresh
    }

    /// An error-collection call of the worker, or a collectible error it raises, while the test session collects: the worker
    /// is outside any collecting scope, where it shared the test session's before issue 8697. It runs through the
    /// assumption.
    pub(crate) fn bg_note_worker_collection(&self) {
        if self.pages.bg_worker.as_ref().is_some_and(|w| w.test_collecting) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BgTaskWorkerLastError);
        }
    }

    /// An error left a routine: a failing worker's error that `RunPageBackgroundTask` raised is the test session's last error
    /// from here on, as any error is when caught (BgTaskWorkerLastError.al:347, an asserterror around a procedure of the test;
    /// :551-:611 by kind; a TryFunction around the call, 8697-bg-worker-last-error of runner PR 8705).
    pub(crate) fn bg_error_left_routine(&mut self) {
        self.pages.bg_task_error_unrecorded = false;
    }

    /// An asserterror catches a failing worker's error right at the `RunPageBackgroundTask` call, before it left a routine of
    /// the test session: the test session keeps its last error, text, code and call stack (BgTaskWorkerLastError.al:640), an
    /// empty one too (:660), whatever the worker's error (:674). It runs through the assumption.
    pub(crate) fn bg_catch_keeps_last_error(&mut self) -> bool {
        if !std::mem::take(&mut self.pages.bg_task_error_unrecorded) {
            return false;
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BgTaskWorkerLastError);
        true
    }

    /// `TestPage.RunPageBackgroundTask(CodeunitId; [var Parameters]; [RunCompletionTriggers])`: runs the
    /// worker now and returns its result dictionary; the worker's error reaches the caller as it is
    /// (corpus:"Test Page BgTask Tests"/RunPageBackgroundTask_ReturnsWorkerResult;
    /// corpus:"Test Page BgTask Tx Tests"/RunPageBackgroundTask_FailingWorker_LeavesCallersWriteTransactionOpen).
    pub(super) fn bg_run_page_task(&mut self, st: &St, args: &mut [Value]) -> Result<Value, Signal> {
        let Some(Value::Integer(codeunit)) = args.first().cloned() else {
            return unsupported("RunPageBackgroundTask without a codeunit id");
        };
        let params = match args.get(1) {
            Some(d @ V::Dictionary(_)) => copy_dictionary(d),
            _ => V::Dictionary(Default::default()),
        };
        let completion = matches!(args.get(2), Some(V::Boolean(true)));
        let results = match self.bg_run_worker(codeunit, params, false)? {
            Ok(r) => r,
            // With the completion triggers, a failing worker runs OnPageBackgroundTaskError, and when that marks the error as
            // handled the call returns without an error (corpus:"W2 Bg Tests"/RunPageBackgroundTask_FailingWorker_WithCompletionTriggers
            // RunPageBackgroundTask_FailingWorker_WithCompletionTriggers, `with_completion|ok` = Yes and the error trigger's log).
            // An error the trigger leaves unhandled, and what the call returns, are not pinned (docs/probes-needed.md): the result
            // is an empty dictionary.
            Err(e) if completion => {
                let id = {
                    let mut s = st.borrow_mut();
                    let id = s.bg_next_id;
                    s.bg_next_id += 1;
                    id
                };
                if !self.bg_error(st, id, &e)? {
                    return unsupported(
                        "RunPageBackgroundTask with completion triggers whose failing worker's error OnPageBackgroundTaskError leaves unhandled (not pinned)",
                    );
                }
                return Ok(V::Dictionary(Default::default()));
            }
            Err(e) => {
                // The error is recorded as the test session's last error once it leaves a routine of the test session
                // (`bg_error_left_routine`), not at an asserterror around this call (`bg_catch_keeps_last_error`).
                self.pages.bg_task_error_unrecorded = true;
                return Err(Signal::Error(Box::new(e)));
            }
        };
        if completion {
            // The task id the completion trigger receives is not pinned: a fresh one (docs/probes-needed.md).
            let id = {
                let mut s = st.borrow_mut();
                let id = s.bg_next_id;
                s.bg_next_id += 1;
                id
            };
            self.bg_completed(st, id, &results)?;
        }
        Ok(copy_dictionary(&results))
    }

    /// `Page.GetBackgroundParameters()` and `Page.SetBackgroundTaskResult(Results)`, called by a worker.
    pub(super) fn bg_static(&mut self, method: PageOp, args: &mut [Value]) -> Result<Value, Signal> {
        let Some(worker) = self.pages.bg_worker.as_mut() else {
            return unsupported(format!("{method} outside a page background task (not pinned)"));
        };
        if method == PageOp::PageGetBackgroundParameters {
            return Ok(copy_dictionary(&worker.params));
        }
        match args.first() {
            Some(d @ V::Dictionary(_)) => {
                worker.result = Some(copy_dictionary(d));
                Ok(Value::Null)
            }
            other => unsupported(format!("Page.SetBackgroundTaskResult with {}", other.describe())),
        }
    }

    /// Runs the page's `OnPageBackgroundTaskCompleted(TaskId, Results)`, if it has one, then the same trigger of each page
    /// extension that declares it, for every task the page or an extension enqueued (corpus:"LT UJ Page Ext Bg Tests"
    /// UJ_PageExt_BgTask_Completed, corpus branch al-runtime-rs-staging-uj 1dc037a8).
    fn bg_completed(&mut self, st: &St, id: i32, results: &V) -> Result<(), Signal> {
        // Pinned by corpus:"LT UJ Page Ext Bg Tests" (was assumption `pageext-background-task-triggers`).
        if self.declares(st, "onpagebackgroundtaskcompleted")
            || self.ext_declares(st, &["onpagebackgroundtaskcompleted"])
        {
            self.page_trigger(
                st,
                "onpagebackgroundtaskcompleted",
                vec![Value::Integer(id), copy_dictionary(results)],
            )?;
        }
        Ok(())
    }

    /// Whether page `st` belongs to a page of the page-with-code shape with other code (`CodedObjects::Extra`) on its steps.
    fn coded_extra_task(&self, st: &St) -> bool {
        let (root, _) = Self::tree_root(st);
        let r = root.borrow();
        r.coded_line != super::state::CodedLine::Off && r.coded_objects == super::state::CodedObjects::Extra
    }

    /// Runs the tasks the page enqueued, oldest first, each to its end: the completion trigger gets the
    /// worker's result, the error trigger its error. An error nobody marks as handled in
    /// `OnPageBackgroundTaskError` tears the page down, and what the caller sees is the closed page,
    /// not the worker's text (corpus:"Test Page BgTask Tests"/EnqueueBackgroundTask_HandledErrorDoesNotPropagate,
    /// EnqueueBackgroundTask_UnhandledErrorPropagates). Whether a task still waiting is cancelled when
    /// the page moves to another row is not pinned (docs/probes-needed.md): all of them run.
    pub(super) fn bg_drain(&mut self, st: &St) -> Result<(), Signal> {
        loop {
            let next = st.borrow_mut().bg_tasks.pop_front();
            let Some((id, codeunit, params, level)) = next else {
                return Ok(());
            };
            if !st.borrow().open {
                return unsupported("a background task queued on a page that closed before it ran (not pinned)");
            }
            // A page of the shape of the page with code runs other code: its worker's reads go through the query cache as every
            // worker's do (assumption `background-task-query-cache`, BgTaskQueryCache.al); ListNewLineExtraCodeCodedPage.al's
            // worker counts the rows the table field wrote and BC answers them (`U.DONE(2)`).
            let watch = {
                let (root, _) = Self::tree_root(st);
                root.borrow().coded_line != super::state::CodedLine::Off
            } && !self.coded_extra_task(st);
            // On that page the cells' completion and error triggers set what the part shows, and ask no refresh
            // (ListNewLineExtraCodeCodedTaskError.al:567, :578): a trigger that calls CurrPage.Update is not measured.
            let extra = self.coded_extra_task(st);
            match self.bg_run_worker(codeunit, params, watch)? {
                Ok(results) => {
                    let asked = st.borrow().refresh.asked_by_update();
                    let next_id = st.borrow().bg_next_id;
                    let r = self.bg_completed(st, id, &results);
                    if extra {
                        self.coded_extra_task_end(st, asked, next_id)?;
                    }
                    self.torn_down_on_error(st, r)?;
                }
                // A failing worker under ErrorLevel Ignore: the error trigger runs, and the page stays open even though the
                // trigger did not mark the error as handled (corpus:"W2 Bg Tests"/ErrorLevel_Ignore,
                // `open|ok` = Yes, `log` = `error(id=n,row=L1,handled_in=false);`). On the measured Extra shape the same
                // dispatch as its default-level error arm first refuses a worker or trigger error kind outside the cells
                // (review of al-runner PR 8840, 19:11Z).
                Err(e) if level == Some(2) => {
                    if extra {
                        let asked = st.borrow().refresh.asked_by_update();
                        let next_id = st.borrow().bg_next_id;
                        self.coded_extra_error(st, id, &e, asked, next_id)?;
                    } else {
                        self.bg_error(st, id, &e)?;
                    }
                }
                // Under Error or Warning given as an argument, what a failing worker does to the page is not pinned
                // (docs/probes-needed.md).
                Err(_) if level.is_some() => {
                    return unsupported(
                        "a failing worker of a background task enqueued with ErrorLevel Error or Warning (not pinned)",
                    );
                }
                Err(e) => {
                    let asked = st.borrow().refresh.asked_by_update();
                    let next_id = st.borrow().bg_next_id;
                    let handled = match extra {
                        true => self.coded_extra_error(st, id, &e, asked, next_id)?,
                        false => self.bg_error(st, id, &e)?,
                    };
                    // A task a card enqueued while OpenView reads its first row (from OnAfterGetCurrRecord) whose error nobody handles: OpenView
                    // raises the worker's own text, its code with `:TargetInvocation` added (pages/lt-uj-outside-leads/
                    // corpus:"LT UJ Page Ext Bg Tests" UJ_PageExt_BgTask_Error_Unhandled_Base and _Ext, corpus branch al-runtime-rs-staging-uj
                    // 1dc037a8: `worker failed for base-fail`, `Dialog:TargetInvocation`).
                    let opening_view_card = {
                        let s = st.borrow();
                        s.open_read && s.mode == PageMode::View
                    } && self.is_card(st);
                    if !handled && opening_view_card {
                        // Pinned by corpus:"LT UJ Page Ext Bg Tests" (was assumption `pageext-background-task-triggers`).
                        st.borrow_mut().bg_tasks.clear();
                        let mut e = e;
                        e.code = format!("{}:TargetInvocation", e.code);
                        return Err(Signal::Error(Box::new(e)));
                    }
                    if !handled && self.coded_extra_task(st) {
                        // A page of the page-with-code shape whose part leaves its task's error unhandled at the refresh of the
                        // first SetValue: the worker's own text reaches the test with the code of the client's abort, and the page
                        // is gone (ListNewLineExtraCodeCodedTaskError.al:589, `Task failed`, `ClientPageAbort:FormAbort`). A later
                        // call on it, its close after a handler caught the error, and the error at any other step (the open's
                        // blank record) are refused (review of al-runner PR 8840, 01:32Z).
                        st.borrow_mut().bg_tasks.clear();
                        let (root, _) = Self::tree_root(st);
                        // The refresh of the landing, not the parts' read of the blank line at the start of the same
                        // SetValue (review of al-runner PR 8840, 07:30Z).
                        let landed = root.borrow().coded_line == super::state::CodedLine::Landed;
                        root.borrow_mut().forget_code_inserted_line();
                        let first_set_value = landed
                            && matches!(
                                Self::test_calls(&root).as_deref(),
                                Some([TestCall::Page(PageMethod::New), TestCall::Write(_)])
                            );
                        if !first_set_value {
                            return unsupported(
                                "a page background task's error its part leaves unhandled on a List page of the page-with-code \
                                 shape, at a step other than the first SetValue (not measured)",
                            );
                        }
                        root.borrow_mut().coded_line = super::state::CodedLine::Failed;
                        let mut e = e;
                        e.code = "ClientPageAbort:FormAbort".into();
                        return Err(Signal::Error(Box::new(e)));
                    }
                    if !handled {
                        st.borrow_mut().bg_tasks.clear();
                        self.mark_closed(st);
                        return Err(error(NOT_OPEN));
                    }
                }
            }
        }
    }

    /// The error trigger of a task on a page of the page-with-code shape with other code (`CodedObjects::Extra`) gets worker
    /// error `e`: the cells' worker raises an AL `Error` with a text, and their trigger raises none
    /// (ListNewLineExtraCodeCodedTaskError.al:578, :589). A worker's run-time error and an error the trigger raises itself are
    /// not measured, and refused (deferred by the review of al-runner PR 8840, 07:30Z; docs/probes-needed.md).
    fn coded_extra_error(&mut self, st: &St, id: i32, e: &AlError, asked: bool, next_id: i32) -> Result<bool, Signal> {
        // No task fails in the cells of the pages beside the joined Visible: their error trigger is measured only declared
        // (ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al, the corpus follow-up of pull
        // request 1908, corpus pull request 1935, merged at e577c0578, not pinned yet, :29-:30 "Not measured").
        let (root, _) = Self::tree_root(st);
        if self.coded_joined_beside(&root)?.is_some() {
            return self.coded_extra_refused(
                st,
                "a page background task that failed on a List page of corpus pull request 1908 or its follow-up, beside an \
                 action Visible joined (not measured)",
            );
        }
        if !super::page_run_close::error_with_text(e) {
            return self.coded_extra_refused(
                st,
                "a page background task whose worker failed with a run-time error, on a List page of the page-with-code shape \
                 (not measured)",
            );
        }
        let result = self.bg_error(st, id, e);
        self.coded_extra_task_end(st, asked, next_id)?;
        match result {
            Err(Signal::Error(_)) => self.coded_extra_refused(
                st,
                "a page background task's error trigger that raised an error of its own, on a List page of the page-with-code \
                 shape (not measured)",
            ),
            r => r,
        }
    }

    /// After a task's completion or error trigger on a page of the page-with-code shape with other code: the cells' triggers set
    /// what the part shows, ask no refresh and enqueue no task (ListNewLineExtraCodeCodedTaskError.al:567, :578). A trigger that
    /// called CurrPage.Update (not `asked` before it ran), or enqueued a task (the page's next task id moved past `next_id`;
    /// that task ran at its enqueue, `bg_drain_after_call`), is refused. The drain calls this immediately after each
    /// completion or error trigger returns, before the trigger's result decides the task outcome.
    fn coded_extra_task_end(&mut self, st: &St, asked: bool, next_id: i32) -> Result<(), Signal> {
        if !asked && st.borrow().refresh.asked_by_update() {
            return self.coded_extra_refused(
                st,
                "a page background task's completion or error trigger called CurrPage.Update on a List page of the page-with-code \
                 shape (not measured)",
            );
        }
        if st.borrow().bg_next_id > next_id {
            return self.coded_extra_refused(
                st,
                "a page background task's completion or error trigger enqueued another task on a List page of the page-with-code \
                 shape (not measured)",
            );
        }
        Ok(())
    }

    /// Refuses a step of a page background task on a page of the page-with-code shape, the new line forgotten.
    fn coded_extra_refused<T>(&self, st: &St, what: &'static str) -> Result<T, Signal> {
        st.borrow_mut().forget_code_inserted_line();
        unsupported(what)
    }

    /// Runs `OnPageBackgroundTaskError(TaskId, ErrorCode, ErrorText, ErrorCallStack, var IsHandled)` of the page, then of each
    /// page extension that declares it, each one getting the IsHandled the one before left (pages/lt-uj-outside-leads/
    /// corpus:"LT UJ Page Ext Bg Tests" UJ_PageExt_BgTask_Error_Handled: `ext error ... handled=Yes` after the page marked it handled), and
    /// answers what the last one left in `IsHandled`.
    fn bg_error(&mut self, st: &St, id: i32, e: &AlError) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let own = page
            .triggers
            .iter()
            .find(|(n, _)| n == "onpagebackgroundtaskerror")
            .map(|(_, r)| (object, *r, None));
        let exts = page
            .ext_triggers
            .iter()
            .filter(|(n, _, _)| n == "onpagebackgroundtaskerror")
            .map(|(_, ext, r)| (*ext, *r, Some(*ext)));
        let routines: Vec<(usize, usize, Option<usize>)> = own.into_iter().chain(exts).collect();
        if routines.is_empty() {
            return Ok(false);
        }
        // Pinned by corpus:"LT UJ Page Ext Bg Tests" (was assumption `pageext-background-task-triggers`).
        al_builtins::native::refuse_unpinned(e, "OnPageBackgroundTaskError")?;
        // The trigger may read the code alone, so a text that is not pinned is marked here, never refused.
        e.mark_text();
        let mut handled = false;
        for (obj, routine, ext) in routines {
            let inst = match ext {
                None => st.borrow().instance.clone().expect("open page"),
                Some(_) => self.owner_instance(st, ext),
            };
            let args = vec![
                Value::Integer(id),
                Value::Text(e.code.clone().into()),
                Value::Text(e.message.clone().into()),
                Value::Text(e.call_stack.clone().into()),
                Value::Boolean(handled),
            ];
            let (_, finals) = self.call(obj, routine, inst, args)?;
            self.end_page_call(st);
            handled = matches!(finals.get(4), Some(Value::Boolean(true)));
        }
        Ok(handled)
    }

    /// The error a write by a background task worker raises: the session is read-only. Only the
    /// pinned writes have a text (corpus:"Test Page BgTask Tests", the three
    /// `..._RefusedByReadOnlySession` arms; pages/background-tasks/W2BackgroundTasks.al:487-496 Worker_Delete).
    pub(crate) fn bg_refuse_write(&self, table: usize, method: &str) -> Result<(), Signal> {
        if self.pages.bg_worker.is_none() {
            return Ok(());
        }
        if !matches!(method, "Insert" | "Modify" | "Rename" | "Delete") {
            return unsupported(format!(
                "{method} in a page background task (the refusal text is not pinned)"
            ));
        }
        let o = &self.engine.program.objects[table];
        Err(self.bg_read_only_error(crate::object_ids::declared_id(o.id)?, &o.name, o.app, method))
    }

    /// `Sorry, the current permissions prevented the action. (TableData <id> <name> <method>: <app>)`, code
    /// `DB:ReadOnlySession` for Insert (corpus:"LT CN BgTask Iso"/BgTask_RecordInsert_Control), Modify
    /// (corpus:"LT AO TestPage Probes"/Bg_ModifyShownRow) and Delete (pages/background-tasks/W2BackgroundTasks.al:487-496). The code of a
    /// refused Rename is not pinned: it carries the unpinned mark.
    pub(crate) fn bg_read_only_error(&self, id: u32, name: &str, app: u32, method: &str) -> Signal {
        let app = self
            .engine
            .program
            .apps
            .get(app as usize)
            .map(|a| a.name.clone())
            .unwrap_or_default();
        let code = match method {
            "Insert" | "Modify" | "Delete" => "DB:ReadOnlySession",
            _ => al_builtins::native::UNPINNED_ERROR,
        };
        crate::transactions::al_error_code(
            &format!("Sorry, the current permissions prevented the action. (TableData {id} {name} {method}: {app})"),
            code,
        )
    }

    /// The calls inside a worker whose transaction effect is not pinned: a direct `Commit` and an
    /// unguarded `Codeunit.Run` (the corpus pins the guarded run only).
    pub(crate) fn bg_refuse_transaction_call(&self, what: &str) -> Result<(), Signal> {
        if self.pages.bg_worker.is_some() {
            return unsupported(format!(
                "{what} in a page background task (not pinned: testpage/TestPageBgTaskTx_Tests.al pins only the guarded Codeunit.Run)"
            ));
        }
        Ok(())
    }

    /// A read of a page background task's worker on the page with code (`BgWorker::watch`), before it runs. BC answers a worker's
    /// read from a query cache its background sessions share: the same read after the test session changed the table without
    /// committing gets the earlier answer (pages/background-tasks/BgTaskQueryCache.al:367 Get, :641 and :658 FindFirst, :675
    /// Count), also when only the test session read it before its change (:500); with no change of the table since the last
    /// commit it reads the rows as they are, since a commit of a change ends the entry (:430, :823, :845). Corpus pull request
    /// 1457, merged, not pinned yet. The runtime reads the rows as they are, so a read of a table that changed in the open
    /// transaction is refused (also a first read, which BC answers as it is, :411); every other read runs.
    pub(crate) fn bg_watched_read(&self, method: al_builtins::record_op::RecordOp, rec: &Rec) -> Result<(), Signal> {
        use al_builtins::record_op::RecordOp as R;
        if !self.pages.bg_worker.as_ref().is_some_and(|w| w.watch) || rec.borrow().temporary {
            return Ok(());
        }
        let reads = matches!(
            method,
            R::Next
                | R::Find
                | R::CalcFields
                | R::Get
                | R::GetBySystemId
                | R::CalcSums
                | R::Count
                | R::CountApprox
                | R::FindFirst
                | R::FindLast
                | R::FindSet
                | R::IsEmpty
        );
        if !reads {
            return Ok(());
        }
        let table = self.table(rec)?;
        let cx = self.cx_for(rec, &table)?;
        if self.store.table_changed(&cx, &table) {
            return unsupported(
                "a page background task of a List page with code and FactBoxes read a table the test session changed and has not \
                 committed: BC may answer it from the query cache its background sessions share (not pinned)",
            );
        }
        Ok(())
    }
}

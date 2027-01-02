//! `StartSession` under Disabled test isolation (al-runner issue 5609). BC starts a background session there; what the
//! probes measure is that it starts, gets a positive id, ends within the starting test's wait (`Session.IsSessionActive`
//! then answers false) and that what it wrote is committed and seen by the starting test and the later ones
//! (codeunits/run-onrun/RqIsolationModes.al:101-128 with RQ_D03/RQ_D04 at :585-614, BC 28 and later;
//! corpus:"LT SD Isol StartSession"/S1_RemovesTheSessionRow, corpus:"LT SD Isol StartSession"/S2_StartSessionInATest, corpus:"LT SD Isol StartSession"/S3_NextTestSeesTheSessionRow, runners 61304 and 61305).
//!
//! The runtime runs the session's codeunit to its end inside the call, on this `Session` with the state of a new session
//! swapped in: no SingleInstance codeunits, no manual subscriptions, no handler functions, no filters of the global
//! filter group, no last error, a transaction of its own and its own id. Whatever no probe measures is refused: a start
//! while the starting session holds an uncommitted write or a lock (whether the new session waits, and what it sees), a
//! start into another company, a record with filters of another filter group or another key or order, a session that
//! waits with Sleep or still runs at its Timeout, an error in the new session other than the one `Session::failed_session_served`
//! lists, and a session its codeunit starts that fails or gets a record or a Timeout. Its UI calls are refused as UI outside a
//! test method. What it reads of WorkDate, GlobalLanguage, GuiAllowed, CurrentClientType and ApplicationArea:
//! assumption `started-session-host-values`.
//!
//! A started session may start one too, from a company-open subscriber or from its codeunit, up to BC's limit of 13 sessions below
//! the test session (`MAX_SESSION_DEPTH`, assumption `started-session-chain`). Each has a call depth of its own (`Chain`).
//!
//! A session that fails with an `Error` keeps what it committed and loses its writes since its last Commit
//! (`Session::failed_session_served`).
//!
//! A temporary record, filters, marks and unsaved field values are handed over as Y30 measured on BC 29 (probe branch
//! al-runtime-rs-probe-y30-session, session/lt-y30-startsession-isol-disabled/Y30StartSessionIsolDisabled.al).

use super::*;
use crate::sequence_start::RollbackBy;
use crate::started_open::{Opened, StartForm};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::ids;
use al_builtins::native::{ChainEnd, RaisedBy, unpinned_error_for};
use al_builtins::record_op::RecordOp;

/// A kind of write in a session `StartSession` started.
#[derive(Clone, Copy)]
pub(crate) enum BgWrite {
    Insert,
    Modify,
    Rename,
    Delete,
    ModifyAll,
    DeleteAll,
    Truncate,
    /// The row of a scheduled task: `TaskScheduler.CreateTask` and `CancelTask`.
    Task,
}

/// The written table, as far as the cells tell tables apart.
#[derive(Clone, Copy)]
enum BgTable {
    /// An ordinary database table: an app's table with no `TableType` other than Normal.
    App,
    RecordLink,
    /// A system table such as Company, User or a profile setting, an external or CRM table.
    Other,
}

impl BgWrite {
    fn of(method: RecordOp) -> Option<Self> {
        Some(match method {
            RecordOp::Insert => Self::Insert,
            RecordOp::Modify => Self::Modify,
            RecordOp::Rename => Self::Rename,
            RecordOp::Delete => Self::Delete,
            RecordOp::ModifyAll => Self::ModifyAll,
            RecordOp::DeleteAll => Self::DeleteAll,
            RecordOp::Truncate => Self::Truncate,
            _ => return None,
        })
    }

    /// Whether a cell shows what a failed session leaves of this write. The app tables: BgSessionMatrix.al (corpus PR 2471).
    /// Record Link: the direct Insert, Modify, Delete, ModifyAll and DeleteAll cells and the cells of linked rows in
    /// BgSessionRecordLink.al (same PR); the commit controls of its Truncate and Rename cells show no effect of the statement, so those two are not measured.
    fn measured_on(self, table: BgTable) -> bool {
        use BgTable::{App, Other, RecordLink};
        match (self, table) {
            (Self::Task, App | RecordLink | Other) => true,
            (Self::Insert | Self::Modify | Self::Delete | Self::ModifyAll | Self::DeleteAll, App | RecordLink) => true,
            (Self::Rename | Self::Truncate, App) => true,
            (Self::Rename | Self::Truncate, RecordLink) => false,
            (
                Self::Insert
                | Self::Modify
                | Self::Delete
                | Self::ModifyAll
                | Self::DeleteAll
                | Self::Rename
                | Self::Truncate,
                Other,
            ) => false,
        }
    }
}

/// How deep a chain of sessions that start each other gets below the test session, through company-open subscribers and through
/// the codeunits of the sessions, also when a starter has ended (corpus-pr2924:"LT SCH Tests"/StartSession_ChainOfThirteen_LastAnswersFalse,
/// corpus-pr2924:"LT SCH Tests"/StartSession_ChainOfOnRun_Thirty, corpus-pr2924:"LT SCH Tests"/StartSession_StarterEnded_StillCounts).
const MAX_SESSION_DEPTH: u32 = 13;

/// The code of the error of a StartSession call past [`MAX_SESSION_DEPTH`] (corpus-pr2924:"LT SCH Tests"/StartSession_ChainOfThirteen_LastAnswersFalse).
const TOO_DEEP_CODE: &str = "19@1439";

/// The error of a StartSession statement whose session did not open its company because a chain got too deep: that it raises is
/// measured (corpus-pr2924:"LT SCH Tests"/StartSession_StatementOnOpen_Thirteen). Its text and code are where the cells catch it
/// only: `Session::caught_not_opened` puts them in.
fn did_not_open() -> Signal {
    Signal::Error(Box::new(AlError {
        raised_by: ended_chain(ChainEnd::NotOpened),
        ..unpinned_error_for("started-session-statement-did-not-open")
    }))
}

fn ended_chain(end: ChainEnd) -> RaisedBy {
    RaisedBy {
        chain_end: Some(end),
        ..Default::default()
    }
}

/// Where the running session is in the chain of sessions that started each other.
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct Chain {
    /// The test session is 0, a session it starts 1, and so on.
    depth: u32,
    /// The id of the session that started the first of them (`None`: the running session is that one): the ids of all of them
    /// count from it ([`Session::next_background_session_id`]).
    first: Option<i32>,
    /// The AL calls its starters have open (`Session::depth` at its start): a session has the call depth `MAX_CALL_DEPTH` of its
    /// own (corpus-pr2924:"LT SCH Tests"/StartSession_SessionTwelve_Recurses900).
    pub(crate) calls_before: usize,
}

/// What the starting session keeps aside while the new one runs ([`Session::park_session`]).
pub(crate) struct Parked {
    singletons: std::collections::HashMap<usize, Rc<RefCell<Instance>>>,
    si_track: Option<Box<crate::single_track::Track>>,
    bindings: Vec<dispatch::Binding>,
    page_held: Vec<crate::page_held_bindings::PageHeld>,
    global_group1: group1_sessions::Filters,
    last_error: AlError,
    session_id_override: Option<i32>,
    ui_scope: Option<ui::UiScope>,
    tx: TxState,
    tx_model: TxModel,
    in_test_codeunit: bool,
    test_object: Option<usize>,
    hub_disabled: bool,
    isolation_from_hub: bool,
    error_scopes: errorcollect::Scopes,
    request_handler: Option<crate::reports::request_handler::RequestHandler>,
    /// The starting session opens the company; the new session does not (`Session::opening_company`).
    opening_company: bool,
    /// The new session starts with the starter's WorkDate and GlobalLanguage and with no application area
    /// ([`Session::started_host_value`]).
    work_date: Option<i32>,
    language: crate::session_language::ParkedLanguage,
    /// `Session::application_areas` and `Session::login_areas`.
    areas: (String, Option<crate::login_areas::LoginAreas>),
}

/// What decides the end of a failed session `StartSession` started: whether it called something no cell measured, and the
/// numbers it took with `NumberSequence.Next` or `Range`. When the session then fails they stay taken, while its rows are
/// gone: S05, S06 and S07 of BgSessionBoundaries.al (corpus-pr2405:"TxB Session Tests", assumption
/// `failed-session-number-stays`), wherever the call stands among the session's writes and Commits. The shape: a sequence
/// that existed before the session, with no step of the starter open.
#[derive(Debug, Default)]
pub(crate) struct BgNotes {
    /// The session called something whose end in a failed session no cell measured.
    pub(crate) unmeasured: bool,
    /// The test started the session with no Timeout, and with no Record or a plain one, while it held no write.
    call_measured: bool,
    /// The media objects as they were at the session's start.
    media_at_start: std::collections::HashSet<[u8; 16]>,
    /// The starting session had inserted, restarted or deleted a sequence and not committed.
    starter_step_open: bool,
    /// The sequences (company, name).
    taken: std::collections::BTreeSet<(String, String)>,
    /// [`Session::bg_other_rollbacks`] when the session took the first of them.
    taken_at: Option<u64>,
    /// The rollbacks a taken number stays over: of failed guarded `Codeunit.Run` calls, and of the session's own run.
    stays_rollbacks: u64,
    /// The last rollback was of a run that failed at its own commit (a deferred duplicate Insert).
    last_rollback_of_commit: bool,
    /// The last stopped transaction's error of the session was a guarded `Codeunit.Run`'s (cells N01-N03 and N05 of
    /// BgSessionMatrix.al, corpus-pr2471:"SES BgMx Tests").
    stopped_by_guarded_run: std::cell::Cell<bool>,
    /// The media objects and MediaSet members as they were at the session's start or at its last Commit.
    media_committed: std::collections::HashSet<[u8; 16]>,
    sets_committed: MediaSets,
    /// The (set, member) of each `MediaSet` import since then.
    set_imports: Vec<([u8; 16], [u8; 16])>,
}

type MediaSets = std::collections::HashMap<[u8; 16], Vec<[u8; 16]>>;

impl Session {
    /// Runs codeunit `codeunit` in a new session to its end and commits what it wrote; the new session's id (see the
    /// module documentation for what is refused).
    pub(crate) fn start_background_session(
        &mut self,
        codeunit: i32,
        record: Option<Value>,
        timeout_ms: Option<i64>,
    ) -> Result<i32, Signal> {
        let refuse = |why: &str| {
            Err(Signal::unsupported(format!(
                "StartSession under Disabled test isolation: {why} (not pinned)"
            )))
        };
        let value_used = self.ret_used;
        self.started_open.unopened = None;
        self.started_open.open_error = None;
        // A company-open subscriber of a started session starts one: LT COS Tests, cells NONE.SESSION (`started_open.rs`).
        let from_open = self.background_session && self.opening_company;
        // Its codeunit does: corpus-pr2924:"LT SCH Tests", the ChainOfOnRun cells.
        let from_codeunit = self.background_session && !self.opening_company;
        if self.pages.bg_worker.is_some() {
            return refuse("a session started from a background task");
        }
        let plain_call = record.is_none() && timeout_ms.is_none();
        if from_codeunit && !plain_call {
            return refuse("a record or a Timeout handed over by the codeunit of a started session");
        }
        const HELD: &str = "a start while the starting session holds an uncommitted write or a lock";
        let mut held = None;
        let pending = self.in_write_transaction()? || !self.tx.open.locked_tables.is_empty();
        if self.started_open.chain.depth == MAX_SESSION_DEPTH {
            return match plain_call && !pending {
                true => self.refuse_deeper_session(value_used),
                false => {
                    refuse("a start past the depth of a chain with a record, a Timeout, an uncommitted write or a lock")
                }
            };
        }
        if from_codeunit {
            assume(Assumption::StartedSessionChain);
        }
        if pending {
            if from_open && value_used && plain_call {
                held = self.hold_open_tx();
            }
            if held.is_none() {
                return refuse(HELD);
            }
        }
        let mut plain_record = false;
        let no_record = record.is_none();
        let record = match record {
            None => None,
            Some(Value::Record(rc)) => {
                let r = rc.borrow();
                let shaped = r.temporary || !r.filters.is_empty() || !r.marks.is_empty() || r.marked_only;
                // Measured with filters of the standard filter group only, on the primary key in ascending order.
                if shaped
                    && (r.filter_group != 0
                        || r.filters.iter().any(|f| f.group != 0)
                        || r.key != 0
                        || r.adhoc.is_some()
                        || !r.ascending
                        || r.field_descending != 0)
                {
                    return refuse(
                        "a temporary record, or one with filters or marks, handed to the session with filters of another filter group or another key or order",
                    );
                }
                plain_record = !shaped;
                drop(r);
                let copy = self.record_by_value_unmeasured(&rc, al_builtins::marks::Transfer::ByValueParam);
                // A temporary record hands over a temporary record with all the caller's rows and its current row; the
                // caller keeps its rows. Filters, marks with MarkedOnly and values not yet saved are handed over (corpus
                // probe branch al-runtime-rs-probe-y30-session, session/lt-y30-startsession-isol-disabled/
                // Y30StartSessionIsolDisabled.al: Y30_StartSession_TemporaryRecord, _RecordWithFilters, _RecordWithMarks,
                // measured on BC 29). The temporary rows are a copy: the sessions share no memory.
                if shaped {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::StartSessionRecordHandedOver,
                    );
                }
                if let Value::Record(c) = &copy
                    && let Some(to) = c.borrow().temp_id.as_ref().map(|t| t.id())
                {
                    self.note_row_code_read();
                    let rows = self.store_for(&rc)?.clone();
                    self.temps.insert(to, rows);
                    if let Some(from) = rc.borrow().temp_id.as_ref().map(|t| t.id()) {
                        self.assumed_values_stored.copy_table(from, to);
                    }
                }
                Some(copy)
            }
            Some(other) => {
                return refuse(&format!("a {} handed to the session", crate::value_kind(&other)));
            }
        };
        let id = self.next_background_session_id();
        let first = self.first_session_id();
        let starter_step_open = self.sequence_step_open();
        let in_test_method = self.ui_state.scope.is_some();
        let parked = self.park_session(Some(id));
        let starter_in_background = std::mem::replace(&mut self.background_session, true);
        let starter_chain = self.started_open.chain;
        self.started_open.chain = Chain {
            depth: starter_chain.depth + 1,
            first: Some(first),
            calls_before: self.depth,
        };
        let starter_notes = std::mem::take(&mut self.background_notes);
        let starter_asks = self.started_open.asks;
        let starter_asked = std::mem::take(&mut self.started_open.asked);
        // A session's run is no run of the test: no cell of `runner_rollback::statements_kept` starts a session.
        self.runner_log_other_step(crate::storage_checkpoint::NotKept::SessionStart);
        // A failed open of a statement call is measured for the end of a chain: in a company-open subscriber, where it goes up
        // the chain, and in the test itself, which gets the error.
        // Any other error is measured for the test's own statement only.
        let form = match (value_used, starter_in_background) {
            (true, _) => StartForm::Function,
            (false, false) if in_test_method => StartForm::OfTest,
            (false, true) if !from_open => StartForm::OfCodeunit,
            (false, _) => StartForm::ChainEndOnly,
        };
        let opened = self.run_started_open(form);
        self.started_codeunit_language();
        self.started_open.failed = opened == Opened::Failed;
        // Only the session that the test starts goes on without its subscribers, as on a runner that raises to none.
        let unserved = opened == Opened::NotServed && (starter_in_background || self.works_elsewhere());
        // What decides the end of the codeunit starts after the open: a subscriber's write or Sleep is not the codeunit's.
        self.background_measured_at = self.store.mutations();
        let media_before: std::collections::HashSet<_> = self.media.objects.borrow().keys().copied().collect();
        self.background_notes = BgNotes {
            call_measured: timeout_ms.is_none()
                && (plain_record || no_record)
                && !starter_in_background
                && held.is_none(),
            media_at_start: media_before.clone(),
            media_committed: media_before,
            sets_committed: self.media.sets.borrow().clone(),
            starter_step_open,
            ..Default::default()
        };
        let mut args = vec![Value::Integer(codeunit)];
        args.extend(record);
        // The guarded form: the run is a transaction of its own and commits when it succeeds.
        let started_at = self.waited_ms;
        let slept_before = self.slept_in_test;
        let ran = match self.started_open.failed || unserved {
            true => Ok(Value::Boolean(false)),
            false => self.codeunit_run(ids::CODEUNIT_RUN_3, None, &args, true),
        };
        // The session's time is what it waited (Sleep) and the clock steps of its reads: its code takes no time.
        // A Timeout of 0 or less does not stop a session that ends by itself; one that waits is refused below.
        let reached_timeout = timeout_ms.is_some_and(|t| t > 0 && self.waited_ms - started_at >= t);
        let failed = !matches!(ran, Ok(Value::Boolean(true)));
        if failed {
            // An uncatchable end rolls nothing back inside the run, so the last rollback there is an earlier one.
            if matches!(ran, Ok(Value::Boolean(false))) {
                self.bg_own_run_returned_false();
            }
            // Before the rollback below, which is the session's own and not one it went on after.
            let numbers_stay = self.bg_numbers_stay();
            self.background_notes.unmeasured |= !numbers_stay;
            if self.writes_pending() {
                self.rollback_failed_run();
            }
        }
        // The guarded run caught the session's error: it is the session's last error, which the starting session's replaces below.
        let session_error = self.park_last_error();
        if failed {
            self.bg_drop_uncommitted_media();
        }
        // A write that no site of `bg_write_done` took in is one no cell measured (an allow list: the kinds of write the matrix
        // BgSessionMatrix.al runs are the ones that note themselves; every other write of the store is unmeasured).
        self.bg_write_check();
        let held_measured = held.is_none_or(|h| {
            self.put_back_open_tx(h) && opened == Opened::Ran && matches!(ran, Ok(Value::Boolean(true)))
        });
        self.background_session = starter_in_background;
        self.started_open.chain = starter_chain;
        // Its codeunit may have started one that did not open.
        self.started_open.failed = opened == Opened::Failed;
        self.started_open.unopened = self.started_open.failed.then_some(id);
        // How a session that started one ends when it fails is not measured. The starter gets these notes back at the end: the
        // new session's decide its end.
        let starter_notes = BgNotes {
            unmeasured: starter_notes.unmeasured || from_codeunit,
            ..starter_notes
        };
        self.started_open.asks = starter_asks;
        self.drop_open_asks(starter_asked);
        let committed_row_version = self.tx.committed_row_version;
        self.singletons = parked.singletons;
        self.si_track = parked.si_track;
        self.events.bindings = parked.bindings;
        self.events.page_held = parked.page_held;
        self.global_group1.filters = parked.global_group1;
        self.unpark_last_error(parked.last_error);
        self.session_id_override = parked.session_id_override;
        self.ui_state.scope = parked.ui_scope;
        // Rows the new session committed move the minimum active row version only while the isolation transaction has
        // not written: not pinned.
        if committed_row_version != parked.tx.committed_row_version {
            self.note_background_commit_for_min_row_version();
        }
        self.tx = parked.tx;
        // The rows the new session committed are durable for the starting session too.
        self.tx.committed_row_version = committed_row_version;
        self.tx_model = parked.tx_model;
        self.in_test_codeunit = parked.in_test_codeunit;
        self.test_object.restore(parked.test_object);
        self.hub_disabled = parked.hub_disabled;
        self.isolation_from_hub = parked.isolation_from_hub;
        self.error_scopes = parked.error_scopes;
        self.report.request_handler = parked.request_handler;
        self.opening_company = parked.opening_company;
        self.work_date = parked.work_date;
        self.language_leave_worker(
            parked.language,
            al_builtins::assumptions::Assumption::StartedSessionHostValues,
        );
        if self.started_with_client() {
            (self.application_areas, self.login_areas) = parked.areas;
        }
        if unserved {
            return refuse(match self.works_elsewhere() {
                true => "a session in another company whose company open is not served",
                false => "a session inside a chain of started sessions whose company open is not served",
            });
        }
        if !held_measured && !matches!(ran, Err(Signal::Unsupported(_))) {
            return refuse(HELD);
        }
        if from_codeunit && !matches!(ran, Ok(Value::Boolean(true)) | Err(Signal::Unsupported(_))) {
            return refuse("a session that the codeunit of a started session starts and that fails");
        }
        // BC stops a session at its Timeout while the starting session runs on, and `IsSessionActive` answers true until
        // then (Y30StartSessionIsolDisabled.al Y30_StartSession_Timeout): a session that runs alongside the starting one
        // is not modelled. A session that ends before its Timeout is not stopped
        // (the cases of assumption `StartSessionTimeoutNotReached`).
        if reached_timeout && !matches!(ran, Err(Signal::Unsupported(_))) {
            return refuse("a session that still runs at its Timeout (it would run alongside the starting session)");
        }
        // A session that waits (Sleep) is still active while the starting session runs on
        // (Y30StartSessionIsolDisabled.al Y30_StartSession_NoTimeout_Control: `active_after_start` true while it sleeps).
        if self.slept_in_test != slept_before && !matches!(ran, Err(Signal::Unsupported(_))) {
            return refuse("a session that waits with Sleep (it would run alongside the starting session)");
        }
        // Also of a session that did not open its company (corpus-pr3254:"LT STO Tests"): its codeunit ran no step, so neither
        // refusal above is about it.
        if timeout_ms.is_some() {
            assume(Assumption::StartSessionTimeoutNotReached);
        }
        // The statement form raises; the caller writes the id of the session first (`unopened_session_id`).
        if self.started_open.failed {
            self.background_notes = starter_notes;
            return match value_used {
                true => Ok(id),
                false => {
                    // No cell hands a record or a Timeout to a session that a chain end keeps from opening.
                    if !plain_call {
                        self.started_open.open_error.take_if(|e| e.of_chain);
                    }
                    Err(did_not_open())
                }
            };
        }
        let end = match ran {
            Ok(Value::Boolean(true)) => Ok(id),
            Ok(Value::Boolean(false))
                if self.failed_session_served(&session_error, false, timeout_ms, plain_record, no_record) =>
            {
                Ok(id)
            }
            // An error no AL code catches ends the session as any other: the run did not trap it, so it is the signal.
            Err(Signal::Uncatchable(e))
                if self.failed_session_served(&e, true, timeout_ms, plain_record, no_record) =>
            {
                Ok(id)
            }
            Ok(_) => refuse("an error in the new session"),
            Err(e) if e.raised().is_some() => refuse("an error in the new session"),
            Err(other) => Err(other),
        };
        self.background_notes = starter_notes;
        end
    }

    /// The StartSession call of a session as deep in the chain as BC allows ([`MAX_SESSION_DEPTH`]): no session starts. The function
    /// form answers false with BC's error as the last error, the statement form raises it. The text names the test session and the
    /// session that does not start, whose id no session of the chain has (measured on a standalone app with the chains of
    /// corpus-pr2924:"LT SCH Tests", which drop the digits).
    fn refuse_deeper_session(&mut self, value_used: bool) -> Result<i32, Signal> {
        assume(Assumption::StartedSessionChain);
        let id = self.next_background_session_id();
        let first = self.first_session_id();
        let e = AlError {
            message: format!(
                "Excessive recursive session creation detected, original session ID: {first}, current session ID: {id}.\r\n\r\nThis can occur, for example, if a session creates a new session inside the 'OnBeforeCompanyOpen' trigger."
            ),
            code: TOO_DEEP_CODE.into(),
            raised_by: ended_chain(ChainEnd::TooDeep),
            ..Default::default()
        };
        if !value_used {
            return Err(Signal::Error(Box::new(e)));
        }
        self.set_last_error_of_builtin(e);
        self.started_open.failed = true;
        Ok(id)
    }

    /// Sets aside what the running session holds of its own and leaves what a new session `id` starts with. The company open of a
    /// started session is undone by the same list (`started_open.rs`).
    pub(crate) fn park_session(&mut self, id: Option<i32>) -> Parked {
        let tx = self.tx.of_next_session();
        Parked {
            singletons: std::mem::take(&mut self.singletons),
            si_track: self.si_track.take(),
            bindings: std::mem::take(&mut self.events.bindings),
            page_held: std::mem::take(&mut self.events.page_held),
            global_group1: std::mem::take(&mut self.global_group1.filters),
            last_error: self.park_last_error(),
            session_id_override: std::mem::replace(&mut self.session_id_override, id),
            ui_scope: self.ui_state.scope.take(),
            tx: std::mem::replace(&mut self.tx, tx),
            tx_model: std::mem::take(&mut self.tx_model),
            in_test_codeunit: std::mem::replace(&mut self.in_test_codeunit, false),
            test_object: self.test_object.park(),
            hub_disabled: std::mem::replace(&mut self.hub_disabled, false),
            isolation_from_hub: std::mem::replace(&mut self.isolation_from_hub, false),
            error_scopes: std::mem::take(&mut self.error_scopes),
            request_handler: self.report.request_handler.take(),
            opening_company: std::mem::replace(&mut self.opening_company, false),
            work_date: self.work_date,
            language: self.language_enter_worker(),
            areas: match self.started_with_client() {
                true => (std::mem::take(&mut self.application_areas), self.login_areas.take()),
                false => Default::default(),
            },
        }
    }

    /// Whether the session that failed with `e` is one whose end BC measured: whatever it wrote since its last Commit is
    /// rolled back (`codeunit_run` did that: the rollback of a failed run) and what it committed stays; the starting session
    /// sees no error. `no_record` is a call that hands no Record over. Measured on BC 28.5 and 29.0, the same on both (assumption `failed-session-rolls-back`): any number of
    /// Insert, Modify and Delete calls on one or two tables, with 0 to 10 Commits, with a Commit before a Modify or a Delete,
    /// ModifyAll, DeleteAll, Truncate and Rename, the same writes through a RecordRef, record links (AddLink, DeleteLink,
    /// DeleteLinks, CopyLinks on a Record and a RecordRef), scheduled tasks (CreateTask, CancelTask), IsolatedStorage (every scope), a
    /// nested `Codeunit.Run` that commits or fails. Served for a plain Record handed over and an error of the kinds below
    /// (with no Record, for an `uncatchable` one and an `Error` with a non-empty literal as its only argument; with a
    /// Timeout, for that `Error` alone). A number NumberSequence.Next or Range took stays taken ([`BgNotes`]), also in a
    /// session that ends with an `uncatchable` error (assumption `failed-session-number-stays`); Exists and Current change
    /// nothing. A Restart, Delete or Insert, which is rolled back by a rule of its own that depends on the writes before it,
    /// keeps main's answer.
    fn failed_session_served(
        &mut self,
        e: &AlError,
        uncatchable: bool,
        timeout_ms: Option<i64>,
        plain_record: bool,
        no_record: bool,
    ) -> bool {
        if !self.bg_failed_end_company_measured() {
            return false;
        }
        use al_builtins::native::ExceptionKind as K;
        // The error kinds, each by a cell: `Error` with a literal text (every cell of the matrix, BgSessionMatrix.al; BR03-BR06),
        // with a Label (BgSessionBoundaries.al S14), a Text variable and a format text with an argument (E03, E04); `Get`
        // without a row (E01); a division by zero (E02); an Insert of an existing key, the one `Unknown` kind with the code
        // `DB:RecordExists` (S15). Any other error raised in the session keeps main's answer.
        // `uncatchable`: the error arrived as `Signal::Uncatchable`; its raise site says whether BC measured the session's
        // end ([`al_builtins::native::UncatchableSite::ends_started_session`]), with no Record and with one alike. An AL
        // `Error` with the same text is not it.
        let uncatchable_measured =
            uncatchable && e.raised_by.uncatchable.is_some_and(|site| site.ends_started_session());
        let measured_error = match uncatchable {
            true => uncatchable_measured,
            false => match e.exception {
                K::Dialog | K::DialogComputed | K::RecordNotFound | K::DivideByZero => true,
                K::Unknown => e.code == "DB:RecordExists",
                _ => false,
            },
        };
        // With no Record, BC measured the `ModuleInfo` read's error and `Error('plain x')` (corpus PR 2618
        // ModuleInfoUncatchable.al E1, E2; ModuleInfoUncatchableNumbers.al `NoRecord_*_Error`). A literal with arguments,
        // an empty one and every other kind are measured with a Record handed over only.
        let measured_record = plain_record || (no_record && (uncatchable_measured || e.bare_literal));
        let notes = std::mem::take(&mut self.background_notes);
        let measured_error = measured_error
            || (notes.stopped_by_guarded_run.get() && e.message == crate::transactions::TRANSACTION_STOPPED);
        // With a Timeout, BC measured `Error` with a literal, without and with a Record (the RunFails cases of assumption
        // `StartSessionTimeoutNotReached`).
        let with_timeout = timeout_ms.is_some();
        let measured_call = !with_timeout || (!uncatchable && e.bare_literal);
        let shape = measured_call && measured_record && measured_error && !notes.unmeasured;
        let target = self.engine.target.as_ref();
        // Without a Record or with a Timeout, the `Error` cells were read on fewer majors than the rest.
        let majors = if with_timeout || no_record && !uncatchable {
            al_version::failed_session_no_record_error_measured(target)
        } else {
            al_version::failed_session_rollback_measured(target)
        };
        let served = shape && al_builtins::assumptions::measured_in(target, majors);
        if served {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::FailedSessionRollsBack);
            for key in &notes.taken {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::FailedSessionNumberStays);
                self.assume_sequence(key, al_builtins::assumptions::Assumption::FailedSessionNumberStays);
            }
        }
        served
    }

    /// An error of a session in another company is not measured (`started_elsewhere.rs`).
    fn bg_failed_end_company_measured(&self) -> bool {
        !self.works_elsewhere()
    }

    /// Whether the end BC gives the running code is served when `AddNamespace` meets the prefix `xmlns` here. The error goes
    /// straight to the end of the session, so what [`Self::failed_session_served`] asks there is known here. Main let the
    /// code go on, so where the end is not served it still does: nothing is refused that ran before.
    pub(crate) fn bg_reserved_prefix_end_served(&mut self) -> bool {
        if self.runs_in_an_install() || self.runs_around_the_tests() {
            return false;
        }
        if !self.background_session {
            return true;
        }
        self.bg_write_check();
        let notes = &self.background_notes;
        let target = self.engine.target.as_ref();
        notes.call_measured
            && self.bg_failed_end_company_measured()
            && !notes.unmeasured
            && self.bg_numbers_stay()
            && self.bg_media_rollback_measured()
            && al_builtins::assumptions::measured_in(target, al_version::failed_session_rollback_measured(target))
    }

    /// The NumberSequence call `method` on `key` gave its value. `Next` and `Range` take numbers, which stay taken, `Exists` and
    /// `Current` change nothing: in the shape of [`BgNotes`] these four leave the session as measured as it was before the
    /// call (`unmeasured_before`). An Insert, Restart or Delete is undone with the session's transaction: it stays unmeasured.
    pub(crate) fn bg_sequence_called(&mut self, method: &str, key: &(String, String), unmeasured_before: bool) {
        let takes = matches!(method, "Next" | "Range");
        let at = self.bg_other_rollbacks();
        let notes = &mut self.background_notes;
        if !self.background_session || notes.starter_step_open || !(takes || matches!(method, "Exists" | "Current")) {
            return;
        }
        if takes {
            notes.taken.insert(key.clone());
            notes.taken_at.get_or_insert(at);
        }
        notes.unmeasured = unmeasured_before;
    }

    /// The current value of the sequence `key` for `Exists` and `Current` (the method is `method`). `Exists` answers for a
    /// missing sequence too, so it is noted by [`Self::bg_sequence_called`] either way; `Current` of a missing one raises and
    /// is not noted.
    pub(crate) fn bg_sequence_read(
        &mut self,
        method: &str,
        key: &(String, String),
        unmeasured_before: bool,
    ) -> Option<i64> {
        let current = self.sequences.get(key).map(|s| s.last.unwrap_or(s.seed));
        if method == "Exists" || current.is_some() {
            self.bg_sequence_called(method, key, unmeasured_before);
        }
        current
    }

    /// The rollbacks so far that a taken number is not known to stay over.
    fn bg_other_rollbacks(&self) -> u64 {
        self.rollbacks_made() - self.background_notes.stays_rollbacks
    }

    /// A rollback ran, by `by`.
    pub(crate) fn bg_rolled_back(&mut self, by: Option<RollbackBy>) {
        if !self.background_session {
            return;
        }
        self.background_notes.last_rollback_of_commit = by == Some(RollbackBy::FailedCommit);
        if by == Some(RollbackBy::GuardedRun) {
            self.background_notes.stays_rollbacks += 1;
        }
    }

    /// The session's own run returned false. Where its commit failed, that rollback counts as its other ends do. The failed
    /// commit of a run inside the session does not.
    fn bg_own_run_returned_false(&mut self) {
        if std::mem::take(&mut self.background_notes.last_rollback_of_commit) {
            self.background_notes.stays_rollbacks += 1;
        }
    }

    /// Whether the numbers the session took so far stay taken by a cell: since the first, only failed guarded runs and the
    /// session's own end rolled back.
    fn bg_numbers_stay(&self) -> bool {
        let taken_at = self.background_notes.taken_at;
        taken_at.is_none_or(|t| t == self.bg_other_rollbacks())
    }

    /// The one rule for the writes of a session `StartSession` started: notes a write of kind `write` to `table`, and whether a
    /// cell measured that pair in a failed session ([`BgWrite::measured_on`]). The flag is only ever set, so a write noted twice
    /// (the record method, then its store write) keeps the stricter answer.
    fn bg_note_write(&mut self, write: BgWrite, table: BgTable) {
        if self.background_session && !write.measured_on(table) {
            self.background_notes.unmeasured = true;
        }
    }

    /// [`Self::bg_note_write`] for a record method that writes `rec`'s table `t`, before it runs: a Truncate and a Rename are
    /// known only here, as their store writes are those of a DeleteAll and a Modify or Rename.
    pub(crate) fn bg_note_record_method(&mut self, method: RecordOp, rec: &crate::records::Rec, t: &al_data::TableDef) {
        if !self.background_session || !method.writes() || rec.borrow().temporary {
            return;
        }
        match BgWrite::of(method) {
            Some(write) => self.bg_note_write(write, self.bg_table(t)),
            None => self.background_notes.unmeasured = true,
        }
    }

    /// Called before a store write of `records/store_write.rs`: a record method's row, a record link's, an AutoIncrement row.
    pub(crate) fn bg_store_write(&mut self, write: BgWrite, rec: &crate::records::Rec, t: &al_data::TableDef) {
        if !self.background_session {
            return;
        }
        if !rec.borrow().temporary {
            self.bg_note_write(write, self.bg_table(t));
        }
        self.bg_write_check();
    }

    /// The row of `TaskScheduler.CreateTask` or `CancelTask`, a system table's, before it is written or deleted (cells K01-K05
    /// and K05c of BgSessionMatrix.al, corpus-pr2471:"SES BgMx Tests").
    pub(crate) fn bg_task_row_write(&mut self) {
        self.bg_note_write(BgWrite::Task, BgTable::Other);
        self.bg_write_check();
    }

    /// A change of the store since the last noted write came from another path (SetTaskReady, a user, password, company or
    /// profile write, a rename cascade) and that no cell measured, so the failed session is not served.
    fn bg_write_check(&mut self) {
        if self.background_session && self.store.mutations() != self.background_measured_at {
            self.background_notes.unmeasured = true;
        }
    }

    fn bg_table(&self, t: &al_data::TableDef) -> BgTable {
        let object = t.object as usize;
        if self.engine.program.objects[object].id == Some(crate::RECORD_LINK) {
            BgTable::RecordLink
        } else if self.application_table(object) {
            BgTable::App
        } else {
            BgTable::Other
        }
    }

    /// Called after such a write: its changes are the measured ones.
    pub(crate) fn bg_write_done(&mut self) {
        if self.background_session {
            self.background_measured_at = self.store.mutations();
        }
    }

    /// A guarded `Codeunit.Run` stops on the open write transaction: its error, noted as the guarded run's.
    pub(crate) fn guarded_run_stopped(&self) -> Signal {
        let stop = self.transaction_stopped();
        self.background_notes.stopped_by_guarded_run.set(true);
        stop
    }

    /// The stopped transaction's error is raised ([`Self::transaction_stopped`]): an earlier guarded run's, trapped since,
    /// is not the one that ends the session.
    pub(crate) fn bg_note_other_stop(&self) {
        self.background_notes.stopped_by_guarded_run.set(false);
    }

    /// The session committed: its media objects and set members stay.
    pub(crate) fn bg_note_commit(&mut self) {
        if self.background_session {
            self.background_notes.media_committed = self.media.objects.borrow().keys().copied().collect();
            self.background_notes.sets_committed = self.media.sets.borrow().clone();
            self.background_notes.set_imports.clear();
        }
    }

    pub(crate) fn bg_note_set_import(&mut self, set: [u8; 16], member: [u8; 16]) {
        if self.background_session {
            self.background_notes.set_imports.push((set, member));
        }
    }

    /// The failed session's imports since its last Commit leave Tenant Media and their MediaSet, whatever the import
    /// method and whether the record they went into was written, never written or temporary (cells MS?? and MF??, PS??
    /// and PF?? of BgSessionMedia.al, corpus PR 2734). Not in a cell: an import it committed, an import into a Media
    /// Resources row, and a set that changed by anything but the imports (`MediaSet.Insert`, `Remove`).
    /// ([`Self::bg_media_rollback_measured`]).
    fn bg_drop_uncommitted_media(&mut self) {
        let measured = self.bg_media_rollback_measured();
        let notes = &mut self.background_notes;
        notes.unmeasured |= !measured;
        let committed = std::mem::take(&mut notes.media_committed);
        let sets_committed = std::mem::take(&mut notes.sets_committed);
        let mut objects = self.media.objects.borrow_mut();
        // With no import, the sets stay as the session left them.
        if objects.keys().all(|id| committed.contains(id)) {
            return;
        }
        *self.media.sets.borrow_mut() = sets_committed;
        objects.retain(|id, _| committed.contains(id));
    }

    /// Whether the media the session imported so far are ones a cell of [`Self::bg_drop_uncommitted_media`] rolls back.
    fn bg_media_rollback_measured(&self) -> bool {
        let notes = &self.background_notes;
        if notes
            .media_committed
            .iter()
            .any(|id| !notes.media_at_start.contains(id))
        {
            return false;
        }
        let objects = self.media.objects.borrow();
        let new: Vec<_> = objects
            .keys()
            .filter(|id| !notes.media_committed.contains(*id))
            .collect();
        if new.is_empty() {
            return true;
        }
        let mut imported = notes.sets_committed.clone();
        for (set, member) in &notes.set_imports {
            imported.entry(*set).or_default().push(*member);
        }
        let outside = self.media.outside_tenant.borrow();
        !new.iter().any(|id| outside.contains(*id)) && *self.media.sets.borrow() == imported
    }

    /// The session `StartSession` started called NumberSequence: what a failed session leaves of it is not served.
    pub(crate) fn note_background_unmeasured(&mut self) {
        if self.background_session {
            self.background_notes.unmeasured = true;
        }
    }

    /// The id of the session that started the first session of the chain the running session is in: its own outside a chain.
    fn first_session_id(&self) -> i32 {
        self.started_open.chain.first.unwrap_or_else(|| self.session_id())
    }

    /// The id of the next session this session starts (`StartSession`, a page background task's worker): the id of the session
    /// that started the first of its chain plus a count of all sessions started so far, so no two share an id. What the probes
    /// measure is only that the id is positive and not the starting session's (corpus:"LT RQ Probe"/ObserveStartSession;
    /// corpus:"PBT Child Session Tests"/EnqueueBackgroundTask_Worker_RunsInOtherSessionThanTest); the numbering is the runner's. In the session runner 130450 runs its codeunits in after the held login, each codeunit
    /// is a new `Session` with the same id (`OwnLogin`), so the count is that session's, kept on the held login all of
    /// them start from (`HeldLogin::own_session_starts`): no two of its started sessions share an id.
    pub(crate) fn next_background_session_id(&mut self) -> i32 {
        self.sessions_started += 1;
        let count = match (self.own_login(), self.held_logins.hub.as_deref()) {
            (Some(_), Some(hub)) => {
                hub.own_session_starts
                    .fetch_add(1, std::sync::atomic::Ordering::Relaxed)
                    + 1
            }
            _ => self.sessions_started,
        };
        self.identity_read();
        self.first_session_id().saturating_add(count)
    }

    /// The answer of a session `StartSession` started for a value it has of its own, `None` for any other. It has no client.
    /// WorkDate and GlobalLanguage are its starter's, and what it sets ends with it ([`Session::park_session`]); corpus-pr2924:"LT SHV Tests"
    /// (assumption `started-session-host-values`), measured with a starter that has a client.
    pub(crate) fn started_host_value(&self, id: al_ir::BuiltinId) -> Option<Result<Value, Signal>> {
        if !self.background_session {
            return None;
        }
        let (what, own) = match id {
            ids::SYSTEM_GUIALLOWED_1 => ("GuiAllowed", Some(Value::Boolean(false))),
            ids::SESSION_CURRENTCLIENTTYPE_1 => (
                "CurrentClientType",
                Some(crate::hostvalues::client_type_named("Background")),
            ),
            ids::SYSTEM_WORKDATE_1 => ("WorkDate", None),
            ids::SYSTEM_GLOBALLANGUAGE_1 => ("GlobalLanguage", None),
            _ => return None,
        };
        if !self.started_with_client() {
            return Some(Err(Signal::unsupported(format!(
                "{what} in a session StartSession started from a session without a client (not pinned)"
            ))));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::StartedSessionHostValues);
        own.map(Ok)
    }

    /// Whether a session `StartSession` starts here has host values of its own as the cells measured them
    /// (corpus-pr2924:"LT SHV Tests"): the starting session has a client. Without one, main's answer: `ApplicationArea` is the
    /// starter's, the other four are refused. The worker of a page background task in such a session gets the same answers.
    pub(crate) fn started_with_client(&self) -> bool {
        !self.ui_state.clientless
    }
}

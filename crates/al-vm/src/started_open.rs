//! The company open of a session `StartSession` starts: before its codeunit runs, the session raises Company Triggers
//! OnCompanyOpen, the login's OnAfterLogin and OnCompanyOpenCompleted to the subscribers of the plan the runner made
//! (al-testrun `started_open.rs`), as the test session does (corpus-pr2501:"LT COS Tests", assumption
//! `started-session-company-open`). An error of an OnCompanyOpen subscriber makes `StartSession` return false. A subscriber the
//! runner refuses, and every shape no cell measured, leaves the session as if no subscriber had run.
//!
//! Entry points: [`Session::set_started_open`], `Session::run_started_open` (called by `bgsession.rs`).

use crate::Session;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, assume, take_hit_bits};
use al_builtins::native::Signal;
use al_data::SnapshotStore;
use al_data::memory::KeptState;

/// One step of the open, in the order BC runs them.
#[derive(Debug, Clone)]
pub enum OpenStep {
    /// A subscriber (object, routine) of OnCompanyOpen: they share one transaction.
    Open(usize, usize),
    /// A subscriber of OnCompanyOpenCompleted, isolated.
    Completed(usize, usize),
    /// The isolated event OnAfterLogin: its publisher routine and the subscribers it reaches.
    Login {
        publisher: (usize, usize),
        subscribers: Vec<(usize, usize)>,
    },
}

/// What the sessions the running test codeunit starts open their company with.
#[derive(Debug, Default)]
pub struct StartedOpen {
    plan: std::rc::Rc<[OpenStep]>,
    /// The last session started did not open its company: an OnCompanyOpen subscriber raised an error.
    pub(crate) failed: bool,
    /// The running session was started by a company-open subscriber of a started session. It starts no session itself: a
    /// subscriber that starts one each time would never end.
    pub(crate) from_open: bool,
}

/// How the open of a started session ended.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Opened {
    /// No subscriber ran, or what they did was undone.
    NotRun,
    Ran,
    /// An OnCompanyOpen subscriber raised an error: the session does not start.
    Failed,
}

/// The data of the session before the open, for the undo past a Commit ([`Session::undo_started_open`]).
struct Before {
    saved: crate::isolated_commit::Saved,
    committed_row_version: i64,
    isolated_storage: std::collections::HashMap<(String, String), (String, bool, bool)>,
    isolated_committed: std::collections::HashMap<(String, String), (String, bool, bool)>,
    sequences: std::collections::HashMap<(String, String), crate::sessionops::Sequence>,
    autoinc: std::collections::HashMap<(String, u32), i64>,
    media: std::collections::HashSet<[u8; 16]>,
    media_sets: std::collections::HashMap<[u8; 16], Vec<[u8; 16]>>,
    waited_ms: i64,
    slept_in_test: i64,
    work_date: Option<i32>,
    language: i32,
}

impl Session {
    /// Whether a guarded static `XmlPort.Import` inside a TryFunction runs where a cell measured it: directly in one whose result
    /// is used, in a company-open subscriber of a started session (corpus-pr2655:"LT COS Tests", the XMLPORT cells; assumption
    /// `started-session-company-open`).
    pub(crate) fn import_in_try_measured(&self) -> bool {
        self.background_session && self.opening_company && self.used_try_in_this_world()
    }

    /// The steps the sessions `StartSession` starts from now on open their company with (al-testrun `started_open::plan`).
    pub fn set_started_open(&mut self, plan: Vec<OpenStep>) {
        self.started_open.plan = plan.into();
    }

    /// Opens the company in the session just started. `value_used`: the caller uses what `StartSession` returns (a failed open
    /// of a call that does not is not measured). `starter_opens`: the starting session opens its own company.
    pub(crate) fn run_started_open(&mut self, value_used: bool, starter_opens: bool) -> Opened {
        let plan = self.started_open.plan.clone();
        if plan.is_empty() {
            return Opened::NotRun;
        }
        let before = Before {
            saved: self.isolated_subscriber_save(),
            committed_row_version: self.tx.committed_row_version,
            isolated_storage: self.isolated_storage.clone(),
            isolated_committed: self.isolated_committed.clone(),
            sequences: self.sequences.clone(),
            autoinc: self.autoinc.clone(),
            media: self.media.objects.borrow().keys().copied().collect(),
            media_sets: self.media.sets.borrow().clone(),
            waited_ms: self.waited_ms,
            slept_in_test: self.slept_in_test,
            work_date: self.work_date,
            language: self.global_language(),
        };
        let counter = self.store.change_counter();
        let hits = take_hit_bits();
        let read_before = self.company_open_assumed.get();
        self.opening_company = true;
        let mut opened = Opened::Ran;
        for step in plan.iter() {
            opened = match (self.started_open_step(step), step) {
                (Ok(()), _) => continue,
                (Err(Signal::Error(_)), OpenStep::Open(..)) if value_used => Opened::Failed,
                _ => Opened::NotRun,
            };
            break;
        }
        if opened == Opened::Ran {
            self.commit_before_completed_step();
        }
        self.opening_company = false;
        // Media of a session that ends with an error, and media an undo would have to take back, are not measured.
        let media_made = self.media.objects.borrow().len() != before.media.len();
        if opened == Opened::NotRun || (opened == Opened::Failed && media_made) {
            self.undo_started_open(before);
            self.company_open_assumed.set(read_before);
            take_hit_bits();
            add_hit_bits(hits);
            return Opened::NotRun;
        }
        // Before the marks: a row the error takes back is no reader's.
        if opened == Opened::Failed && self.store.has_uncommitted() {
            self.rollback_failed_run();
        }
        add_hit_bits(hits);
        if !starter_opens {
            // The starting test sees what the subscribers read and wrote: it carries the marks of the rows they read.
            add_hit_bits(self.company_open_assumed.replace(read_before));
        }
        assume(Assumption::StartedSessionCompanyOpen);
        let marks = HitBits::EMPTY.with(Assumption::StartedSessionCompanyOpen);
        self.mark_tables_changed_since(counter, marks);
        if self.isolated_storage != before.isolated_storage {
            self.store.write_kept(KeptState::IsolatedStorage, marks);
        }
        if self.sequences != before.sequences {
            self.store.write_kept(KeptState::NumberSequences, marks);
        }
        if opened == Opened::Ran {
            self.fresh_started_tx();
        }
        opened
    }

    fn started_open_step(&mut self, step: &OpenStep) -> Result<(), Signal> {
        match step {
            &OpenStep::Open(o, r) => self.call_parameterless_subscriber(o, r),
            &OpenStep::Completed(o, r) => {
                self.commit_before_completed_step();
                self.call_completed_subscriber(o, r)
            }
            OpenStep::Login { publisher, subscribers } => {
                self.commit_before_completed_step();
                self.raise_to(publisher.0, publisher.1, subscribers)
            }
        }
    }

    /// The session as it was before the open: its data, also what a subscriber committed, and the state a new session starts with
    /// ([`Session::park_session`]).
    fn undo_started_open(&mut self, before: Before) {
        let (store, demo_written, tasks) = before.saved;
        self.store.restore(store);
        self.demo_written.put_back(demo_written);
        self.tasks.put_back(tasks);
        self.media
            .objects
            .borrow_mut()
            .retain(|id, _| before.media.contains(id));
        *self.media.sets.borrow_mut() = before.media_sets;
        self.isolated_storage = before.isolated_storage;
        self.isolated_committed = before.isolated_committed;
        self.sequences = before.sequences;
        self.autoinc = before.autoinc;
        self.waited_ms = before.waited_ms;
        self.slept_in_test = before.slept_in_test;
        self.tx.committed_row_version = before.committed_row_version;
        self.work_date = before.work_date;
        if self.global_language() != before.language {
            self.events.caption_context_revision += 1;
            self.set_language(before.language);
        }
        self.park_session(self.session_id_override);
        self.forget_refusal();
    }

    /// The codeunit of the started session starts with a new transaction.
    fn fresh_started_tx(&mut self) {
        self.tx = crate::TxState {
            committed_row_version: self.tx.committed_row_version,
            ..crate::TxState::fresh()
        };
    }
}

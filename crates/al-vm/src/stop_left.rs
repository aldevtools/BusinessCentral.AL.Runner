//! What a partner dependency app's Company Triggers subscribers left in the session when they stopped, besides what the
//! runner sets back (al-testrun `baseline_roots.rs` `BeforeOpen`: rows, counters, storage, sequences, language, WorkDate
//! and SingleInstance state). Main never ran those subscribers, so code that runs after them in the same runner session
//! must not read what they left (PR 9620, review round 2; issue 9659):
//! - the watch ([`Session::stop_watch_start`], [`Session::stop_watch_end`]): the first call that touches everything by the
//!   footprint's rules (`install_footprint.rs`: a builtin outside its kept receivers and methods, a .NET member that is
//!   not kept, a page, a report). What such a call left has readers no one site sees (a file, a task, a .NET object or
//!   static), so the caller refuses the stop as a whole;
//! - the `Random` sequence ([`Session::mark_random_left`]): a later `Random` call refuses, until a `Randomize(seed)`
//!   starts a sequence of its own (hostvalues.rs, types/TestRandomSeededContracts.al:111-131).
//!
//! Both live until the runner session ends: a test session is a new session from the baseline's data (`baseline.rs`).

use al_builtins::native::{Signal, unsupported};
use std::cell::RefCell;

/// The watch and the mark (`CoverageState::stop_left`).
#[derive(Default)]
pub(crate) struct StopLeft {
    /// `Some` while the watch is on: the first reason a call touched everything.
    watch: Option<RefCell<Option<String>>>,
    /// Why the `Random` sequence is not main's: the stop that moved it.
    random: Option<Box<str>>,
}

impl StopLeft {
    /// No watch on and no mark: a new session's value.
    pub(crate) fn is_off(&self) -> bool {
        self.watch.is_none() && self.random.is_none()
    }

    /// The watch is on: the one branch a builtin call costs when it is off (`exec/run.rs` `builtin_prologue`).
    pub(crate) fn watching(&self) -> bool {
        self.watch.is_some()
    }
}

impl crate::Session {
    /// Starts the watch, replacing one that ran.
    pub fn stop_watch_start(&mut self) {
        self.coverage.stop_left.watch = Some(RefCell::new(None));
    }

    /// Stops the watch and gives the first call it saw that touched everything (`None`: none, or no watch ran).
    pub fn stop_watch_end(&mut self) -> Option<String> {
        self.coverage.stop_left.watch.take()?.into_inner()
    }

    /// A call touched everything for `why` (`install_footprint.rs` `note_footprint_everything`): the watch keeps the first.
    pub(crate) fn note_stop_watch(&self, why: &str) {
        if let Some(w) = &self.coverage.stop_left.watch {
            w.borrow_mut().get_or_insert_with(|| why.to_string());
        }
    }

    /// Stopped Company Triggers moved the `Random` sequence (`why` names the stop): a later `Random` call refuses.
    pub fn mark_random_left(&mut self, why: &str) {
        self.coverage.stop_left.random = Some(why.into());
    }

    /// `Random`: refused while the sequence is one stopped Company Triggers moved.
    pub(crate) fn random_left_guard(&self) -> Result<(), Signal> {
        match &self.coverage.stop_left.random {
            None => Ok(()),
            Some(why) => unsupported(al_builtins::refuse!(
                crate::refusal::keys::SESSION_INSTALL_EVENTS_STOP_LEFT,
                "Random after Company Triggers subscribers moved the Random sequence and stopped in a partner app's install session, which main never ran and the runner does not set back: {why}",
                why = why.to_string()
            )),
        }
    }

    /// `Randomize(seed)`: the sequence is the seed's, whatever came before.
    pub(crate) fn random_left_clear(&mut self) {
        self.coverage.stop_left.random = None;
    }
}

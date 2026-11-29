//! What a partner dependency app's Company Triggers subscribers left in the session when they stopped, besides what the
//! runner sets back (al-testrun `baseline_roots.rs` `BeforeOpen`: rows, counters, storage, sequences, language, WorkDate
//! and SingleInstance state). Main never ran those subscribers, so code that runs after them in the same runner session
//! must not read what they changed (PR 9620, review rounds 2 and 3; issue 9659). Only what the runner's own code changed
//! counts, never what a call merely reached (a call that only reads, such as a .NET member that answers a Boolean,
//! leaves nothing):
//! - the owner table ([`Session::before_stop`], [`Session::left_by_stop`]): each field of `session_fields.rs` that
//!   must hold a new session's value (a task, a started session, a file, the .NET host, a CRM store, ...), compared
//!   before the open and after the set-back. What such a field holds has readers no one site sees, so the caller refuses
//!   the stop as a whole;
//! - the `Random` sequence ([`Session::mark_random_left`]): a later `Random` call refuses, until a `Randomize(seed)`
//!   starts a sequence of its own (hostvalues.rs, types/TestRandomSeededContracts.al:111-131).
//!
//! The mark lives until the runner session ends: a test session is a new session from the baseline's data (`baseline.rs`).

use al_builtins::native::{Signal, unsupported};
use std::collections::HashSet;

/// The mark (`CoverageState::stop_left`).
#[derive(Default)]
pub(crate) struct StopLeft {
    /// Why the `Random` sequence is not main's: the stop that moved it.
    random: Option<Box<str>>,
}

impl StopLeft {
    /// No mark: a new session's value.
    pub(crate) fn is_off(&self) -> bool {
        self.random.is_none()
    }
}

/// The session before stopped Company Triggers ran, for [`Session::left_by_stop`]: the fields of the owner table
/// (`session_fields.rs`: the `refuse` class and the `own` fields with a requirement) that did not hold a new session's
/// value, and the isolated storage keys the session noted as set (`isolated_set_in_test`, `isolated_written_in_codeunit`),
/// which the storage set-back (`Session::restore_storage_checkpoint`) leaves as they are.
pub struct BeforeStop {
    fields: Vec<&'static str>,
    isolated_set: [HashSet<(String, String)>; 2],
}

impl crate::Session {
    /// The session now, for [`Session::left_by_stop`].
    pub fn before_stop(&self) -> BeforeStop {
        BeforeStop {
            fields: self.install_refused_fields(),
            isolated_set: [
                self.isolated_set_in_test.clone(),
                self.isolated_written_in_codeunit.clone(),
            ],
        }
    }

    /// Called after the set-back of stopped Company Triggers: puts the noted isolated storage keys back with the storage
    /// and gives what the stop left, by the first field of the owner table that held a new session's value `before` and
    /// does not now (the stop changed it), else the first that did not hold one before (whether the stop changed it
    /// further cannot be told). `coverage` is left out: what the runner records of the run (the cell tap, the footprint,
    /// the profiler, this module's mark; `session_fields.rs` "the cell tap is report only"), which AL code never reads.
    pub fn left_by_stop(&mut self, before: BeforeStop) -> Option<String> {
        [self.isolated_set_in_test, self.isolated_written_in_codeunit] = before.isolated_set;
        let counted = |f: &&&str| **f != "coverage";
        let after = self.install_refused_fields();
        if let Some(f) = after.iter().filter(counted).find(|f| !before.fields.contains(f)) {
            return Some(format!("session state ({f})"));
        }
        let f = before.fields.iter().find(counted)?;
        Some(format!("session state ({f}, which already held state before they ran)"))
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

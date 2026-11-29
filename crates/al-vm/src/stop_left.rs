//! What a partner dependency app's Company Triggers subscribers left in the session when they stopped, besides what the
//! runner sets back (al-testrun `baseline_roots.rs` `BeforeOpen`: rows, counters, storage, sequences, language, WorkDate
//! and SingleInstance state). Main never ran those subscribers, so code that runs after them in the same runner session
//! must not read what they changed (PR 9620, review rounds 2 to 4; issue 9659). Only what the runner's own code changed
//! counts, never what a call merely reached (a call that only reads, such as a .NET member that answers a Boolean,
//! leaves nothing):
//! - the `refuse` class of the session field table (`session_fields.rs`: a task, a started session, a file, the .NET
//!   host, a CRM store, ...), each held to a new session's value before the open and after the set-back; of `coverage`,
//!   which the runner's own records keep from a new session's value, what AL code reads
//!   (`install_left/clients.rs` `coverage_read_by_al`), by value;
//! - the table of what a later read sees (`install_left/reads.rs`, the one `install_left` holds install code to): each
//!   row by its value, or held to a new session's value when it has no comparable form, or left to the owner it names.
//!   What such a field holds has readers no one site sees, so the caller refuses the stop as a whole;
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

/// The session before stopped Company Triggers ran, for [`Session::left_by_stop`]: the fields of the `refuse` class (and
/// the `own` fields with a requirement) that did not hold a new session's value, what AL code reads of `coverage`, each
/// row of the table of what a later read sees (`install_left/reads.rs`), and the isolated storage keys the session noted
/// as set (`isolated_set_in_test`, `isolated_written_in_codeunit`), which the storage set-back
/// (`Session::restore_storage_checkpoint`) leaves as they are.
pub struct BeforeStop {
    fields: Vec<&'static str>,
    coverage: String,
    reads: Vec<Seen>,
    isolated_set: [HashSet<(String, String)>; 2],
}

/// One row of the table of what a later read sees, as [`BeforeStop`] took it.
#[derive(PartialEq)]
enum Seen {
    Value(String),
    AsNew(bool),
    Elsewhere,
}

impl crate::Session {
    /// The session now, for [`Session::left_by_stop`].
    pub fn before_stop(&self) -> BeforeStop {
        BeforeStop {
            fields: self.install_refused_fields(),
            coverage: crate::install_left::clients::coverage_read_by_al(&self.coverage),
            reads: self.seen_rows().into_iter().map(|(_, seen)| seen).collect(),
            isolated_set: [
                self.isolated_set_in_test.clone(),
                self.isolated_written_in_codeunit.clone(),
            ],
        }
    }

    /// Each row of the table of what a later read sees, by its field, as the stop compares it.
    fn seen_rows(&self) -> Vec<(&'static str, Seen)> {
        use crate::install_left::reads::Stop;
        (self.read_rows().into_iter())
            .map(|r| {
                let seen = match r.stop {
                    Stop::Value(value) => Seen::Value(value(self)),
                    Stop::AsNew(no_live) => Seen::AsNew(no_live),
                    Stop::Elsewhere => Seen::Elsewhere,
                };
                (r.field, seen)
            })
            .collect()
    }

    /// Called after the set-back of stopped Company Triggers: puts the noted isolated storage keys back with the storage
    /// and gives what the stop left, by the first field that changed: a field of the `refuse` class that held a new
    /// session's value `before` and does not now, what AL code reads of `coverage`, a row of the table of what a later
    /// read sees whose value differs or that held a new session's value and does not now. Else the first field that did
    /// not hold one before (whether the stop changed it further cannot be told). `coverage` itself is left out of the
    /// `refuse` fields: the runner's own records of the run (the cell tap, the footprint, the profiler, this module's mark)
    /// keep it from a new session's value, and no AL code reads those.
    pub fn left_by_stop(&mut self, before: BeforeStop) -> Option<String> {
        [self.isolated_set_in_test, self.isolated_written_in_codeunit] = before.isolated_set;
        let counted = |f: &&&str| **f != "coverage";
        let after = self.install_refused_fields();
        if let Some(f) = after.iter().filter(counted).find(|f| !before.fields.contains(f)) {
            return Some(format!("session state ({f})"));
        }
        if crate::install_left::clients::coverage_read_by_al(&self.coverage) != before.coverage {
            return Some("session state (coverage: CodeCoverageLog or what it recorded)".into());
        }
        let rows: Vec<_> = self.seen_rows().into_iter().zip(before.reads).collect();
        let changed = rows.iter().find(|((_, now), then)| match (then, now) {
            (Seen::AsNew(held), Seen::AsNew(holds)) => *held && !holds,
            (then, now) => then != now,
        });
        if let Some(((f, _), _)) = changed {
            return Some(format!("session state ({f})"));
        }
        let held = (before.fields.iter().find(counted).copied())
            .or_else(|| (rows.iter()).find_map(|((f, _), then)| (*then == Seen::AsNew(false)).then_some(*f)))?;
        Some(format!(
            "session state ({held}, which already held state before they ran)"
        ))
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

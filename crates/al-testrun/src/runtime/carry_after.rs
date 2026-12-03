//! A codeunit that comes after a carry-chain member: what it watches, when what it found is refused, and where it
//! starts again. One owner for the walk (`chain_walk.rs`) and the re-run after the parallel part (`corpus.rs`).
//!
//! A later codeunit sees what a codeunit under Disabled isolation committed (QuCommitIsolation.al:711-760
//! QU_D11_NextCodeunitSees, corpus:"LT RQ Disabled B" RQ_D11_NextCodeunitSees). What a member left when a test of it
//! did not pass or was not run, or when it changed isolated storage or a number sequence, is not known or not followed
//! (`run.rs` `carry_disabled`, [`Carried::unfinished`], [`Carried::storage_why`]): a later codeunit that reads it is
//! refused. It reads a table it read or wrote while it ran (`Scratch::leak_hits`), and number sequences and isolated
//! storage when its run made a NumberSequence or IsolatedStorage call ([`After::read_storage`]). What a member left after a test of it ran after a refused step is not BC's ([`Carried::after_refused`]): a
//! later codeunit that reads it runs flagged (ADR-083 decision 7, `After::mark`).
//!
//! A codeunit that comes after a carry-chain member, one rule for the walk (`chain_walk.rs`) and the re-run after the
//! parallel part (`corpus.rs`): `After` (whether a run read what the carry left, `read`; the refusal when that is not
//! known or not followed, `refusal`, and for a codeunit outside the chain `outside_refusal`, with handlers after a hub
//! member, `handlers_unpinned`), `leak` (the tables to watch, `Unit::leak`), `has_handlers`, and `place_unpinned`: the
//! refusal text of a runner 130450 codeunit of the `--strict-order` walk that read what a hub-leg writer of unknown
//! place left, naming that writer (`strict_walk.rs` `Unpinned`, `HubLeft`). Entry points: `After::new`,
//! `place_unpinned`.

use super::run::Carried;
use super::*;
use std::collections::BTreeSet;

/// The tables a carry left rows in, for `Unit::leak`.
pub(super) type Leak = Option<Arc<BTreeSet<u32>>>;

/// A codeunit that comes after the chain member that left a carry (with what the members before it left): what of the
/// carry its run looks at and why that can be refused.
pub(super) struct After {
    /// The carry changed isolated storage or a number sequence: a run that made a NumberSequence or IsolatedStorage call
    /// counts as reading what the carry left ([`After::read_storage`]).
    storage: bool,
    storage_why: Option<String>,
    unfinished: Option<String>,
    after_refused: Option<super::after_refused::Step>,
    /// A codeunit outside the chain with handlers after a member on the TestRunnerHub ([`handlers_unpinned`]).
    handlers: Option<String>,
}

impl After {
    /// Codeunit `oi` after `carry`, which a member of hub leg `leg` left.
    pub(super) fn new(lowered: &Lowered, carry: &Carried, oi: usize, leg: u8) -> Self {
        After {
            storage: carry.everything,
            storage_why: carry.storage_why.clone(),
            unfinished: carry.unfinished.clone(),
            after_refused: carry.after_refused.clone(),
            handlers: handlers_unpinned(lowered, oi, leg),
        }
    }

    /// Whether run `r` read the storage or numbers the carry changed: it made a NumberSequence or IsolatedStorage call
    /// (`Scratch::storage_calls`), the only calls that read what a number sequence or isolated storage holds (al-vm
    /// `Session::storage_calls`). A run that made none saw nothing the carry left there.
    pub(super) fn read_storage(&self, r: &UnitResult) -> bool {
        self.storage && r.result.as_ref().is_ok_and(|done| done.5.storage_calls)
    }

    /// Whether run `r` read what the carry left: a table it left rows in, or the storage it changed.
    pub(super) fn read(&self, r: &UnitResult) -> bool {
        self.read_storage(r) || r.result.as_ref().is_ok_and(|done| !done.5.leak_hits.is_empty())
    }

    /// Why what run `r` of a chain member found is refused: the storage the carry changed is not followed (when the
    /// member can touch it), or what the carry left is not known (when the run read it).
    pub(super) fn refusal(&self, r: &UnitResult) -> Option<&String> {
        let storage = if self.read_storage(r) {
            self.storage_why.as_ref()
        } else {
            None
        };
        storage.or(if self.read(r) { self.unfinished.as_ref() } else { None })
    }

    /// Marks the tests of run `r` when it read what the carry left ([`After::read`]) and a test of a member ran after a
    /// refused step (ADR-083): each runs flagged with that step. Call it for a run that is not refused.
    pub(super) fn mark(&self, r: &mut UnitResult) {
        if self.read(r) {
            self.mark_read(r);
        }
    }

    /// [`After::mark`] for run `r` of a codeunit an earlier run of which read what the carry left: the run again from
    /// the carry (`corpus.rs`) watches no table, so its own `read` is not known.
    pub(super) fn mark_read(&self, r: &mut UnitResult) {
        if let Some(step) = &self.after_refused {
            super::after_refused::mark_unit(r, step);
        }
    }

    /// [`After::refusal`] for a codeunit outside the chain whose run `r` read what the carry left; such a codeunit with
    /// handlers is refused after a hub member too ([`handlers_unpinned`]).
    pub(super) fn outside_refusal(&self, r: &UnitResult) -> Option<&String> {
        self.refusal(r).or(self.handlers.as_ref())
    }
}

/// The tables `carry` left rows in, for `Unit::leak`: a run notes in `leak_hits` the ones it reads.
pub(super) fn leak(carry: Option<&Carried>) -> Leak {
    carry.map(|c| Arc::new(c.tables.clone()))
}

/// Why a codeunit outside the chain with handlers is refused after a member on the TestRunnerHub (`leg` 0): BC's CI
/// runs a codeunit with handlers through another runner than the TestRunnerHub (the file header of corpus:"LT QU Codeunit A"), so whether
/// it runs before or after the member is not pinned.
fn handlers_unpinned(lowered: &Lowered, oi: usize, leg: u8) -> Option<String> {
    (leg == 0 && has_handlers(lowered, oi)).then(|| HANDLERS_UNPINNED.to_string())
}

const HANDLERS_UNPINNED: &str = "an earlier codeunit with RequiredTestIsolation = Disabled wrote a table this test reads, \
     and whether BC runs this codeunit, which has handlers, before or after it is not pinned";

/// Whether codeunit `oi` has a method with handler functions: BC's CI runs it under runner 130450, not on the
/// TestRunnerHub (the file header of corpus:"LT QU Codeunit A").
pub(super) fn has_handlers(lowered: &Lowered, oi: usize) -> bool {
    lowered.program.objects[oi].routines.iter().any(|r| {
        r.attributes
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("HandlerFunctions"))
    })
}

/// The sequential strict walk (`strict_walk.rs` `Unpinned`): codeunit `oi` runs under runner 130450, hub-leg codeunit
/// `writer` left rows in a table its run read, and whether BC runs `oi` before or after `writer` is not pinned (corpus
/// issue #1559).
pub(super) fn place_unpinned(lowered: &Lowered, oi: usize, writer: usize) -> String {
    let name = &lowered.program.objects[writer].name;
    if has_handlers(lowered, oi) {
        format!(
            "\"{name}\", a codeunit on the TestRunnerHub, wrote a table this test reads, and whether BC runs this codeunit, \
             which has handlers, before or after it is not pinned"
        )
    } else {
        format!(
            "\"{name}\", a codeunit on the TestRunnerHub that comes after this codeunit in its suite, wrote a table this test \
             reads, and whether BC runs this codeunit before or after it is not pinned"
        )
    }
}

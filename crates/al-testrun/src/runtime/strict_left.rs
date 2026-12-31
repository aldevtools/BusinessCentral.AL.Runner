//! What the order probes of a corpus run changed in BC's order, for its default run (ADR-070 amendment 1).
//!
//! `CorpusRuntime::run_then_strict` runs the listed codeunits (`RunOptions::strict_after`) with `strict_order` first. The
//! walk records in `ChainReport::strict_left` which tables each of them changed ([`StrictLeft::record`]). The default run
//! gets the record (`RunOptions::strict_left`), and its walk asks it when a listed codeunit fails there
//! ([`StrictLeft::bound`]). Only a corpus run lists codeunits, so every other run has an empty record.

use super::run::Carried;
use super::*;
use std::collections::BTreeMap;

/// The tables each recorded codeunit (suite, id) changed in BC's order. A codeunit without a record is not known.
#[derive(Debug, Clone, Default)]
pub struct StrictLeft(BTreeMap<(usize, u32), BTreeSet<u32>>);

impl StrictLeft {
    /// Records what unit `u` left in BC's order, when its run `r` measured all of it: it ran under Disabled isolation,
    /// each of its tests passed, none after a refused step, and it changed no isolated storage and no number sequence.
    pub(super) fn record(&mut self, u: &Unit, r: &UnitResult, left: &Carried) {
        let (Ok(done), Some(changed)) = (&r.result, &left.changed) else {
            return;
        };
        let all_passed = !done.0.is_empty() && done.0.iter().all(|(_, o)| *o == Outcome::Pass);
        let ran_as_on_bc = done.5.after_refused.is_empty() && left.after_refused.is_none();
        if all_passed && ran_as_on_bc && left.storage.is_empty() {
            self.0.insert((u.si, u.id), changed.clone());
        }
    }

    /// Unit `u` ran in the default order and a test of it did not pass, so `left` names every table its code can reach as
    /// not known. When each test ran to an end and the codeunit is recorded, the tables not known are the recorded ones
    /// and those this run changed. A later reader of one of them stays refused (`Carried::unfinished`).
    pub(super) fn bound(&self, u: &Unit, r: &UnitResult, left: &mut Carried) {
        let (Ok(done), Some(recorded), Some(changed)) = (&r.result, self.0.get(&(u.si, u.id)), &left.changed) else {
            return;
        };
        let ended = (done.0.iter()).all(|(_, o)| matches!(o, Outcome::Pass | Outcome::Fail(_)));
        if left.unfinished.is_some() && left.after_refused.is_none() && ended {
            left.tables = recorded | changed;
            left.unknown = left.tables.clone();
            left.unbounded = false;
        }
    }

    /// Adds the record of another walk.
    pub(super) fn absorb(&mut self, other: StrictLeft) {
        self.0.extend(other.0);
    }
}

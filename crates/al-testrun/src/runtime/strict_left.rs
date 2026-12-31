//! What the order probes of a corpus run changed in BC's order, for its default run (ADR-070 amendment 1).
//!
//! `CorpusRuntime::run_then_strict` runs the listed codeunits (`RunOptions::strict_after`) with `strict_order` first. The
//! walk records in `ChainReport::strict_left` which tables each of them changed ([`StrictLeft::record`]). The default run
//! gets the record (`RunOptions::strict_left`), and its walk asks it when a listed codeunit fails there
//! ([`StrictLeft::bound`]). Only a corpus run lists codeunits, so every other run has an empty record.
//!
//! A record of a pass that ran through assumptions rests on them, and so does each test it lets run: [`LetRead`] hands
//! their ids on.

use super::run::Carried;
use super::*;
use al_builtins::assumptions::HitBits;
use std::collections::BTreeMap;

/// The tables each recorded codeunit (suite, id) changed in BC's order, and the assumptions its tests ran through there.
/// A codeunit without a record is not known.
#[derive(Debug, Clone, Default)]
pub struct StrictLeft(BTreeMap<(usize, u32), (BTreeSet<u32>, HitBits)>);

impl StrictLeft {
    /// Records what unit `u` left in BC's order, when its run `r` measured all of it: it ran under Disabled isolation,
    /// each of its tests passed, none after a refused step, and it changed no isolated storage and no number sequence.
    pub(super) fn record(&mut self, u: &Unit, r: &UnitResult, left: &Carried) {
        let (Ok(done), Some(changed)) = (&r.result, &left.changed) else {
            return;
        };
        let all_passed = !done.0.is_empty() && done.0.iter().all(|(_, o)| *o == Outcome::Pass);
        if all_passed && done.5.after_refused.is_empty() && left.storage.is_empty() {
            let ids = (done.3.iter().flat_map(|(_, ids)| ids)).fold(HitBits::EMPTY, |bits, a| bits.with(*a));
            self.0.insert((u.si, u.id), (changed.clone(), ids));
        }
    }

    /// Unit `u` ran in the default order and a test of it did not pass, so `left` names every table its code can reach as
    /// not known. When each test ran to an end and the codeunit is recorded, the tables not known are the recorded ones
    /// and those this run changed. A later reader of one of them stays refused (`Carried::unfinished`).
    pub(super) fn bound(&self, u: &Unit, r: &UnitResult, left: &mut Carried) {
        let (Ok(done), Some((recorded, ids)), Some(changed)) = (&r.result, self.0.get(&(u.si, u.id)), &left.changed)
        else {
            return;
        };
        let ended = (done.0.iter()).all(|(_, o)| matches!(o, Outcome::Pass | Outcome::Fail(_)));
        if left.unfinished.is_some() && left.after_refused.is_none() && ended {
            let not_known = recorded | changed;
            if *ids != HitBits::EMPTY {
                left.let_read = LetRead {
                    tables: &left.tables - &not_known,
                    every: left.unbounded,
                    ids: *ids,
                };
            }
            left.tables = not_known;
            left.unknown = left.tables.clone();
            left.unbounded = false;
        }
    }

    /// Adds the record of another walk.
    pub(super) fn absorb(&mut self, other: StrictLeft) {
        self.0.extend(other.0);
    }
}

/// The tables a record with assumptions lets the later codeunits read (`Carried::let_read`). Without the record a test
/// that reads one is refused, so a test that reads one has the record's ids.
#[derive(Debug, Clone, Default)]
pub(crate) struct LetRead {
    /// The tables. A run watches them beside `carry_after::Left::tables`, and a read of one makes no codeunit run again.
    pub(super) tables: BTreeSet<u32>,
    /// Without the record every table the chain names counts as not known (`Carried::unbounded`), later links' too.
    every: bool,
    ids: HitBits,
}

impl LetRead {
    /// What `left` hands on after the links before it, `before`; called before `carry_after::follow`. `read`: the run of
    /// this link read a table of `before.let_read`, so what it wrote rests on the ids too.
    pub(super) fn follow(left: &mut Carried, before: &Carried, read: bool) {
        let let_read = &mut left.let_read;
        let_read.tables.extend(&before.let_read.tables);
        let_read.every |= before.let_read.every;
        let_read.ids = let_read.ids | before.let_read.ids;
        if read || let_read.every {
            let_read.tables.extend(&left.tables);
        }
        if let_read.every {
            let_read.tables.extend(&before.tables);
        }
    }
}

/// Notes which tables of the carry (`Scratch::leak`) are in `hits`, the tables an OnRun or a test read or wrote, and
/// returns them. A hit in [`LetRead::tables`] adds the ids to this test and to `later`, the marks of the codeunit's later
/// tests: without the record they are refused from this test on (`carry_after::Refused::From`).
pub(super) fn note_hits(scratch: &mut Scratch, hits: &BTreeSet<u32>, later: &mut HitBits) -> BTreeSet<u32> {
    let Some(leak) = scratch.leak.clone() else {
        return BTreeSet::new();
    };
    if !leak.let_read.tables.is_disjoint(hits) {
        al_builtins::assumptions::add_hit_bits(leak.let_read.ids);
        *later = *later | leak.let_read.ids;
        scratch.read_let = true;
    }
    let tables = &leak.tables & hits;
    scratch.leak_hits.extend(&tables);
    tables
}

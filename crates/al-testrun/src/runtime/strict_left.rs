//! What the order probes of a corpus run changed in BC's order, for its default run (ADR-070 amendment 1).
//!
//! `CorpusRuntime::run_then_strict` runs the listed codeunits (`RunOptions::strict_after`) with `strict_order` first, each
//! after the unlisted codeunits that can leave something before it ([`hold_probes`]). The walk records in
//! `ChainReport::strict_left` which tables each codeunit changed ([`StrictLeft::record`]). The default run gets the record
//! of the listed ones (`RunOptions::strict_left`), and its walk asks it when one of them fails there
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

/// Whether the run in BC's order holds unit `u` for what it leaves to the codeunits after it: it runs under Disabled
/// isolation, it has a [`Unit::carry`] (the rows, isolated storage or numbers its OnRun keeps, the numbers its tests
/// take), or the known reach of its OnRun and tests writes a global of a SingleInstance codeunit or a number sequence
/// (a unit of the hub leg has no carry). Reach that is not known, the work date, the language and bound subscribers do
/// not count: the Limit of ADR-070 amendment 1.
fn can_leave_something(engine: &al_vm::Engine, lowered: &al_sema::lower::Lowered, u: &Unit) -> bool {
    use super::written::{ReachIndex, state, union_reach_has};
    u.isolation == TestIsolation::Disabled || u.carry.is_some() || {
        let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
        let roots = super::handlers::unit_roots(lowered, u.oi, true);
        let lasts = |&(o, _): &(usize, usize)| crate::login::single_instance(lowered, o);
        union_reach_has(&engine.events, lowered, &index, &roots, &|f| {
            f.state_writes & state::NUMBER_SEQUENCE != 0 || f.globals_written.iter().any(lasts)
        })
    }
}

/// Keeps of a run in BC's order the `probes` (`RunOptions::strict_probes`: app, codeunit id) and the codeunits that run
/// before one of them and can leave something ([`can_leave_something`]), also a `refused` one (suite, id, object, why),
/// which says nothing about what it would have left. `None`: the run keeps every codeunit.
/// `in_program_order` turns the app numbers of `opts` into those of `lowered`.
pub(super) fn hold_probes(
    units: &mut Vec<Unit>,
    refused: &mut Vec<(usize, u32, usize, String)>,
    engine: &al_vm::Engine,
    lowered: &al_sema::lower::Lowered,
    opts: &RunOptions,
    in_program_order: impl Fn(&[(usize, u32)]) -> Vec<(usize, u32)>,
) {
    let Some(probes) = opts.strict_probes.as_deref().map(in_program_order) else {
        return;
    };
    let is_probe = |oi: usize, id: u32| probes.contains(&(lowered.program.objects.heads()[oi].app as usize, id));
    // The highest id of a probe per suite and leg (`true`: the hub leg).
    let mut last: BTreeMap<(usize, bool), u32> = BTreeMap::new();
    let places = (units.iter().map(|u| (u.si, u.hub_leg, u.id, u.oi)))
        .chain(refused.iter().map(|(si, id, oi, _)| (*si, true, *id, *oi)));
    for (si, hub_leg, id, _) in places.filter(|&(_, _, id, oi)| is_probe(oi, id)) {
        let highest = last.entry((si, hub_leg)).or_insert(id);
        *highest = id.max(*highest);
    }
    // The order of `strict_walk.rs` `groups`: a suite's hub leg, then the codeunits runner 130450 runs, each by id.
    let before_a_probe = |si: usize, hub_leg: bool, id: u32| {
        last.get(&(si, hub_leg)).is_some_and(|highest| id < *highest) || (hub_leg && last.contains_key(&(si, false)))
    };
    units.retain(|u| {
        is_probe(u.oi, u.id) || (before_a_probe(u.si, u.hub_leg, u.id) && can_leave_something(engine, lowered, u))
    });
    refused.retain(|(si, id, oi, _)| is_probe(*oi, *id) || before_a_probe(*si, true, *id));
}

impl StrictLeft {
    /// Records what unit `u` left in BC's order, when its run `r` measured all of it: it ran under Disabled isolation,
    /// each of its tests passed, none after a refused step, and it changed no isolated storage and no number sequence.
    /// `before`: what the codeunits before it left. When one of them was refused or did not end, the rows `u` met are not
    /// BC's, and `u` is not recorded.
    pub(super) fn record(&mut self, u: &Unit, r: &UnitResult, left: &Carried, before: Option<&Carried>) {
        let (Ok(done), Some(changed)) = (&r.result, &left.changed) else {
            return;
        };
        let known_start = before.is_none_or(|b| b.unfinished.is_none());
        let all_passed = !done.0.is_empty() && done.0.iter().all(|(_, o)| *o == Outcome::Pass);
        if known_start && all_passed && done.5.after_refused.is_empty() && left.storage.is_empty() {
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

    /// The record of the `listed` codeunits (run name, id) alone; `suites` are the run's names.
    pub(super) fn of_listed(&self, suites: &[String], listed: &BTreeSet<(String, u32)>) -> StrictLeft {
        let is_listed = |(si, id): &(usize, u32)| listed.contains(&(suites[*si].clone(), *id));
        StrictLeft(
            self.0
                .iter()
                .filter(|(k, _)| is_listed(k))
                .map(|(k, v)| (*k, v.clone()))
                .collect(),
        )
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

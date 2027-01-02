//! The walk of the carry chain (`corpus.rs`).
//!
//! The chain runs its codeunits one after the other on the walk's thread, in its order, each from what the ones before
//! it in its suite left (`Carried`). Under runner 130450 a codeunit hands on the state it started from with what it
//! changed there: the numbers its tests took from the sequences of that state (`numbers_taken.rs`), what its OnRun
//! trigger wrote, and the rows the runner writes for it (`suite_rows.rs`). The walk is always serial (ADR-070,
//! migration step 1: the runs ahead on helper threads of ADR-066 amendments 8, 10 and 11 are gone).
//!
//! `ChainWalk::sequential` (ADR-070, migration step 2; `strict_walk.rs`): the walk of one BC session of the plain
//! sequential strict run. Every unit is a member, a unit that leaves nothing leaves the state it was given, every member
//! keeps the single instances of the one before it, and the members after one that stopped the session are flagged.
//!
//! The walk of the carry chain (`ChainWalk::walk`), always serial on the walk's thread (ADR-070 step 1 deleted the
//! run-ahead helper threads, `chain_runs.rs` and `al-vm` `baseline/delta.rs`). `ChainWalk::sequential` (the
//! `--strict-order` walk of one BC session, `strict_walk.rs`): the walk moves the single instances from member to
//! member of a BC session through `run::LANE_SINGLES` (`KeptSingles`; `starts_fresh`: a new suite or hub leg, a refused
//! link or a member with a test refused mid-run starts fresh); `ChainReport::singles_kept` and `singles_read_carried`
//! count for `--timings`.

use super::carry_after::{After, Ran};
use super::corpus::observed_detail;
use super::not_run_link::not_run_link;
use super::onrun_held::Earlier;
use super::*;

/// A member of the chain: a codeunit to run (an index into the units), or one with RequiredTestIsolation = Disabled
/// that is not run (object, why).
#[derive(Clone)]
pub(super) enum Link {
    Run(usize),
    Refused(usize, String),
    /// BcContainerHelper's discovery pass of the suite, before its first codeunit (ADR-074, `discovery.rs`).
    Discovery(Arc<super::discovery::Pass>),
}

/// What a chain member left, with what the ones before it in its suite left: (suite, id, leg, carried).
pub(super) type Carry = (usize, u32, u8, super::run::Carried);

/// The run of one chain walk.
#[derive(Clone, Copy)]
pub(super) struct ChainWalk<'a> {
    pub engine: &'a Arc<al_vm::Engine>,
    pub lowered: &'a Lowered,
    /// The install baseline the chain of each suite starts from.
    pub baseline: Option<&'a al_vm::Baseline>,
    pub units: &'a [Unit],
    /// `RunOptions::trace` (`--explain`): note the detail of each test.
    pub trace: bool,
    pub limit: Option<std::time::Duration>,
    /// The run's test threads and their memory (`memory.rs`): the walk's own run counts as a running codeunit.
    pub pool: &'a super::memory::Pool,
    /// ADR-070 step 2: this is the walk of one BC session of the sequential strict run (`strict_walk.rs`); see the head of
    /// the file. The caller runs it on a thread of its own that already counts as a running codeunit.
    pub sequential: bool,
    /// The sequential walk's runner 130450 codeunits whose place against some hub-leg writers is not pinned
    /// (`strict_walk.rs` `groups`).
    pub unpinned: Option<&'a super::strict_walk::Unpinned>,
    /// The default order: the BC sessions of the run and the codeunits not run ([`Earlier`]).
    pub lane: Option<DefaultOrder<'a>>,
}

/// [`ChainWalk::lane`].
type DefaultOrder<'a> = (&'a super::single_lane::Lane<'a>, &'a [(usize, u32, usize, String)]);

/// The single instances the walk keeps from member to member (`ChainWalk::sequential`): which BC session they belong
/// to, the globals the members of that session wrote so far with the member (unit) that wrote each last, and what a
/// fresh instance holds in each global (ADR-058 amendment 1, decision 4: the reason of a flip names the last writer).
#[derive(Default)]
struct KeptSingles {
    session: Option<(usize, bool)>,
    last: std::collections::BTreeMap<al_vm::single_track::GlobalKey, usize>,
    fresh: std::collections::BTreeMap<al_vm::single_track::GlobalKey, al_vm::single_track::Fp>,
}

impl KeptSingles {
    /// The next member belongs to BC session `key` (suite, hub leg); `None`: a member that is not run. A new session
    /// starts with fresh single instances, and so does the member after one that is not run.
    fn enter(&mut self, key: Option<(usize, bool)>) {
        if starts_fresh(self.session, key) {
            super::run::LANE_SINGLES.with(|c| {
                if let Some(slot) = c.borrow_mut().as_mut() {
                    *slot = None;
                }
            });
            self.last.clear();
            self.fresh.clear();
        }
        self.session = key;
    }

    /// Member run `r` of unit `k` ended. Counts a member that read first a global an earlier member of its session wrote, and returns the globals
    /// it read with a carried value that differs from a fresh instance's, each with its last writer (ADR-058 amendment
    /// 1, decision 2: a suspect).
    /// `past_stop`: the single instances moved on past a test refused while it ran (`Scratch::singles_past_stop`).
    fn left(
        &mut self,
        k: usize,
        r: &UnitResult,
        past_stop: bool,
        report: &mut super::ChainReport,
    ) -> Vec<(al_vm::single_track::GlobalKey, usize)> {
        report.singles_kept += 1;
        let Ok(done) = &r.result else {
            self.enter(None);
            return Vec::new();
        };
        let Some(o) = done.5.singles_out.as_ref() else {
            return Vec::new();
        };
        if o.observed.keys().any(|g| self.last.contains_key(g)) {
            report.singles_read_carried += 1;
        }
        for (g, f) in &o.fresh {
            self.fresh.entry(*g).or_insert_with(|| f.clone());
        }
        let reads = super::single_fresh::carried_reads(&o.observed, &self.last, &self.fresh);
        if o.refused && !past_stop {
            // `run.rs` `singles_out` handed nothing on (R3): the next member starts fresh.
            self.last.clear();
            self.fresh.clear();
        } else {
            self.last.extend(o.wrote.iter().map(|g| (*g, k)));
        }
        reads
    }
}

/// Whether the member after one of BC session `before` starts with fresh single instances when it belongs to BC
/// session `next` (suite, hub leg; `None`: a member that is not run, or none before). ADR-066 amendment 8, decision 2:
/// a new BC session starts fresh, and so does a member that is not run and the member after it (R3 of amendment 3).
fn starts_fresh(before: Option<(usize, bool)>, next: Option<(usize, bool)>) -> bool {
    next.is_none() || before != next
}
impl ChainWalk<'_> {
    /// Runs the chain in its order and returns what each member left. `slots` takes the result of each member that
    /// ran, `details` the detail of each test under `trace`, `report` the members.
    pub(super) fn walk(
        &self,
        chain: Vec<(usize, u8, u32, Link)>,
        slots: &mut dyn FnMut(usize, UnitResult),
        details: &mut std::collections::HashMap<(usize, u32, String), explain::TestDetail>,
        report: &mut super::ChainReport,
    ) -> Vec<Carry> {
        let (engine, lowered, units) = (self.engine, self.lowered, self.units);
        let name_of = |oi: usize| lowered.program.objects[oi].name.clone();
        // Per suite, in id order: the codeunit id and what it left, with the tables of every one before it.
        let mut carried: Vec<Carry> = Vec::new();
        // The sequential walk keeps the SingleInstance state from member to member of a BC session (suite and hub leg),
        // as BC's one test-runner session does (P7: `corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft`); `run.rs` `LANE_SINGLES` moves it. The
        // default walk starts each member with fresh single instances.
        let keep = self.sequential;
        let mut singles = KeptSingles::default();
        let mut first_runs = super::onrun_held::FirstRuns::default();
        // Sequential: the first member that stopped the session (a test refused while it ran, a time-limit stop, a codeunit
        // not run as a whole); every later member is flagged (ADR-083, `strict_walk::Stopped`).
        let mut taint = super::strict_walk::Stopped::default();
        let mut hub_left = super::strict_walk::HubLeft::default();
        super::run::CARRIED.with(|c| c.borrow_mut().take());
        if keep {
            super::run::LANE_SINGLES.with(|c| *c.borrow_mut() = Some(None));
        }
        for (si, leg, id, link) in chain {
            if keep {
                singles.enter(match &link {
                    Link::Run(k) => Some((si, units[*k].hub_leg)),
                    Link::Discovery(p) => Some((si, units[p.unit].hub_leg)),
                    // BC runs it and it may change the single instances: what it would leave is not known (R3).
                    Link::Refused(..) => None,
                });
                first_runs.enter(singles.session);
            }
            let before = carried.iter().rev().find(|(s, _, _, _)| *s == si);
            let hub_oi = match &link {
                Link::Run(k) if units[*k].hub_leg => Some(units[*k].oi),
                Link::Refused(oi, _) => Some(*oi),
                _ => None,
            };
            // Whether this link is a hub writer of the shape measured, as `strict_walk.rs` `groups` counts the writers: one
            // that leaves nothing or a discovery pass is no writer, a refused one is not measured.
            let disabled_writer = match &link {
                Link::Run(k) => {
                    super::carry_after::writer_disabled(&units[*k]) || super::strict_walk::leaves_nothing(&units[*k])
                }
                Link::Discovery(_) => true,
                Link::Refused(..) => false,
            };
            // A run link that ran to a result and read nothing a link before it left unknown (`After::refusal`): what it
            // wrote is known (`Carried::unknown`).
            let mut known_run = false;
            // It is not, but what it did to isolated storage is (`After::onrun_known`).
            let mut onrun_known = false;
            // Whether it read what a link before it left after a refused step: it ran flagged (`After::mark`).
            let mut read_flagged = false;
            let link_oi = match &link {
                Link::Run(k) => units[*k].oi,
                Link::Refused(oi, _) => *oi,
                Link::Discovery(p) => units[p.unit].oi,
            };
            let discovery = matches!(link, Link::Discovery(_));
            // Whether the run of a run link made a NumberSequence call (`carry_after.rs` `follow`).
            let mut called_sequences = false;
            let mut left = match link {
                Link::Run(k) => {
                    let start = match before {
                        Some((_, _, _, c)) => c.baseline.as_ref(),
                        None => self.baseline,
                    };
                    let mut u = units[k].clone();
                    u.leak = super::carry_after::leak(before.map(|(_, _, _, c)| c));
                    u.singles_past_stop = self.sequential;
                    super::discovery::skip_methods_if_raised(&mut u, &report.discovery_raised);
                    let after = before.map(|(_, _, leg, b)| After::new(engine, lowered, b, units[k].oi, *leg));
                    // Sequential: a 130450 codeunit whose place against some hub-leg writers is not pinned
                    // (`strict_walk.rs` `groups`) is refused when it read what those writers left.
                    let unplaced = |r: &UnitResult| {
                        (self.unpinned.and_then(|u| u.get(&id)))
                            .and_then(|w| hub_left.refusal(w, lowered, units[k].oi, r))
                    };
                    let login_only = |r: &UnitResult| after.as_ref().is_some_and(|a| a.login_only(r).is_some());
                    let all = |r: &UnitResult| login_only(r) || unplaced(r).is_some();
                    // `--explain` names where a test of the chain failed too (al-runner issue 6924).
                    let mut observe = |name: &str, _: &Outcome, seen: &Observed| {
                        details.insert((si, id, name.to_lowercase()), observed_detail(lowered, seen));
                    };
                    // The walk's own run counts as a running codeunit (ADR-066 amendment 10): its growth is the cost of
                    // a thread. The walk's thread never ends for memory.
                    let running = (!self.sequential).then(|| self.pool.enter());
                    let held = self.sequential && super::strict_walk::singles_held();
                    let member = super::onrun_held::Member {
                        lowered,
                        after: after.as_ref(),
                        written: &singles.last,
                        whole: &all,
                    };
                    let ran = first_runs.run(&mut u, &member, &mut |u| {
                        let trace: Option<&mut Observer> = self.trace.then_some(&mut observe);
                        super::not_run_link::STOPPED.with(|s| *s.borrow_mut() = Some(None));
                        run_unit(engine, lowered, start, u, trace, self.limit)
                    });
                    let mut r = ran.r;
                    drop(running);
                    let mut left = super::run::CARRIED.with(|c| c.borrow_mut().take());
                    let stopped = super::not_run_link::STOPPED.with(|s| s.borrow_mut().take()).flatten();
                    let plain = self.sequential && super::strict_walk::leaves_nothing(&units[k]);
                    // A codeunit whose tests roll back and whose OnRun cannot write leaves nothing in the database even
                    // when it was not run: the later codeunits are flagged when they can read what it changed, not refused.
                    if plain && left.is_none() {
                        left = Some(super::run::Carried::nothing());
                    }
                    let earlier = (self.lane).map(|(lane, refused)| Earlier::new(lane, refused, k));
                    // The single instances that the strict walk hands on are not BC's after a codeunit that stopped.
                    let after_stop = taint.any();
                    let served = after.as_ref().map(|after| {
                        let rerun = super::onrun::Rerun {
                            engine,
                            lowered,
                            unit: &u,
                            limit: self.limit,
                            trace: self.trace,
                            held: ran.held,
                            earlier,
                            details,
                        };
                        super::onrun::serve(after, &mut r, ran.left, &all, rerun)
                    });
                    if self.sequential {
                        // After the second run, whose results the flag holds for too.
                        let dropped = held && !super::strict_walk::singles_held();
                        let name = &lowered.program.objects[units[k].oi].name;
                        super::strict_walk::after_run(&mut taint, name, &mut r, dropped);
                    }
                    let reads = if keep {
                        singles.left(k, &r, super::strict_walk::singles_held(), report)
                    } else {
                        Vec::new()
                    };
                    if !reads.is_empty() {
                        // ADR-058 amendment 1: noted for the stability report and `--timings`.
                        let c = super::single_fresh::carried_codeunit(self.lowered, self.units, k, true, &reads);
                        report.carried.push(c);
                    }
                    report.members.push(super::ChainEntry {
                        id,
                        name: name_of(units[k].oi),
                        why: if plain {
                            super::ChainWhy::InOrder
                        } else {
                            super::chain::member_why(units[k].isolation, units[k].carry)
                        },
                        took: r.took,
                        left: super::chain::left_something(left.as_ref()),
                    });
                    // A codeunit that left nothing new (`numbers_taken.rs`) leaves the state it was given, not the
                    // session's: under the baseline rule check that session started on an empty store.
                    if let Some(l) = left.as_mut().filter(|l| l.baseline.is_none()) {
                        l.baseline = start.cloned();
                    }
                    if let (Some((_, _, _, b)), Some(after), Some(served)) = (before, &after, served) {
                        let unpinned = unplaced(&r);
                        let whole = after.login_only(&r).or(unpinned.as_ref());
                        called_sequences = (r.result.as_ref())
                            .is_ok_and(|done| done.5.calls.kinds.contains(al_vm::StorageKind::Sequences));
                        let refused = super::carry_after::Refused::with_whole(served.refused, whole);
                        known_run = r.result.is_ok() && refused.is_none() && served.run_known;
                        super::onrun::count_second(left.as_mut(), served.second);
                        if let Some(left) = &mut left {
                            left.onrun_named_changed =
                                units[k].isolation != TestIsolation::Disabled && after.named_changed(&r);
                        }
                        onrun_known = units[k].isolation == TestIsolation::Disabled
                            && super::onrun::runs_twice(lowered, units[k].oi)
                            && served.onrun_known;
                        if let (Some(refused), Ok(done)) = (&refused, &mut r.result) {
                            refused.apply(&mut done.0);
                        }
                        read_flagged = b.after_refused.is_some() && after.read(&r);
                        // A run refused in part still ran its other tests from the carry.
                        after.mark(&mut r);
                    }
                    if let Some(left) = (left.as_mut())
                        .filter(|l| l.partial() && units[k].isolation == TestIsolation::Disabled)
                        .filter(|_| {
                            let read_unlike = before.is_some() && (!known_run || read_flagged);
                            read_unlike || after_stop || earlier.is_some_and(|e| e.can_write_what(engine, [&r, &r]))
                        })
                    {
                        super::not_run_link::count_whole(engine, lowered, units[k].oi, left);
                    }
                    if !self.sequential {
                        r.note_carry(carried.iter().rposition(|c| c.0 == si), Some(carried.len()));
                    }
                    slots(k, r);
                    left.unwrap_or_else(|| {
                        not_run_link(
                            engine,
                            lowered,
                            units[k].oi,
                            units[k].isolation != TestIsolation::Disabled,
                            "it was not run as a whole".into(),
                            stopped.as_ref(),
                        )
                    })
                }
                Link::Discovery(p) => self.discover(si, &p, &mut taint, report),
                Link::Refused(oi, why) => {
                    if self.sequential {
                        // `KeptSingles::enter(None)` dropped the single instances the session held (review finding 1).
                        taint.note(&lowered.program.objects[oi].name, &why);
                    }
                    report.members.push(super::ChainEntry {
                        id,
                        name: name_of(oi),
                        why: super::ChainWhy::NotRun,
                        took: std::time::Duration::ZERO,
                        left: true,
                    });
                    not_run_link(engine, lowered, oi, false, why, None)
                }
            };
            if let (Some(oi), Some(_)) = (hub_oi, self.unpinned) {
                hub_left.note(id, oi, &left);
            }
            // A link that leaves the state it was given (`baseline: None`) and has no link before it in its suite
            // leaves the walk's start: the first member that was not run would otherwise hand the later ones no
            // install baseline (tests/suite/refused_chain_link.rs).
            if before.is_none() && left.baseline.is_none() {
                left.baseline = self.baseline.cloned();
            }
            if let Some((_, _, _, b)) = before {
                // The stores BC's run of it may have changed otherwise, when it is not a known run or read what a link after a
                // refused step left: both when it runs code that the reach of `link_oi` does not name.
                let can_change = match known_run && !read_flagged {
                    true => al_vm::StorageKinds::NONE,
                    false if discovery || self.runner_code(si) => al_vm::StorageKinds::ALL,
                    false => {
                        let reach = super::not_run_link::changeable_storage(engine, lowered, link_oi);
                        left.storage.kinds | left.changeable | reach
                    }
                };
                let can_change = match onrun_known && !read_flagged && !self.runner_code(si) {
                    true => can_change.without(al_vm::StorageKind::IsolatedStorage),
                    false => can_change,
                };
                if left.partial() || b.partial() {
                    left.changeable |= can_change;
                }
                let ran = match known_run {
                    true => Ran::Known,
                    false => Ran::NotKnown {
                        can_change,
                        takes_numbers: !b.followed.is_empty()
                            && (called_sequences
                                || super::not_run_link::can_change_sequences(engine, lowered, link_oi, &b.followed)),
                    },
                };
                super::carry_after::follow(&mut left, b, ran);
            }
            left.hub_disabled = disabled_writer && before.is_none_or(|(_, _, _, b)| b.hub_disabled);
            carried.push((si, id, leg, left));
            // The sequential walk needs only the last: each carries the tables and flags of the ones before it.
            if self.sequential && carried.len() > 1 {
                carried.drain(..carried.len() - 1);
            }
        }
        if keep {
            super::run::LANE_SINGLES.with(|c| *c.borrow_mut() = None);
        }
        carried
    }

    /// Whether the codeunits of suite `si` run through a test runner codeunit other than the TestRunnerHub (`Unit::runner`, or
    /// `run.rs` `runner_disabled`): its triggers can change either store, and no reach of a test codeunit names them.
    fn runner_code(&self, si: usize) -> bool {
        (self.units.iter())
            .any(|u| u.si == si && !u.hub && (u.runner.is_some() || u.isolation == TestIsolation::Disabled))
    }

    /// Runs BcContainerHelper's discovery pass `p` of suite `si` from the walk's start and returns what it left
    /// (`discovery::run_pass`); notes the codeunits whose OnRun raised in `report`.
    fn discover(
        &self,
        si: usize,
        p: &super::discovery::Pass,
        taint: &mut super::strict_walk::Stopped,
        report: &mut super::ChainReport,
    ) -> super::run::Carried {
        let mut u = self.units[p.unit].clone();
        u.discovery = Some(p.objects.clone());
        u.run_only = super::RunOnly::nothing();
        u.leak = None;
        u.carry = None;
        let running = (!self.sequential).then(|| self.pool.enter());
        let r = run_unit(self.engine, self.lowered, self.baseline, &u, None, self.limit);
        drop(running);
        let left = super::run::CARRIED.with(|c| c.borrow_mut().take());
        let found = super::discovery::take_found();
        report
            .discovery_raised
            .extend(found.raised.into_iter().map(|id| (si, id)));
        report.discovery_refused.extend(found.refused.map(|why| (si, why)));
        report
            .discovery_singles
            .extend(found.singles.into_iter().map(|g| (si, g)));
        report
            .discovery_wrote
            .extend(found.wrote.into_iter().map(|(id, t, st)| (si, id, t, st)));
        report.members.push(super::ChainEntry {
            id: 0,
            name: "BcContainerHelper discovery pass".into(),
            why: super::ChainWhy::Discovery,
            took: r.took,
            left: true,
        });
        match (left, &r.result) {
            (Some(left), Ok(_)) => left,
            (_, Err(panic)) => {
                taint.note("BcContainerHelper discovery pass", panic);
                super::discovery::not_known(panic)
            }
            (None, Ok(_)) => super::discovery::not_known("it was refused before it ran"),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::starts_fresh;

    /// ADR-066 amendment 8, decision 2: which member of the walk starts with fresh single instances.
    #[test]
    fn a_member_starts_fresh_at_a_session_boundary_and_after_a_member_that_is_not_run() {
        // The first member of the walk.
        assert!(starts_fresh(None, Some((0, true))));
        // The same suite and hub leg: the state moves on.
        assert!(!starts_fresh(Some((0, true)), Some((0, true))));
        // Another hub leg or another suite: a new BC session.
        assert!(starts_fresh(Some((0, true)), Some((0, false))));
        assert!(starts_fresh(Some((0, false)), Some((1, false))));
        // A refused member (not run): what BC's run of it would leave is not known, so nothing is handed on.
        assert!(starts_fresh(Some((0, true)), None));
        // The member after a refused one, in the same session as the one before the refused member.
        assert!(starts_fresh(None, Some((0, true))));
    }
}

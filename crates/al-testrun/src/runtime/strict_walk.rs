//! The plain sequential strict run (ADR-070; `RunOptions::strict_order`, `--strict-order`).
//!
//! BC runs all test codeunits of a run in one session, in order. Here each BC session ([`super::single_lane::keyed_streams`]:
//! the suite and its hub leg, or each line of `--test-suites`) runs its test codeunits one after the other on one thread,
//! in BC's order, and different BC sessions run in parallel with each other, as on BC (they never share state there
//! either). The single instances, the committed rows, the number sequence values and the isolated storage move from
//! codeunit to codeunit as `chain_walk.rs` carries them (`ChainWalk::sequential`); there is no run ahead and no run
//! again. The result is exact by construction (P7: `corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft` against
//! `corpus:"CU P7 A Setter"/OnRun, corpus:"CU P7 A Setter"/P7A_SetsSingleInstanceValueAndInsertsRows, corpus:"CU P7 A Setter"/P7A_SecondTestSeesFirstTestsStateAndRows`), except after a test the runtime could not run to its end: the later codeunits of that
//! session are flagged (`Assumption::RanAfterRefusedStep`), as their state is no longer BC's.
//!
//! A suite's hub leg and the codeunits runner 130450 runs share one database in BC, so they are one walk: the hub leg
//! first, then the rest, the single instances starting fresh at that boundary (`chain_walk.rs` `starts_fresh`). That
//! the hub leg runs first is not pinned (`the file header of corpus:"LT RQ Codeunit A"` states it in the header only; corpus issue #1559): a
//! runner 130450 codeunit that read what a hub-leg writer of unknown place left is refused ([`Unpinned`], [`HubLeft`]).
//!
//! `groups` makes one walk per BC session from `single_lane.rs` `keyed_streams` (suite and hub leg, or each
//! `--test-suites` line; the hub leg first, then the rest, refused Disabled links at their place) and gives each runner
//! 130450 codeunit whose place against hub-leg writers is not pinned those writers (`Unpinned`: a codeunit with handlers
//! gets every writer, another the writers placed after it); the walk notes what each hub-leg member left by itself
//! (`HubLeft::note`) and refuses such a codeunit only when its run read a table those writers left rows in
//! (`Scratch::leak_hits`, `HubLeft::refusal`). `StrictRun::run` walks them with `ChainWalk` in `sequential` mode (every
//! unit a member, `ChainWhy::InOrder` for one that leaves nothing, single instances kept from member to member) in
//! parallel, one thread per walk (`threads::run_parallel`), and merges results, details and the chain report.
//! `stops_session`/`after_run`: a test refused while it ran, a time-limit stop, a codeunit none of whose tests ran or a
//! panic stops the session; `strict_taint.rs` (`Taint`, `unit_facts`) flags a later codeunit
//! `Assumption::RanAfterRefusedStep` only when its reach can read what the stopped (or flagged) codeunits' reach could
//! have changed (`ReachFacts::changes_read_by`; an unknown reach on either side flags, a panic, a codeunit refused as a
//! whole after its session started or a codeunit that is not run drops the single instances and flags all later ones
//! (`strict_walk::singles_held` before and after each run, `Scratch::hands_on_none`); after a test refused while it ran
//! the single instances move on, `Unit::singles_past_stop`).

use super::chain_walk::{ChainWalk, Link};
use super::single_lane::{Stream, keyed_streams};
use super::*;

/// One member of a walk, as `ChainWalk::walk` takes it: (suite, leg, codeunit id, what to do). The leg is the carry chain's
/// (`corpus.rs`): 0 on the TestRunnerHub, 1 under runner 130450.
pub(super) type Item = (usize, u8, u32, Link);

/// The codeunits under runner 130450 of a walk whose place against some hub-leg writers is not pinned, each (codeunit id)
/// with those writers' ids in place order. A writer is a hub-leg codeunit that can leave rows ([`leaves_nothing`] is
/// false, or it is not run); it counts for a codeunit with handlers, or for one that comes before it in its suite
/// (`groups`). No corpus case measures whether BC runs the 130450 leg before or after the hub leg (corpus issue #1559).
pub(super) type Unpinned = std::collections::BTreeMap<u32, Vec<u32>>;

/// What each hub-leg member of a walk left by itself: (codeunit id) -> (object, tables it left rows in). Read by the
/// members of [`Unpinned`]. Isolated storage and numbers a hub-leg member changed need no entry: every later member whose
/// reach can touch them is refused already (`carry_after.rs` `After::refusal`, `Carried::storage_why`).
#[derive(Default)]
pub(super) struct HubLeft(std::collections::BTreeMap<u32, (usize, BTreeSet<u32>)>);

impl HubLeft {
    /// Hub-leg member `id` (object `oi`) left `left`, before what the members before it left is added.
    pub(super) fn note(&mut self, id: u32, oi: usize, left: &super::run::Carried) {
        self.0.insert(id, (oi, left.tables.clone()));
    }

    /// Why run `r` of codeunit `oi`, whose place against `writers` is not pinned, is refused: it read a table one of them
    /// left rows in (`Scratch::leak_hits`). Names the first such writer (`carry_after.rs` `place_unpinned`).
    pub(super) fn refusal(
        &self,
        writers: &[u32],
        lowered: &al_sema::lower::Lowered,
        oi: usize,
        r: &UnitResult,
    ) -> Option<String> {
        let hits = &r.result.as_ref().ok()?.5.leak_hits;
        let (w, _) = writers
            .iter()
            .filter_map(|w| self.0.get(w))
            .find(|(_, tables)| !hits.is_disjoint(tables))?;
        Some(super::carry_after::place_unpinned(lowered, oi, *w))
    }
}

/// A unit that leaves nothing for the later codeunits: its isolation rolls its tests back and its OnRun cannot write
/// (`Unit::carry` is the static analysis of that, `chain::carry_why`).
pub(super) fn leaves_nothing(u: &Unit) -> bool {
    u.isolation != TestIsolation::Disabled && u.carry.is_none()
}

/// Whether the run of a unit ends its BC session's exactness: a test was refused while it ran or stopped by the time limit,
/// or no test of it ran at all (it was refused as a whole, or panicked). BC ran what the runtime could not, so what the
/// session holds afterwards is not BC's.
pub(super) fn stops_session(r: &UnitResult) -> bool {
    match &r.result {
        Err(_) => true,
        Ok(done) => {
            done.5.refused_mid_run
                || (!done.0.is_empty() && done.0.iter().all(|(_, o)| matches!(o, Outcome::NotRun(_))))
        }
    }
}

/// Whether the walk's slot holds single instances to hand to the next unit (`run.rs` `LANE_SINGLES`).
pub(super) fn singles_held() -> bool {
    super::run::LANE_SINGLES.with(|c| matches!(*c.borrow(), Some(Some(_))))
}

/// Whether the next unit gets a single instance, temporary table or manual binding of an earlier codeunit: the slot is
/// filled after every codeunit, also when it holds none.
pub(super) fn hands_on_singles() -> bool {
    super::run::LANE_SINGLES.with(|c| matches!(&*c.borrow(), Some(Some(moved)) if !moved.is_empty()))
}

/// The first codeunit of a sequential walk that stopped its BC session (ADR-083): every codeunit after it is flagged.
#[derive(Default)]
pub(super) struct Stopped(Option<super::after_refused::Step>);

impl Stopped {
    /// Whether a codeunit stopped the session.
    pub(super) fn any(&self) -> bool {
        self.0.is_some()
    }

    /// Notes that codeunit `name` stopped the session for reason `why`, unless one stopped before.
    pub(super) fn note(&mut self, name: &str, why: &str) {
        self.0
            .get_or_insert_with(|| super::after_refused::Step::new(&format!("refused codeunit {name}"), why));
    }
}

/// A unit of a sequential walk ran (`r`): flags it when a unit before it stopped the session, and notes it when it stopped
/// the session itself. `dropped`: the unit was handed single instances and handed none on ([`singles_held`] before and
/// after its run): it panicked, a test of it panicked (`Scratch::hands_on_none`), or it was refused as a whole after its
/// session started.
pub(super) fn after_run(stopped: &mut Stopped, name: &str, r: &mut UnitResult, dropped: bool) {
    if let Some(step) = &stopped.0 {
        super::after_refused::mark_unit(r, step);
    }
    if stops_session(r) || dropped {
        stopped.note(name, &stop_reason(r));
    }
}

/// Why a unit stopped its session, for the reporter line of the codeunits after it.
fn stop_reason(r: &UnitResult) -> String {
    match &r.result {
        Err(why) => why.to_string(),
        Ok(done) => (done.0.iter())
            .find_map(|(t, o)| match o {
                Outcome::NotRun(why) => Some(format!("{t}: {why}")),
                _ => None,
            })
            // Its tests ran after a refused step of its own (its OnRun, a runner step, install code): name the first.
            .or_else(|| {
                let (t, steps) = done.5.after_refused.first()?;
                Some(format!("{t}: ran after {}", steps.first()?.text()))
            })
            .unwrap_or_else(|| "a test panicked".into()),
    }
}

/// The walks of a run, one per BC session: each `Item` list is in BC's order. `refused` are the codeunits with
/// RequiredTestIsolation = Disabled that are not run (`Link::Refused`), at their place in the hub leg of their suite.
pub(super) fn groups(
    units: &[Unit],
    handlers: &dyn Fn(usize, bool) -> bool,
    place: &dyn Fn(usize, u32) -> u32,
    suites: Option<&crate::test_suites::TestSuites>,
    refused: &[(usize, u32, usize, String)],
) -> Vec<(Vec<Item>, Unpinned)> {
    struct Group {
        suite: usize,
        si: usize,
        hub: Vec<(u64, Item)>,
        rest: Vec<(u64, Item)>,
    }
    let mut out: Vec<Group> = Vec::new();
    for Stream {
        suite,
        si,
        hub_leg,
        members,
    } in keyed_streams(units, place, &|_| true, suites)
    {
        let alone = suite == usize::MAX;
        if alone || !out.last().is_some_and(|g| (g.suite, g.si) == (suite, si)) {
            out.push(Group {
                suite,
                si,
                hub: Vec::new(),
                rest: Vec::new(),
            });
        }
        let g = out.last_mut().expect("a group");
        let items = members
            .into_iter()
            .map(|(p, k)| (p, (units[k].si, u8::from(!hub_leg), units[k].id, Link::Run(k))));
        if hub_leg {
            g.hub.extend(items)
        } else {
            g.rest.extend(items)
        }
    }
    // A codeunit that is not run sits in the hub leg of each session that lists it (without a suites file: the run's).
    let index = suites.map(|s| s.index());
    for (si, id, oi, why) in refused {
        let places: Vec<(usize, u64)> = match &index {
            None => vec![(0, u64::from(place(*si, *id)))],
            Some(ix) => ix
                .get(id)
                .map(|v| v.iter().map(|&(s, p)| (s, p as u64)).collect())
                .unwrap_or_default(),
        };
        for (suite, p) in places {
            if let Some(g) = out.iter_mut().find(|g| (g.suite, g.si) == (suite, *si)) {
                g.hub.push((p, (*si, 0, *id, Link::Refused(*oi, why.clone()))));
            }
        }
    }
    out.into_iter()
        .map(|mut g| {
            g.hub.sort_by_key(|(p, _)| *p);
            let writers: Vec<(u64, u32, bool)> = g
                .hub
                .iter()
                .filter(|(_, item)| match &item.3 {
                    Link::Run(k) => !leaves_nothing(&units[*k]),
                    Link::Refused(..) => true,
                    Link::Discovery(_) => false,
                })
                .map(|(p, item)| {
                    // A refused writer is not measured: its isolation is not known to run.
                    let disabled = match &item.3 {
                        Link::Run(k) => super::carry_after::writer_disabled(&units[*k]),
                        _ => false,
                    };
                    (*p, item.2, disabled)
                })
                .collect();
            let mut unpinned = Unpinned::new();
            for (p, item) in g.rest.iter().filter(|_| !writers.is_empty()) {
                if let Link::Run(k) = item.3 {
                    // A codeunit with handlers comes after every writer unless it is the shape measured after a Disabled one.
                    let w: Vec<u32> = writers
                        .iter()
                        .filter(|(wp, _, disabled)| wp > p || handlers(units[k].oi, *disabled))
                        .map(|(_, id, _)| *id)
                        .collect();
                    if !w.is_empty() {
                        unpinned.insert(item.2, w);
                    }
                }
            }
            (
                g.hub.into_iter().chain(g.rest).map(|(_, item)| item).collect(),
                unpinned,
            )
        })
        .collect()
}

/// What one walk found.
#[derive(Default)]
struct WalkOut {
    done: Vec<(usize, UnitResult)>,
    details: std::collections::HashMap<(usize, u32, String), explain::TestDetail>,
    report: ChainReport,
}

/// The sequential strict run of a pass.
pub(super) struct StrictRun<'a> {
    pub walk: ChainWalk<'a>,
    pub place: &'a dyn Fn(usize, u32) -> u32,
    pub suites: Option<&'a crate::test_suites::TestSuites>,
    pub refused: &'a [(usize, u32, usize, String)],
    /// BcContainerHelper's discovery pass of each BC session that has one (ADR-074): the first member of its walk.
    pub discovery: &'a [Item],
    /// The run's test threads (1: all walks on this thread).
    pub workers: usize,
    /// Threads other than this one can start from their own copy of the install baseline.
    pub copies: bool,
    pub snapshot: &'a super::install_snapshot::InstallSnapshots,
    pub thread_baseline:
        &'a (dyn Fn(Option<&super::install_snapshot::InstallSnapshot>) -> Option<al_vm::Baseline> + Sync),
}

impl StrictRun<'_> {
    /// Runs the walks, in parallel while threads and memory allow, and puts each unit's result in `slots` (a codeunit that
    /// several suites list is walked in each, reported from the first), its detail in `details`, the members in `report`.
    pub(super) fn run(
        &self,
        slots: &mut [Option<UnitResult>],
        details: &mut std::collections::HashMap<(usize, u32, String), explain::TestDetail>,
        report: &mut ChainReport,
    ) {
        let lowered = self.walk.lowered;
        // A codeunit with handlers whose place against a writer is not pinned: not the shape measured after a Disabled writer.
        let handlers = |oi: usize, writer_disabled: bool| {
            super::carry_after::has_handlers(lowered, oi)
                && !super::carry_after::after_disabled_measured(lowered, oi, writer_disabled)
        };
        let mut groups = groups(self.walk.units, &handlers, self.place, self.suites, self.refused);
        for (g, _) in &mut groups {
            if let Some(d) = g.first().and_then(|f| self.discovery.iter().find(|d| d.0 == f.0)) {
                g.insert(0, d.clone());
            }
        }
        // The longest walks first: the wall time is then close to the longest session's.
        let mut order: Vec<usize> = (0..groups.len()).collect();
        order.sort_by_key(|&g| std::cmp::Reverse(groups[g].0.len()));
        // The closure captures only what threads may share (a baseline stays on its thread).
        let w = &self.walk;
        let (engine, lowered, units, trace, limit, pool) = (w.engine, w.lowered, w.units, w.trace, w.limit, w.pool);
        let run = |b: Option<&al_vm::Baseline>, i: usize| -> WalkOut {
            let mut out = WalkOut::default();
            let walk = ChainWalk {
                engine,
                lowered,
                baseline: b,
                units,
                trace,
                limit,
                pool,
                sequential: true,
                unpinned: Some(&groups[order[i]].1),
                lane: None,
            };
            let mut take = |k: usize, r: UnitResult| out.done.push((k, r));
            let mut local = ChainReport::default();
            let mut det = std::collections::HashMap::new();
            walk.walk(groups[order[i]].0.clone(), &mut take, &mut det, &mut local);
            out.details = det;
            out.report = local;
            out
        };
        let first = self.walk.baseline;
        let outs: Vec<WalkOut> = if self.workers > 1 && groups.len() > 1 && self.copies {
            let snapshot = self.snapshot.get_or_make(first);
            let own = || (self.thread_baseline)(snapshot);
            super::threads::run_parallel(self.walk.pool, groups.len(), first, &own, &run)
        } else {
            (0..groups.len()).map(|i| run(first, i)).collect()
        };
        // Back in the order of the walks, so a codeunit in two suites is reported from the first.
        let mut by_group: Vec<Option<WalkOut>> = (0..groups.len()).map(|_| None).collect();
        for (i, o) in outs.into_iter().enumerate() {
            by_group[order[i]] = Some(o);
        }
        for o in by_group.into_iter().flatten() {
            for (k, r) in o.done {
                slots[k].get_or_insert(r);
            }
            for (key, d) in o.details {
                details.entry(key).or_insert(d);
            }
            report.absorb(o.report);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::super::{Ends, Scratch};

    fn scratch(past_stop: bool, refused_mid_run: bool, test_panicked: bool) -> Scratch {
        let mut s = Scratch {
            singles_past_stop: past_stop,
            ..Scratch::new(crate::host::RunClock::begin())
        };
        s.note_ended(Ends {
            unfinished_after_start: refused_mid_run || test_panicked,
            refused_mid_run,
            test_panicked,
        });
        s
    }

    /// Second review of the draft (finding B): in the sequential walk the single instances move on past a refusal or a
    /// time-limit stop, but not past a panic in a test method.
    #[test]
    fn a_panic_in_a_test_drops_the_single_instances_in_the_sequential_walk() {
        assert!(!scratch(true, true, false).hands_on_none(), "a refusal: they move on");
        assert!(scratch(true, true, true).hands_on_none(), "a panic: they are dropped");
        assert!(scratch(false, true, false).hands_on_none(), "not past a stop (R3)");
        assert!(!scratch(true, false, false).hands_on_none());
    }

    /// Review of PR 9938, L1: a codeunit whose tests all passed after its refused OnRun stopped the session; the codeunits
    /// after it name that step, not a panic.
    #[test]
    fn a_codeunit_stopped_by_its_refused_on_run_names_that_step() {
        use super::super::after_refused::Step;
        use crate::Outcome;
        let mut s = scratch(true, true, false);
        let step = Step::new("refused OnRun", "Evaluate into a Date");
        s.after_refused.push(("T1".into(), vec![step]));
        let r = super::super::UnitResult {
            si: 0,
            oi: 0,
            id: 50100,
            result: Ok((vec![("T1".into(), Outcome::Pass)], vec![], vec![], vec![], vec![], s)),
            took: std::time::Duration::ZERO,
            sidecar_start: std::time::Duration::ZERO,
        };
        assert!(super::stops_session(&r));
        assert_eq!(
            super::stop_reason(&r),
            "T1: ran after refused OnRun (Evaluate into a Date)"
        );
    }
}

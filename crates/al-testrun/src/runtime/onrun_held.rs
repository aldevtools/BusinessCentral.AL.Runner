//! The single instances that the two runs of a test codeunit's OnRun find (`onrun.rs`) in the sequential walk
//! (`run.rs` `LANE_SINGLES`). BC makes the first run of every codeunit when it lists the tests, in one session: it finds the
//! single instances as the first runs of the earlier codeunits left them, without what their tests did. The second run finds
//! what the test run so far left: both runs of no codeunit, its second OnRun and its tests, with the temporary tables and the
//! manual bindings of the single instances (assumption `test-codeunit-onrun-second-run`).
//!
//! [`FirstRuns`] keeps the single instances of the listing session beside those of the walk. A global of them that can differ
//! from BC's is in `unlike`: a codeunit whose first OnRun reads one gets no second run and keeps the answer of its one run.
//! [`Earlier`] is the check of the default order, where no codeunit finds another one's single instances.

use super::carry_after::After;
use super::onrun::{OnRunLeft, OnRunPass, pass, runs_twice, second_can_answer, take_left};
use super::run::{CARRIED, LANE_SINGLES};
use super::single_lane::{Lane, streams};
use super::*;
use al_vm::single_track::{GlobalKey, MovedSingles, SingleOut};

/// The single instances that the first runs of OnRun left in the session in which BC lists the tests.
#[derive(Default)]
pub(super) struct FirstRuns {
    /// The BC session of the walk (suite, hub leg) they belong to.
    session: Option<(usize, bool)>,
    singles: Option<MovedSingles>,
    /// The globals that can hold another value than in BC: a test wrote it, or the OnRun of a codeunit that ran once did.
    unlike: BTreeSet<GlobalKey>,
    /// A codeunit ran to no result: what its first OnRun left is not known.
    lost: bool,
    /// A codeunit left manual bindings other than the login's: the ones of its tests are not in the listing session, and
    /// whether the ones of its OnRun are is not measured.
    bound: bool,
}

/// A codeunit's run in the walk ([`FirstRuns::run`]).
pub(super) struct Ran {
    pub r: UnitResult,
    /// What its first OnRun left, when a second one is to answer for its tests.
    pub left: Option<al_vm::Baseline>,
    /// The second run finds other single instances than this one did.
    pub held: bool,
}

/// What [`FirstRuns::run`] asks about the codeunit.
pub(super) struct Member<'a> {
    pub lowered: &'a Lowered,
    pub after: Option<&'a After<'a>>,
    /// The single instance globals that earlier codeunits of the session wrote.
    pub written: &'a std::collections::BTreeMap<GlobalKey, usize>,
    /// As `onrun.rs` `serve`.
    pub whole: &'a dyn Fn(&UnitResult) -> bool,
}

impl FirstRuns {
    /// The next codeunit belongs to BC session `key`. A codeunit that is not run (`None`) ends no listing session.
    pub(super) fn enter(&mut self, key: Option<(usize, bool)>) {
        if key.is_some() && key != self.session {
            *self = FirstRuns {
                session: key,
                ..Default::default()
            };
        }
    }

    /// Runs codeunit `u` with `run`. One that can need BC's second OnRun runs first from the single instances of the listing
    /// session. When a second run can answer for it, `LANE_SINGLES` holds what that one starts with; else it runs again, once,
    /// with the single instances of the walk.
    pub(super) fn run(&mut self, u: &mut Unit, member: &Member, run: &mut dyn FnMut(&Unit) -> UnitResult) -> Ran {
        u.onrun_pass = pass(u, member.after);
        // What the codeunit before left, with or without an OnRun: here every codeunit passes.
        let unlike_login =
            |lane: &Option<Option<MovedSingles>>| (lane.iter().flatten()).any(MovedSingles::binds_unlike_login);
        self.bound |= LANE_SINGLES.with_borrow(unlike_login);
        let lane = LANE_SINGLES.with(|c| c.borrow().is_some());
        if !lane || u.onrun_pass == OnRunPass::Only {
            let r = run(u);
            let left = take_left().map(|l| l.baseline);
            if lane && runs_twice(member.lowered, u.oi) {
                self.ran_once(&r);
            }
            return Ran { r, left, held: false };
        }
        let held = super::strict_walk::hands_on_singles() || self.singles.as_ref().is_some_and(|s| !s.is_empty());
        let walk = LANE_SINGLES.replace(Some(self.singles.take()));
        let r = run(u);
        let left = take_left();
        let serves = member.after.is_some_and(|after| {
            left.is_some() && second_can_answer(after, &r, member.whole) && (!held || self.stands(u, member, after, &r))
        });
        if !held && !serves {
            // The walk goes on from this one run.
            self.ran_once(&r);
            return Ran { r, left: None, held };
        }
        self.singles = LANE_SINGLES.replace(walk).flatten();
        self.ran_first(&r, left.as_ref());
        if serves {
            let left = left.map(|l| l.baseline);
            return Ran { r, left, held };
        }
        CARRIED.take();
        u.onrun_pass = OnRunPass::Only;
        Ran {
            r: run(u),
            left: None,
            held: false,
        }
    }

    /// Whether `r`, which ran from the single instances of the listing session, did what BC's first run does as far as anything
    /// outlives it. Its OnRun read no global that can differ from BC's. What its tests leave counts only under
    /// RequiredTestIsolation = Disabled: they read no global an earlier codeunit wrote. The one run from the walk's instances
    /// needs the second run too: no global an earlier codeunit wrote was read before the call that asks for it. Else a single
    /// instance that looks at isolated storage when it is first used asks for it here only, and the walk's answers. And no
    /// test comes before the first one that needs the second run: when that run is not used (`onrun.rs` `serve`), such a test
    /// would keep what it did with the listing session's instances, and the walk's are gone by then.
    fn stands(&self, u: &Unit, member: &Member, after: &After, r: &UnitResult) -> bool {
        let Ok(done) = &r.result else { return false };
        let Some(out) = &done.5.singles_out else { return false };
        let first = after.one_run(r).map_or(0, |one| one.first());
        let wrote = |g: &GlobalKey| member.written.contains_key(g);
        let asks = out.looks.iter().find(|(calls, _)| after.look_at_change(calls));
        // OnRun asks for it, or a test does: a global a test read first can come before that.
        let walk_asks = match asks {
            Some((_, before)) => !before.iter().any(wrote),
            None => !out.observed.keys().any(wrote),
        };
        walk_asks
            && !self.lost
            && !self.bound
            && out.observed.keys().all(|g| match out.read_in.get(g) {
                Some(0) => !self.unlike.contains(g),
                _ => u.isolation != TestIsolation::Disabled || !wrote(g),
            })
            && first == 0
    }

    /// A codeunit whose OnRun BC runs twice ran once (`r`), from the single instances of the walk.
    fn ran_once(&mut self, r: &UnitResult) {
        match singles_out(r) {
            Some(out) => self.unlike.extend(&out.wrote),
            None => self.lost = true,
        }
    }

    /// Run `r` was the first run of a codeunit: BC's ends with OnRun (`left`), so what the tests wrote differs from BC's.
    fn ran_first(&mut self, r: &UnitResult, left: Option<&OnRunLeft>) {
        self.bound |= (self.singles.as_ref()).is_some_and(MovedSingles::binds_unlike_login);
        let (Some(out), Some(at)) = (singles_out(r), left.and_then(|l| l.singles.as_ref())) else {
            self.lost = true;
            return;
        };
        let by_tests = (out.wrote.iter()).filter(|g| match (at.ends.get(g), out.ends.get(g)) {
            (Some(at), Some(end)) => at != end,
            _ => true,
        });
        self.unlike.extend(by_tests);
    }
}

/// The earlier codeunits of unit `k`'s BC session in the default order, which gives every codeunit fresh single instances
/// (ADR-070). The carry chain runs before codeunits that come first in BC, so what they can write is asked statically.
#[derive(Clone, Copy)]
pub(super) struct Earlier<'a> {
    pub lane: &'a Lane<'a>,
    /// The codeunits with RequiredTestIsolation = Disabled that are not run: (suite, id, object, why).
    pub refused: &'a [(usize, u32, usize, String)],
    pub k: usize,
}

impl<'a> Earlier<'a> {
    pub(super) fn new(lane: &'a Lane<'a>, refused: &'a [(usize, u32, usize, String)], k: usize) -> Self {
        Earlier { lane, refused, k }
    }

    /// Whether an earlier codeunit can leave something BC's second run of OnRun finds and ours, with fresh instances, does
    /// not: a manual binding, or a single instance global that one of `runs` of the codeunit read. A reach that is not fully
    /// known can do both.
    pub(super) fn can_write_what(&self, engine: &Arc<Engine>, runs: [&UnitResult; 2]) -> bool {
        let Lane { lowered, units, .. } = *self.lane;
        let u = &units[self.k];
        let refused: Vec<usize> = (self.refused.iter())
            .filter(|(si, ..)| u.hub_leg && *si == u.si)
            .map(|(_, _, oi, _)| *oi)
            .collect();
        // No earlier codeunit of its session, run or not.
        if !u.watch && refused.is_empty() {
            return false;
        }
        let [Some(a), Some(b)] = runs.map(singles_out) else {
            return true;
        };
        let read: BTreeSet<&GlobalKey> = a.observed.keys().chain(b.observed.keys()).collect();
        let sessions = streams(units, self.lane.place, &|_| true, self.lane.suites);
        let before = (sessions.iter())
            .filter_map(|ks| ks.iter().position(|&k| k == self.k).map(|at| &ks[..at]))
            .flatten()
            .map(|&k| units[k].oi);
        let objects: BTreeSet<usize> = before.chain(refused).collect();
        let roots: Vec<_> = (objects.into_iter())
            .flat_map(|oi| super::handlers::unit_roots(lowered, oi, true))
            .collect();
        let index = engine.derived(|| super::written::ReachIndex::new(&engine.events, lowered));
        let f = super::written::union_reach_facts_skipping(&engine.events, lowered, &index, &roots, &[]);
        f.unknown.is_some()
            || f.state_writes & super::written::state::BINDING != 0
            || read.into_iter().any(|g| f.globals_written.contains(g))
    }
}

/// What run `r` did with the single instances; `None` when it has no result or noted nothing.
fn singles_out(r: &UnitResult) -> Option<&SingleOut> {
    r.result.as_ref().ok()?.5.singles_out.as_ref()
}

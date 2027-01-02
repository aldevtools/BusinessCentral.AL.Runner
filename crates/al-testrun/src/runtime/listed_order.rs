//! What a link of the default carry chain hands on when it is listed for BC's order (`RunOptions::strict_after`).
//!
//! By default every test codeunit starts with fresh single instances (ADR-066 amendment 12). A listed codeunit
//! (`metrics/strict-order-codeunits.txt`) needs those the codeunits before it left, so its default-order run can fail
//! or write other rows than on BC, and its reported outcome comes from a strict run. Its rows carry to every later
//! codeunit under either order, so they must be the ones of BC's order, where the single instances survive from codeunit
//! to codeunit (corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft). The walk therefore runs such a link once more, with the single instances the
//! listed link before it in its BC session left, and hands on what that run left. The first run stays its
//! default-order outcome. Entry: `ListedSingles::again`.
//!
//! BC runs every test codeunit of the suite in id order in one session, so the single instances go on only from one
//! listed link to the very next test codeunit of the suite: any codeunit in between, in the chain or not, could change
//! them, and its run here has other single instances. What its static reach can write is no way out: the reach leaves out
//! the subscribers of the test runner's and the login's events that run around it.

use super::chain_walk::starts_fresh;
use super::*;
use std::collections::BTreeSet;
use std::ops::Bound::Excluded;

/// The codeunits `RunOptions::strict_after` lists, and what can run between them. Codeunits are (index of the suite, id).
#[derive(Default)]
pub(super) struct Listed {
    listed: BTreeSet<(usize, u32)>,
    /// Every test codeunit of the suites, whether this run selects it or not.
    tests: BTreeSet<(usize, u32)>,
}

impl Listed {
    /// A run that is itself in BC's order has none: its walk keeps the single instances for every member.
    pub(super) fn of(opts: &RunOptions, lowered: &Lowered, suites: &[SuiteRun]) -> Listed {
        let Some(after) = opts.strict_after.as_ref().filter(|_| !opts.strict_order) else {
            return Listed::default();
        };
        let heads = lowered.program.objects.heads();
        let mut out = Listed::default();
        for (si, suite) in suites.iter().enumerate() {
            let named = after.listed.iter().filter(|(name, _)| *name == suite.name);
            out.listed.extend(named.map(|(_, id)| (si, *id)));
            let tests = (0..heads.len()).filter(|&oi| is_selected_test(lowered, oi, suite, &None));
            out.tests.extend(tests.filter_map(|oi| Some((si, heads[oi].id?))));
        }
        out
    }

    pub(super) fn has(&self, si: usize, id: u32) -> bool {
        self.listed.contains(&(si, id))
    }

    /// Whether codeunit `to` of suite `si` is the next one BC runs after `from`.
    fn next_is(&self, si: usize, from: u32, to: u32) -> bool {
        from < to
            && (self.tests.range((Excluded((si, from)), Excluded((si, to)))))
                .next()
                .is_none()
    }
}

/// Whether what link `from` left reaches link `id`, of BC session `next`, when the link before it belongs to `before`.
fn reaches(before: Option<(usize, bool)>, next: Option<(usize, bool)>, from: u32, id: u32, listed: &Listed) -> bool {
    !starts_fresh(before, next) && next.is_some_and(|(si, _)| listed.next_is(si, from, id))
}

/// The single instances the last listed link left, for the listed link right after it.
#[derive(Default)]
pub(super) struct ListedSingles {
    /// The BC session (suite, hub leg) of the last link; `None`: it was not run.
    session: Option<(usize, bool)>,
    /// The id of the listed link that left them.
    kept: Option<(u32, al_vm::single_track::MovedSingles)>,
}

impl ListedSingles {
    /// The next link of the chain, `id`, belongs to BC session `next` (`None`: it is not run). Drops the single instances
    /// where the strict walk does ([`starts_fresh`]), and when a codeunit ran on BC since the link that left them.
    pub(super) fn enter(&mut self, next: Option<(usize, bool)>, id: u32, listed: &Listed) {
        let session = std::mem::replace(&mut self.session, next);
        self.kept
            .take_if(|(from, _)| !reaches(session, next, *from, id, listed));
    }

    /// A listed link starts with fresh single instances; `again` takes the ones it leaves.
    pub(super) fn start_fresh() {
        super::run::LANE_SINGLES.with(|c| *c.borrow_mut() = Some(None));
    }

    /// Listed link `id` ended its run with fresh single instances. Runs it again (`run`) with those the listed link right
    /// before it left; `None` when there are none.
    pub(super) fn again<T>(&mut self, id: u32, run: impl FnOnce() -> T) -> Option<T> {
        let take = || super::run::LANE_SINGLES.with(|c| c.borrow_mut().take()).flatten();
        let fresh = take();
        let Some((_, before)) = self.kept.take() else {
            self.kept = fresh.map(|s| (id, s));
            return None;
        };
        super::run::LANE_SINGLES.with(|c| *c.borrow_mut() = Some(Some(before)));
        let out = run();
        self.kept = take().map(|s| (id, s));
        Some(out)
    }

    /// `ran` is the run whose state the listed link hands on. Its single instances are BC's only when every test passed;
    /// otherwise the next listed link starts fresh.
    pub(super) fn keep_passed(&mut self, ran: &UnitResult) {
        let passed = matches!(&ran.result, Ok(done) if done.0.iter().all(|(_, o)| *o == Outcome::Pass));
        if !passed || super::strict_walk::stops_session(ran) {
            self.forget();
        }
    }

    /// What the last listed link left is not known to be BC's: the next one starts fresh.
    pub(super) fn forget(&mut self) {
        self.kept = None;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// What codeunit 10 of suite 0, on the hub leg, left goes to the next codeunit BC runs in the same session, and to no
    /// other. A link that is not run (`None`), listed or not, drops it.
    #[test]
    fn the_single_instances_reach_only_the_next_codeunit_of_the_session() {
        let reach = |next, id, tests: &[u32]| {
            let listed = Listed {
                listed: [(0, 10), (0, 30)].into(),
                tests: tests.iter().map(|id| (0, *id)).collect(),
            };
            reaches(Some((0, true)), next, 10, id, &listed)
        };
        assert!(reach(Some((0, true)), 30, &[10, 30]));
        assert!(!reach(Some((0, true)), 30, &[10, 20, 30]), "a codeunit in between");
        assert!(!reach(Some((0, false)), 30, &[10, 30]), "another leg");
        assert!(!reach(Some((1, true)), 30, &[10, 30]), "another suite");
        assert!(!reach(Some((0, true)), 5, &[5, 10]), "a lower id");
        assert!(!reach(None, 20, &[10, 20, 30]), "not run");
    }
}

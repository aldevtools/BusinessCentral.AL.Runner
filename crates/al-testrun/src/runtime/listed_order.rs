//! What a link of the default carry chain hands on when it is listed for BC's order (`RunOptions::strict_after`).
//!
//! By default every test codeunit starts with fresh single instances (ADR-066 amendment 12). A listed codeunit
//! (`metrics/strict-order-codeunits.txt`) needs those the codeunits before it left, so its default-order run can fail
//! or write other rows than on BC, and its reported outcome comes from a strict run. Its rows carry to every later
//! codeunit under either order, so they must be the ones of BC's order (corpus:"LGH Read Disabled": its counters
//! survive from codeunit to codeunit). The walk therefore runs such a link once more, with the single instances the
//! listed links before it in its BC session left, and hands on what that run left. The first run stays its
//! default-order outcome. Entry: `ListedSingles::again`.

use super::*;

/// The codeunits `opts` lists for BC's order, as (index of the suite, codeunit id). A run that is itself in BC's order
/// has none: its walk keeps the single instances for every member.
pub(super) fn listed(opts: &RunOptions, suites: &[SuiteRun]) -> std::collections::BTreeSet<(usize, u32)> {
    let after = opts.strict_after.as_ref().filter(|_| !opts.strict_order);
    after
        .into_iter()
        .flat_map(|s| &s.listed)
        .flat_map(|(name, id)| {
            let named = suites.iter().enumerate().filter(move |(_, s)| s.name == *name);
            named.map(|(si, _)| (si, *id))
        })
        .collect()
}

/// The single instances the last listed link left, with its BC session (suite, hub leg).
#[derive(Default)]
pub(super) struct ListedSingles(Option<((usize, bool), al_vm::single_track::MovedSingles)>);

impl ListedSingles {
    /// A listed link starts with fresh single instances; `again` takes the ones it leaves.
    pub(super) fn start_fresh() {
        super::run::LANE_SINGLES.with(|c| *c.borrow_mut() = Some(None));
    }

    /// The listed link of session `key` ended its run with fresh single instances. Runs it again (`run`) with those the
    /// listed link before it left; `None` when there is none, as the first run was then in BC's order.
    pub(super) fn again<T>(&mut self, key: (usize, bool), run: impl FnOnce() -> T) -> Option<T> {
        let take = || super::run::LANE_SINGLES.with(|c| c.borrow_mut().take()).flatten();
        let fresh = take();
        let Some((_, before)) = self.0.take().filter(|(k, _)| *k == key) else {
            self.0 = fresh.map(|s| (key, s));
            return None;
        };
        super::run::LANE_SINGLES.with(|c| *c.borrow_mut() = Some(Some(before)));
        let out = run();
        self.0 = take().map(|s| (key, s));
        Some(out)
    }

    /// A listed link is not run: what it would leave is not known, so the next one starts fresh (`starts_fresh`).
    pub(super) fn not_run(&mut self) {
        self.0 = None;
    }
}

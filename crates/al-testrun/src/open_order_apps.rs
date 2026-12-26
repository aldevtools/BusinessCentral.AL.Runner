//! The order of the apps under test among the Company Triggers subscribers of the company the test session opens: the
//! one owner of the rule that [`crate::install::open_order`] applies after its order by codeunit id.
//!
//! BC raises OnCompanyOpen and OnCompanyOpenCompleted to the subscribers of one app after the other, the apps in
//! dependency order, and to the subscribers of one app in ascending codeunit id
//! (corpus PR 2092, merged after the pin: codeunit LT SBC Codeunit Tests, SystemInitialization_Login_Sequence and
//! SystemInitialization_Login_SameAfterTests, SbiCodeunitTests.al:149 and :168: XApp A, B, C and the app under test
//! depend on each other in that order and subscribe with codeunit ids of B, A and the app under test below C's). Served
//! only for apps under test that depend on one another in a chain, the shape pinned. Every other shape keeps the order by
//! codeunit id: apps that do not all depend on one another (BC's order for them is not measured here), every subscriber
//! of a dependency app (Microsoft's apps), which keep the places they have, and every order in which a dependency app's
//! subscriber sits among the places of the apps under test. Entry point: [`by_dependencies`].

use crate::install::Opens;
use al_sema::lower::Lowered;
use std::collections::BTreeSet;

/// Puts the subscribers of apps under test in `slots` (by codeunit id) app by app in dependency order, when the apps
/// that hold them depend on one another in a chain. They take the places the apps under test's subscribers had, so
/// every other slot keeps its place.
///
/// `ordered` selects the objects whose apps are ordered: those of the apps under test in the test session's company, every one in
/// a started session's, whose dependency apps are partner apps only ([`crate::started_open`]).
pub(crate) fn by_dependencies(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    ordered: &dyn Fn(usize) -> bool,
    slots: &mut [(u32, Opens)],
) {
    // The places of the apps under test's subscribers, each with its app.
    let places: Vec<(usize, u32)> = (slots.iter().enumerate())
        .filter_map(|(i, (_, slot))| match *slot {
            Opens::Subscriber(o, _) if ordered(o) => Some((i, lowered.program.objects[o].app)),
            _ => None,
        })
        .collect();
    let apps: BTreeSet<u32> = places.iter().map(|&(_, app)| app).collect();
    if apps.len() < 2 {
        return;
    }
    // A subscriber of a dependency app between the places keeps its order against the apps under test only where nothing
    // moves across it: BC's order of a dependency app's subscribers against theirs is not measured (the places of the
    // apps under test are the ones the permutation spans), so main's order stays.
    let span = places.first().map_or(0, |p| p.0)..=places.last().map_or(0, |p| p.0);
    if slots[span]
        .iter()
        .any(|&(_, s)| matches!(s, Opens::Subscriber(o, _) if !ordered(o)))
    {
        return;
    }
    // The answer rests on the dependencies only: it is marked where an implied dependency decides it (`AppGraph::answer`).
    let Some(chain) = events.apps.answer(|graph| {
        let depends = |a: u32, b: u32| graph.depends(a as usize, b as usize);
        let all: Vec<u32> = apps.iter().copied().collect();
        let related = all
            .iter()
            .all(|&a| all.iter().all(|&b| a == b || depends(a, b) || depends(b, a)));
        related.then(|| {
            let mut chain = all;
            chain.sort_by(|&a, &b| depends(a, b).cmp(&depends(b, a)));
            chain
        })
    }) else {
        return;
    };
    // Stable: the subscribers of one app stay in codeunit id order.
    let mut sorted = places.clone();
    sorted.sort_by_key(|&(_, app)| chain.iter().position(|&a| a == app));
    let taken: Vec<(u32, Opens)> = sorted.iter().map(|&(i, _)| slots[i]).collect();
    for (&(place, _), &(_, slot)) in places.iter().zip(&taken) {
        slots[place] = (slots[place].0, slot);
    }
}

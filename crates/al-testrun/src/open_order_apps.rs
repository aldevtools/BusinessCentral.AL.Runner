//! The order of the apps under test among the Company Triggers subscribers of the company the test session opens: the
//! one owner of the rule that [`crate::install::open_order`] applies after its order by codeunit id.
//!
//! BC raises OnCompanyOpen and OnCompanyOpenCompleted to the subscribers of one app after the other, the apps in
//! dependency order, and to the subscribers of one app in ascending codeunit id (corpus-pr2092:"LT SBC Codeunit Tests"/
//! SystemInitialization_Login_Sequence and SystemInitialization_Login_SameAfterTests: XApp A, B, C and the app under test
//! depend on each other in that order and subscribe with codeunit ids of B, A and the app under test below C's). Pinned
//! only for apps under test that depend on one another in a chain (assumption `company-open-order-across-apps`, corpus
//! PR 2092). Every other shape keeps main's order by codeunit id: apps that do not all depend on one another (BC's order
//! for them is not measured here), and every subscriber of a dependency app (Microsoft's apps), which keep the places
//! they have. Entry point: [`by_dependencies`].

use crate::install::Opens;
use al_sema::lower::Lowered;
use std::collections::BTreeSet;

/// Puts the subscribers of apps under test in `slots` (by codeunit id) app by app in dependency order, when the apps
/// that hold them depend on one another in a chain. They take the places the apps under test's subscribers had, so
/// every other slot keeps its place. Returns the subscribers (object, routine) that now run at another place.
pub(crate) fn by_dependencies(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    slots: &mut [(u32, Opens)],
) -> BTreeSet<(usize, usize)> {
    // The places of the apps under test's subscribers, each with its app.
    let places: Vec<(usize, u32)> = (slots.iter().enumerate())
        .filter_map(|(i, (_, slot))| match *slot {
            Opens::Subscriber(o, _) if !lowered.dependency[o] => Some((i, lowered.program.objects[o].app)),
            _ => None,
        })
        .collect();
    let apps: BTreeSet<u32> = places.iter().map(|&(_, app)| app).collect();
    if apps.len() < 2 {
        return BTreeSet::new();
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
        return BTreeSet::new();
    };
    // Stable: the subscribers of one app stay in codeunit id order.
    let mut ordered = places.clone();
    ordered.sort_by_key(|&(_, app)| chain.iter().position(|&a| a == app));
    let taken: Vec<(u32, Opens)> = ordered.iter().map(|&(i, _)| slots[i]).collect();
    let mut moved = BTreeSet::new();
    for (&(place, _), now) in places.iter().zip(taken) {
        if let (Opens::Subscriber(was_o, was_r), Opens::Subscriber(o, r)) = (slots[place].1, now.1) {
            if (was_o, was_r) != (o, r) {
                moved.insert((o, r));
            }
        }
        slots[place] = now;
    }
    moved
}

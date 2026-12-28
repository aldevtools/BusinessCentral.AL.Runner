//! The order of the Company Triggers subscribers of the company a session opens, one rule for the test session and for a
//! started session: the one owner of the rule [`crate::install::open_order`] applies to each event's subscribers.
//!
//! BC runs Microsoft's subscriber first, then the apps in ascending app id, each app's dependencies (by app id too) before
//! it, and the subscribers of one app in ascending codeunit id. Every installed app is walked: one without a subscriber
//! brings its dependencies forward (corpus-pr2935:"LT CO App Order Tests"/AppWithoutSubscriberBringsItsDependencyForward).
//! The order is measured in the test session (corpus-pr2935:"LT CO App Order Tests";
//! corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence for a chain) and in a started session of the
//! same or another company (corpus-pr2935:"LT CO App Order Ses Tests"; corpus-pr2655:"LT COS Tests" for a chain). Only
//! System Application has such a subscriber among Microsoft's apps, so there is no rule for a second one. The walk over the
//! apps is the one of event subscribers ([`al_vm::app_graph::View::walk_by_app_id`]). The order rests on the assumption
//! `company-open-app-order` until those cases are pinned: [`OpenOrder::marks`] says which steps, and
//! [`crate::company_open_marks::Followed`] gives the mark to the tests that see what such a step wrote. Every step of a
//! started session rests on `started-session-company-open` ([`crate::started_open`]). Entry point: [`by_apps`].

use crate::install::Opens;
use al_builtins::assumptions::{Assumption, HitBits};
use al_sema::lower::Lowered;
use al_vm::app_graph::View;

/// What a company opens with ([`crate::install::open_order`]).
#[derive(Default)]
pub(crate) struct OpenOrder {
    pub steps: Vec<Opens>,
    /// The first step whose place rests on the assumption `company-open-app-order`.
    assumed_from: Option<usize>,
}

impl OpenOrder {
    /// Adds the slots of the next event; `assumed` is what [`by_apps`] answered for them.
    pub fn add(&mut self, slots: Vec<(u32, Opens)>, assumed: Option<usize>) {
        self.assumed_from = self.assumed_from.or(assumed.map(|slot| self.steps.len() + slot));
        self.steps.extend(slots.into_iter().map(|(_, step)| step));
    }

    /// The marks of what step `step` writes. A step after a moved one can read what that one wrote, so it has them too.
    pub fn marks(&self, step: usize) -> HitBits {
        match self.assumed_from {
            Some(from) if from <= step => HitBits::EMPTY.with(Assumption::CompanyOpenAppOrder),
            _ => HitBits::EMPTY,
        }
    }
}

/// Puts `slots` (in ascending codeunit id) in BC's order. Microsoft's subscriber is System Application's: a raise of the
/// runner's own for it ([`Opens::Initialization`], [`Opens::Login`]) or, where Microsoft's code raises the login, the
/// subscriber of that app. Returned: the first slot out of its place by codeunit id, `None` when the order does not rest
/// on `company-open-app-order`. The answer is marked where an implied dependency decides it (`AppGraph::answer`).
pub(crate) fn by_apps(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    slots: &mut Vec<(u32, Opens)>,
) -> Option<usize> {
    let apps = &lowered.program.apps;
    // The app of a subscriber, `None` for Microsoft's, which runs first.
    let app = |slot: Opens| match slot {
        Opens::Subscriber(o, _) => Some(lowered.program.objects[o].app as usize)
            .filter(|&a| !apps[a].id.eq_ignore_ascii_case(al_ir::SYSTEM_APPLICATION_APP_ID)),
        Opens::Initialization | Opens::Login => None,
    };
    let (ordered, assumed) = events.apps.answer(|graph| {
        let walk = graph.walk_by_app_id(apps);
        let mut ordered = slots.clone();
        // Stable: the subscribers of one app keep their order by codeunit id.
        ordered.sort_by_key(|&(_, slot)| app(slot).map(|a| walk.iter().position(|&w| w == a)));
        let moved = (0..slots.len()).find(|&i| ordered[i] != slots[i]);
        let assumed = moved.filter(|_| !is_chain_under_test(lowered, graph, slots, &ordered));
        (ordered, assumed)
    });
    *slots = ordered;
    assumed
}

/// Whether `ordered` moves only the subscribers of apps under test that all depend on one another in a chain, with none of a
/// dependency app between them: the order served without a mark before `company-open-app-order`.
fn is_chain_under_test(lowered: &Lowered, graph: View<'_>, slots: &[(u32, Opens)], ordered: &[(u32, Opens)]) -> bool {
    let app = |o: usize| lowered.program.objects[o].app as usize;
    let (mut under_test, mut of_dependency) = (Vec::new(), Vec::new());
    for (i, &(_, slot)) in slots.iter().enumerate() {
        match slot {
            Opens::Subscriber(o, _) if !lowered.dependency[o] => under_test.push((i, app(o))),
            _ if ordered[i] != slots[i] => return false,
            Opens::Subscriber(..) => of_dependency.push(i),
            Opens::Initialization | Opens::Login => {}
        }
    }
    let (Some(&(first, _)), Some(&(last, _))) = (under_test.first(), under_test.last()) else {
        return false;
    };
    let related = |a: usize, b: usize| a == b || graph.depends(a, b) || graph.depends(b, a);
    !of_dependency.iter().any(|i| (first..last).contains(i))
        && (under_test.iter()).all(|&(_, a)| under_test.iter().all(|&(_, b)| related(a, b)))
}

//! The order across apps of the Company Triggers subscribers of the company a session opens (the test session's and a
//! started session's): the one owner of the rule that [`crate::install::open_order`] applies after its order by codeunit id.
//!
//! BC runs an app's OnCompanyOpen and OnCompanyOpenCompleted subscribers after those of the apps it depends on, directly
//! or through other apps, and the subscribers of one app in ascending codeunit id (test session:
//! corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence; started session: corpus-pr2501:"LT COS Tests", where XApp A's
//! codeunit has a higher id than the one of the app that depends on it). Other subscribers of the same event whose apps have no
//! relation do not change that: XApps B and D of these tests do not depend on one another. Two apps without a relation keep
//! the order by codeunit id, main's order: BC's is measured for install sessions only (app id as text, ascending, each app's
//! dependencies first: corpus codeunit "LT IE Order Rule Tests"). The order rests on the assumption `company-open-app-order`
//! until those tests are pinned: [`OpenOrder::marks`] says which steps, and [`crate::company_open_marks::Followed`] gives the
//! mark to the tests that see what such a step wrote. A started session's order rests on `started-session-company-open`
//! ([`crate::started_open`]). Entry point: [`by_dependencies`].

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
    /// Adds the slots of the next event; `assumed` is what [`by_dependencies`] answered for them.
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

/// Puts `slots` (by codeunit id) in dependency order. A raise of the runner's own ([`Opens::Login`]) has no app and keeps
/// its place by codeunit id. Returned: the first slot out of its place by codeunit id, `None` when the order does not rest on
/// `company-open-app-order`. The answer is marked where an implied dependency decides it (`AppGraph::answer`).
pub(crate) fn by_dependencies(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    slots: &mut Vec<(u32, Opens)>,
) -> Option<usize> {
    let app = |(_, slot): (u32, Opens)| match slot {
        Opens::Subscriber(o, _) => Some(lowered.program.objects[o].app as usize),
        Opens::Initialization | Opens::Login => None,
    };
    let (ordered, assumed) = events.apps.answer(|graph| {
        let ordered = graph.dependencies_first(slots, app);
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

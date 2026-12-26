//! The order across apps of the Company Triggers subscribers of the company a session opens (the test session's and a
//! started session's): the one owner of the rule that [`crate::install::open_order`] applies after its order by codeunit id.
//!
//! BC runs an app's OnCompanyOpen and OnCompanyOpenCompleted subscribers after those of the apps it depends on, directly
//! or through other apps, and the subscribers of one app in ascending codeunit id (test session:
//! corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence; started session: corpus-pr2501:"LT COS Tests", where XApp A's
//! codeunit has a higher id than the one of the app that depends on it). Other subscribers of the same event whose apps have no
//! relation do not change that: XApps B and D of these tests do not depend on one another. Two apps without a relation keep
//! the order by codeunit id, main's order: BC's is measured for install sessions only (app id as text, ascending, each app's
//! dependencies first: corpus codeunit "LT IE Order Rule Tests"). Entry point: [`by_dependencies`].

use crate::install::Opens;
use al_sema::lower::Lowered;

/// `slots` (by codeunit id) in dependency order. A raise of the runner's own ([`Opens::Login`]) has no app and keeps
/// its place by codeunit id. The answer is marked where an implied dependency decides it (`AppGraph::answer`).
pub(crate) fn by_dependencies(
    lowered: &Lowered,
    events: &al_vm::events::Registry,
    slots: Vec<(u32, Opens)>,
) -> Vec<(u32, Opens)> {
    let app = |(_, slot): (u32, Opens)| match slot {
        Opens::Subscriber(o, _) => Some(lowered.program.objects[o].app as usize),
        Opens::Initialization | Opens::Login => None,
    };
    events.apps.answer(|graph| graph.dependencies_first(&slots, app))
}

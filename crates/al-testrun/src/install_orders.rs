//! The install order of apps with no dependency path between them (ADR-082, owner decision 2026-12-01). Each app installs
//! after the apps it depends on, and apps with no dependency path between them install in one fixed order: the sort of
//! `install::InstallView`. Each install runs once; a run whose result depends on that order is what the stability
//! dimension `order.installs` finds. Groups:
//!
//! 1. Microsoft's apps install before partner apps ([`split_microsoft`]): a container's database comes from the BC
//!    artifact with Microsoft's apps installed, and a pipeline publishes and installs the partner apps into it afterwards.
//! 2. The apps of one group install one after the other in the install order ([`install_group`]).
//!
//! Entry points: [`split_microsoft`], [`dependency_groups`], [`install_group`].

use crate::install::InstallView;
use al_sema::lower::Lowered;
use al_vm::Session;
use std::collections::BTreeSet;

/// Whether app `app` (index in `Program::apps`) counts as Microsoft's: its manifest's publisher is `Microsoft`, or no
/// manifest gave a publisher (then the app keeps the rules of amendment 6: no partner rule without the fact).
fn is_microsoft(lowered: &Lowered, app: u32) -> bool {
    lowered
        .program
        .apps
        .get(app as usize)
        .is_none_or(|a| is_microsoft_publisher(&a.publisher))
}

/// [`is_microsoft`] on a manifest's publisher `publisher`, for the compile roots that come before the program
/// (`runtime/corpus.rs`).
pub(crate) fn is_microsoft_publisher(publisher: &str) -> bool {
    al_ir::is_microsoft_publisher(publisher)
}

/// Whether app `app` is a partner app: its manifest names a publisher, and it is not Microsoft ([`is_microsoft`]).
pub(crate) fn is_partner(lowered: &Lowered, app: u32) -> bool {
    !is_microsoft(lowered, app)
}

/// Whether codeunit `object` belongs to an app under test or to a partner dependency app: the subscribers of the company open
/// whose order and errors the corpus measures (corpus-pr2655:"LT COS Tests"). A subscriber of a Microsoft dependency app keeps
/// main's answer.
pub(crate) fn of_tested_or_partner_app(lowered: &Lowered, object: usize) -> bool {
    !lowered.dependency[object] || is_partner(lowered, lowered.program.objects[object].app)
}

/// Whether two partner apps have no dependency path between them: BC keeps no order for their installs (ADR-082), so the
/// run's order is one of several.
pub(crate) fn has_independent_partner_apps(lowered: &Lowered) -> bool {
    let view = InstallView::new(lowered, Default::default());
    let partner: Vec<u32> = (0..lowered.program.apps.len() as u32)
        .filter(|&a| is_partner(lowered, a))
        .collect();
    partner
        .iter()
        .enumerate()
        .any(|(i, &a)| partner[i + 1..].iter().any(|&b| !view.needs(a, b) && !view.needs(b, a)))
}

/// Splits `group` into (Microsoft's side, partner side). An app is on the partner side when its publisher is known and not
/// Microsoft and no Microsoft app of `group` depends on it (a dependency of a Microsoft app installs before it).
pub(crate) fn split_microsoft(
    lowered: &Lowered,
    view: &InstallView,
    group: &BTreeSet<u32>,
) -> (BTreeSet<u32>, BTreeSet<u32>) {
    let microsoft: Vec<u32> = group.iter().copied().filter(|&a| is_microsoft(lowered, a)).collect();
    group
        .iter()
        .copied()
        .partition(|&a| is_microsoft(lowered, a) || microsoft.iter().any(|&m| view.needs(m, a)))
}

/// The dependency apps that install before Company-Initialize (every app that is not under test and not in `late`), as
/// (test-toolkit apps, Microsoft's application apps, partner apps): the three groups of the install baseline, in their
/// install order (ADR-046 amendments 6 and 7).
pub(crate) fn dependency_groups(
    lowered: &Lowered,
    view: &InstallView,
    late: &BTreeSet<u32>,
) -> (BTreeSet<u32>, BTreeSet<u32>, BTreeSet<u32>) {
    let under_test = crate::install::apps_under_test(lowered);
    let toolkit = crate::install::test_toolkit_apps(lowered);
    let early: BTreeSet<u32> = (0..lowered.program.apps.len() as u32)
        .filter(|a| !under_test.contains(a) && !late.contains(a))
        .collect();
    let (toolkit_group, app_group): (BTreeSet<u32>, BTreeSet<u32>) =
        early.iter().copied().partition(|a| toolkit.contains(a));
    let (app_group, partner_group) = split_microsoft(lowered, view, &app_group);
    (toolkit_group, app_group, partner_group)
}

/// One kind of install run, for [`install_group`]: the dependency apps' install baseline or the apps under test.
pub(crate) trait AppInstalls {
    /// Runs the install code of `app`; the session's install view is set.
    fn install(&mut self, session: &mut Session, app: u32);
}

/// The apps of one install group.
pub(crate) struct InstallGroup<'a> {
    pub view: &'a InstallView,
    /// The apps that install one after the other: each sees none of the later ones.
    pub group: BTreeSet<u32>,
    /// The apps that are not installed while they install.
    pub held: BTreeSet<u32>,
    /// The apps of `group` with install code.
    pub apps: Vec<u32>,
}

/// Called in an install run that is replayed aside (`runtime/login_points.rs`), with what the session sees at that place:
/// after each app of an [`InstallGroup`], and after each step that builds the company. `None`: the run's own installs.
pub(crate) type AtPoint<'p> = Option<&'p mut dyn FnMut(&mut Session)>;

/// Installs the apps of `g` with install code once each, in the install order (ADR-082 decisions 1 and 2). With `at_point`
/// an app without install code is a point too: BC publishes it.
pub(crate) fn install_group<I: AppInstalls>(
    session: &mut Session,
    g: &InstallGroup,
    inst: &mut I,
    at_point: &mut AtPoint,
) {
    let points = at_point.is_some();
    let without = g.group.iter().filter(|a| points && !g.apps.contains(a));
    for app in g.view.in_order(g.apps.iter().chain(without).copied()) {
        g.view.apply(session, app, &g.group, &g.held);
        if g.apps.contains(&app) {
            inst.install(session, app);
        }
        if let Some(at_point) = at_point {
            at_point(session);
        }
    }
}

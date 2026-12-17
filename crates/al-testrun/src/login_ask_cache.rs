//! The setup-ask caches of the partner login (al-runner issue 8945): SingleInstance codeunits of a partner app (a
//! dependency app or an app under test, its publisher known and not Microsoft) that a `Global Triggers`
//! `GetDatabaseTableTriggerSetup` subscriber of the codeunit's own app changes when a partner login subscriber's write
//! makes the test session ask the setup of a table. The test session asks again for a table the install session asked
//! (corpus:"LT Y69 Install Trigger Setup"/Y69_InstallTriggerSetup_SubscribersInATestSession#'d_setup_61180', `d_setup_61180`), so with an install codeunit this ask runs in the login too. That the
//! test session keeps what the ask left, for every later read, is assumption `partner-login-setup-ask-cache` (open corpus
//! PR 1662, cells A1-A3, B1-B2, C1, D1-D3 and E4 of `corpus-pr1662:"LT LA Ask Cache Tests"/AskCaches_FirstTest`), judged
//! by `partner_login::kept`.
//!
//! The raise watch of al-vm (`raise_watch.rs`) stamps the codeunits of [`ask_watched`] and names the setup-ask
//! subscriber that changed each global ([`changed_in_own_ask`]). Entry points: [`ask_watched`], [`changed_in_own_ask`].

use crate::partner_login::By;
use crate::runtime::written::{ReachIndex, call_reach_facts};
use al_sema::lower::Lowered;
use al_vm::events::Registry;
use std::collections::{BTreeMap, BTreeSet};

/// The event of the setup ask, lower case, as the registry keys it and the watch names its raise.
pub(crate) const ASK: &str = "getdatabasetabletriggersetup";

/// The insert event of `Global Triggers` whose subscriber's write makes the nested ask of [`NESTED_ASK`], lower case.
pub(crate) const INSERT: &str = "ondatabaseinsert";

/// Where the watch notes a change in a setup ask nested in the insert raise of a login subscriber's write: corpus PR 1662
/// cell E4 (`corpus-pr1662:"LT LA Ask Cache Tests"/AskCaches_FirstTest#'nested'`; "LT LA XA Insert Hook" writes T3 inside
/// the insert event of L1's insert into T1, LmXaLoginAskCaches.al of that PR).
const NESTED_ASK: &str = "ondatabaseinsert>getdatabasetabletriggersetup";

/// Base Application's codeunit that passes the setup ask on, (id, name, event): its subscriber of [`ASK`] raises this
/// event inside the ask, and the partner apps subscribe to it (GlobalTriggerManagement.Codeunit.al of Base Application).
pub(crate) const PASSED_ON: (u32, &str, &str) = (49, "GlobalTriggerManagement", "onaftergetdatabasetabletriggersetup");

/// [`ask_watched`] of the engine's program, made once per engine.
struct AskWatched(BTreeMap<usize, BTreeSet<usize>>);

/// The codeunits whose globals the raise watch stamps for [`changed_in_own_ask`], each with all of its globals: every
/// SingleInstance codeunit of a partner app whose globals the calls of a setup-ask subscriber ([`setup_subscribers`]) of the
/// same app write
/// (`written::call_reach_facts`; the subscriber's own codeunit included). A cache another code fills is not stamped, so
/// [`changed_in_own_ask`] does not hold for it.
pub(crate) fn ask_watched(lowered: &Lowered, engine: &al_vm::Engine) -> BTreeMap<usize, BTreeSet<usize>> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let made = engine.derived(|| {
        let objs = &lowered.program.objects;
        let mut out = BTreeMap::new();
        for (o, r) in setup_subscribers(lowered, &engine.events) {
            if !crate::install_orders::is_partner(lowered, objs[o].app) {
                continue;
            }
            let written = call_reach_facts(&engine.events, lowered, &index, o, r).globals_written;
            for (c, _) in written {
                let cache = objs[c].is_kind(al_ir::ObjKind::Codeunit)
                    && al_ir::ObjectFacts::of_properties(&objs[c].properties).single_instance
                    && objs[c].app == objs[o].app;
                if cache {
                    out.insert(c, (0..objs[c].globals.len()).collect());
                }
            }
        }
        AskWatched(out)
    });
    made.0.clone()
}

/// The setup-ask subscribers (object, routine): those of `Global Triggers`.`GetDatabaseTableTriggerSetup`, and those of
/// the event [`PASSED_ON`] of a dependency app published by Microsoft, which runs inside the ask.
fn setup_subscribers(lowered: &Lowered, events: &Registry) -> Vec<(usize, usize)> {
    let event = PASSED_ON.2;
    let keys: Vec<(usize, String)> = std::iter::once((events.global_key, ASK.to_string()))
        .chain(passing_on(lowered).map(|o| (o, event.to_string())))
        .collect();
    (keys
        .iter()
        .flat_map(|k| events.subscribers.get(k).into_iter().flatten()))
    .map(|s| (s.object, s.routine))
    .collect()
}

/// The codeunits of [`PASSED_ON`] (id and name) of a dependency app published by Microsoft.
pub(crate) fn passing_on(lowered: &Lowered) -> impl Iterator<Item = usize> + '_ {
    let objs = &lowered.program.objects;
    let (id, name, _) = PASSED_ON;
    (0..objs.len()).filter(move |&o| {
        crate::login_memo::microsoft_dependency(lowered, o)
            && objs[o].is_kind(al_ir::ObjKind::Codeunit)
            && objs[o].id == Some(id)
            && objs[o].name.eq_ignore_ascii_case(name)
    })
}

/// Whether `by`, a partner login subscriber's change of SingleInstance codeunit `memo`, is a fill of a setup-ask cache
/// only. The facts, by equality: `memo` is a codeunit of a partner app (`install_orders::is_partner`); each subscriber
/// routine the watch names for the change of each global it changed (the innermost subscriber call running) is a
/// setup-ask subscriber of `memo`'s app ([`setup_subscribers`]); and the watch noted that global in exactly one place,
/// either the setup ask that runs in no other `Global Triggers` raise ([`ASK`]), or the ask nested in an insert raise
/// ([`NESTED_ASK`]) that [`made_by_own_insert_hook`] holds for. A change outside that ask as well, an ask nested in another
/// raise or made by other code, or a change by code of another app, does not hold. The caller requires that every
/// earlier change of `memo` in this login was such a fill.
pub(crate) fn changed_in_own_ask(lowered: &Lowered, events: &Registry, memo: usize, by: &By) -> bool {
    let objs = &lowered.program.objects;
    let app = objs[memo].app;
    let setup = setup_subscribers(lowered, events);
    let own_setup = |s: &(usize, usize)| objs[s.0].app == app && setup.contains(s);
    crate::install_orders::is_partner(lowered, app)
        && objs[memo].is_kind(al_ir::ObjKind::Codeunit)
        && !by.globals.is_empty()
        && by.globals.iter().all(|&g| {
            let askers = by.asked_by(g);
            let place = by.raised(g);
            let at = place == [ASK] || (place == [NESTED_ASK] && made_by_own_insert_hook(lowered, events, memo, by, g));
            at && !askers.is_empty() && askers.iter().all(own_setup)
        })
}

/// Whether the nested ask in which global `g` of `memo` changed was made as in corpus PR 1662 cell E4 (LmXaLoginAskCaches.al
/// of that PR: "LT LA XA Login L1" inserts T1, and the `OnDatabaseInsert` subscriber of "LT LA XA Insert Hook", a codeunit
/// that is not SingleInstance, of the same app as L1 and "LT LA XA Nested Cache", writes T3). The facts, by equality: the
/// login subscriber, always one of a dependency app (`partner_login` steps), is of `memo`'s app, and each subscriber routine that ran when that ask opened is a subscriber of
/// `Global Triggers`.`OnDatabaseInsert` ([`INSERT`]) in a codeunit of `memo`'s app whose SingleInstance flag is false.
fn made_by_own_insert_hook(lowered: &Lowered, events: &Registry, memo: usize, by: &By, g: usize) -> bool {
    let objs = &lowered.program.objects;
    let app = objs[memo].app;
    let insert_subs = events.subscribers.get(&(events.global_key, INSERT.to_string()));
    let hook = |s: &(usize, usize)| {
        objs[s.0].app == app
            && objs[s.0].is_kind(al_ir::ObjKind::Codeunit)
            && !al_ir::ObjectFacts::of_properties(&objs[s.0].properties).single_instance
            && insert_subs.is_some_and(|subs| subs.iter().any(|x| (x.object, x.routine) == *s))
    };
    let made_by = by.nested_by(g);
    by.app == app && !made_by.is_empty() && made_by.iter().all(hook)
}

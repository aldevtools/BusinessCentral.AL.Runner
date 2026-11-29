//! Load-once caches of a partner dependency app that the app's login subscriber fills only through the app's own wrapper
//! of codeunit 49 GlobalTriggerManagement's events, with an empty setup (al-runner issue 9699): the shape of NP Retail's
//! data log cache, which stops a whole partner suite when its reads are refused (the test runner's row step asks the
//! setup of its tables, and the ask reads the cache).
//!
//! Measured, not yet pinned (assumption `partner-login-wrapper-empty-cache`):
//! - corpus PR 1571 (merged, not in the pinned corpus), LmLoginCacheTests.al:481 L1Memo_AfterLogin and :504
//!   G3Memo_AfterLogin, results of cells L1 (:35-38) and G3 (:39-42), with the memos of LmXaLoginCaches.al ("LT LM XA L1
//!   Memo" 98422, "LT LM XA G3 Memo A" 75890: four Booleans, two temporary records): the setup ask sets Checked and
//!   Activated (false: the setup table is empty) and exits; the first insert or modify event sets Loaded, copies the empty
//!   setup into a temporary record, Clear()s a second temporary record and filters it on "Company Name" = ''. The test
//!   reads Checked, Activated and Loaded Yes, No, Yes, Disabled No, the first temporary record with no row and no filter,
//!   the second with no row and the filter "Company Name: ''", in both kinds of session (the first table asked is "User
//!   Login" 9008, or a login subscriber's own write) on a local BC of the newest supported major, and by the CI
//!   matrix on the three supported majors in one kind.
//! - the wrapper probe, corpus branch `probe-login-wrapper-singleinstance-9512` (commit 7cf385767, pull request not yet
//!   opened), LwLoginWrapperTests.al:216 WrapperEmptySetup_AfterLogin (cell W1), with LwXaLoginWrapper.al: the same cache
//!   reached through a wrapper ("LT LW XA Wrapper" 98904, not SingleInstance, bound automatically) whose subscribers of
//!   codeunit 49's OnAfterGetDatabaseTableTriggerSetup, OnAfterOnDatabaseInsert and OnAfterOnDatabaseModify only raise its
//!   own events; the same values in the first and second test, after the test's writes and in a second codeunit, in both
//!   kinds of session (the cache loaded on 9008, or on 98456, a login subscriber's write) on a local BC of
//!   each of the three supported majors.
//!
//! [`wrapper_watched`] names the caches the raise watch of `partner_login::raise` stamps; [`empty_fill`] is the gate
//! `partner_login::kept` asks. Entry points: [`wrapper_watched`], [`empty_fill`].

// ASK and INSERT: the setup ask's and the insert event's raises as the watch names them (al-vm `raise_watch.rs`).
use crate::login_ask_cache::{ASK, INSERT};
use crate::partner_login::By;
use al_builtins::filter::FilterExpr;
use al_builtins::value::{RtType, Value};
use al_sema::lower::Lowered;
use al_vm::events::Registry;
use std::collections::{BTreeMap, BTreeSet};

/// The events of codeunit 49 GlobalTriggerManagement a wrapper passes on: the setup ask's (`login_ask_cache::PASSED_ON`)
/// and the insert event's (GlobalTriggerManagement.Codeunit.al of Base Application raises both inside the `Global
/// Triggers` raises).
const SETUP_EVENT: &str = crate::login_ask_cache::PASSED_ON.2;
const INSERT_EVENT: &str = "onafterondatabaseinsert";

/// The wrapper events of the program, made once per engine: (wrapper codeunit, event name lower case) -> the event of
/// codeunit 49 it passes on ([`SETUP_EVENT`] or [`INSERT_EVENT`]), for each event a wrapper passes on as cell W1 measured
/// it. The facts, by equality: the wrapper is a codeunit, not SingleInstance and not `EventSubscriberInstance = Manual`
/// ("LT LW XA Wrapper" 98904, and NP Retail's), and its routine that subscribes to that event of codeunit 49
/// GlobalTriggerManagement of a dependency app published by Microsoft (`login_ask_cache::passing_on`) has exactly one
/// statement: the call of the wrapper's own routine that publishes the event, its parameters handed on in order
/// ([`hands_on`]; the wrapper's subscribers of LwXaLoginWrapper.al).
struct WrapperEvents(BTreeMap<(usize, String), &'static str>);

fn wrapper_events(lowered: &Lowered, engine: &al_vm::Engine) -> std::sync::Arc<WrapperEvents> {
    engine.derived(|| {
        let (objs, events) = (&lowered.program.objects, &engine.events);
        let mut out = BTreeMap::new();
        for gtm in crate::login_ask_cache::passing_on(lowered) {
            for passed in [SETUP_EVENT, INSERT_EVENT] {
                for s in events.subscribers.get(&(gtm, passed.to_string())).into_iter().flatten() {
                    let w = s.object;
                    let facts = al_ir::ObjectFacts::of_properties(&objs[w].properties);
                    if !objs[w].is_kind(al_ir::ObjKind::Codeunit) || facts.single_instance || facts.manual_subscriber {
                        continue;
                    }
                    if let Some(p) = hands_on(lowered, w, s.routine)
                        && let Some(publisher) = events.publishers.get(&(w, p))
                    {
                        out.insert((w, publisher.event.clone()), passed);
                    }
                }
            }
        }
        WrapperEvents(out)
    })
}

/// The event of codeunit 49 that a wrapper of app `app` passes on as event `event` of codeunit `w`, if any.
fn passed_as(lowered: &Lowered, wrappers: &WrapperEvents, w: usize, event: &str, app: u32) -> Option<&'static str> {
    let own = lowered.program.objects[w].app == app;
    own.then(|| wrappers.0.get(&(w, event.to_string())).copied()).flatten()
}

/// The SingleInstance codeunits whose globals the raise watch stamps for [`empty_fill`], each with all of its globals: every
/// SingleInstance codeunit of a partner app with a subscriber of an event that a wrapper ([`WrapperEvents`]) of its own app
/// passes on.
pub(crate) fn wrapper_watched(lowered: &Lowered, engine: &al_vm::Engine) -> BTreeMap<usize, BTreeSet<usize>> {
    let wrappers = wrapper_events(lowered, engine);
    let objs = &lowered.program.objects;
    let mut out = BTreeMap::new();
    for (w, event) in wrappers.0.keys() {
        for s in engine
            .events
            .subscribers
            .get(&(*w, event.clone()))
            .into_iter()
            .flatten()
        {
            let c = s.object;
            let cache = objs[c].is_kind(al_ir::ObjKind::Codeunit)
                && al_ir::ObjectFacts::of_properties(&objs[c].properties).single_instance
                && crate::install_orders::is_partner(lowered, objs[c].app);
            if cache && passed_as(lowered, &wrappers, *w, event, objs[c].app).is_some() {
                out.insert(c, (0..objs[c].globals.len()).collect());
            }
        }
    }
    out
}

/// The routine of object `w` that routine `r` of `w` is exactly one call of, on the same instance, handing each parameter of
/// `r` on in order and nothing else (positions marks aside); `None` for any other body.
fn hands_on(lowered: &Lowered, w: usize, r: usize) -> Option<usize> {
    let routine = &lowered.program.objects[w].routines[r];
    let stmts: Vec<&al_ir::Stmt> = (routine.body.stmts().iter())
        .filter(|s| !matches!(s, al_ir::Stmt::Pos(_)))
        .collect();
    let [
        al_ir::Stmt::Expr(al_ir::Expr::Call {
            object,
            routine: called,
            instance: None,
            args,
            try_call: false,
        }),
    ] = stmts[..]
    else {
        return None;
    };
    // A parameter handed on as it is: by var, by value, or by value through a conversion to its own type (a RecordRef).
    let param = |i: usize, a: &al_ir::Arg| match a {
        al_ir::Arg::Value(al_ir::Expr::Load(al_ir::Place::Local(l))) | al_ir::Arg::Ref(al_ir::Place::Local(l)) => {
            *l == i
        }
        al_ir::Arg::Value(al_ir::Expr::Convert(ty, x)) => {
            matches!(&**x, al_ir::Expr::Load(al_ir::Place::Local(l)) if *l == i)
                && routine.locals.get(i).is_some_and(|s| s.ty == *ty)
        }
        _ => false,
    };
    let publisher = lowered.program.objects[w].routines.get(*called)?;
    // The publisher's parameters are the subscriber's: the same types, by var where the subscriber's are.
    let signature = |x: &al_ir::Routine| {
        (
            x.params,
            x.by_var.clone(),
            x.locals.iter().take(x.params).map(|s| s.ty.clone()).collect::<Vec<_>>(),
        )
    };
    let passed = args.len() == routine.params
        && args.iter().enumerate().all(|(i, a)| param(i, a))
        && signature(publisher) == signature(routine);
    (*object == w && passed).then_some(*called)
}

/// Whether `by`, the first change of SingleInstance codeunit `memo` by a partner login subscriber (the caller requires that
/// no login subscriber changed it before), is the fill of cells L1, G3 and W1: an empty setup, the cache loaded on an insert
/// event. The facts, by equality:
/// - `memo` is a codeunit of a dependency app whose publisher is known and is not Microsoft, the subscriber's own app
///   (XApp A in both probes), and its globals are all Boolean or temporary Record ("LT LM XA G3 Memo A": four Booleans
///   and two temporary records; NP Retail's cache: five and three).
/// - It changed exactly three globals, each in exactly one place: one Boolean in the setup ask that runs in no other
///   `Global Triggers` raise (Checked), changed only while a subscriber routine of `memo` of an event a wrapper of `memo`'s
///   app passes on from codeunit 49's setup ask ran ([`WrapperEvents`]); one Boolean (Loaded) and one temporary Record (the
///   filtered copy) in the insert raise that runs in no other raise, changed only while a subscriber routine of `memo` of
///   an event such a wrapper passes on from codeunit 49's insert event ran.
/// - Now both Booleans hold true; every temporary Record global holds no row ever written and a fresh one's view
///   (al-vm `Session::single_temp_filters_only`), the changed one with exactly one filter, in filter group 0, `= ''`
///   ("Company Name: ''"), the others with none. Rows (a seeded setup, cell W2), another filter, another changed global,
///   a load on a modify event or in the ask, a second fill, or a manual wrapper (cell W3) are other shapes.
pub(crate) fn empty_fill(lowered: &Lowered, session: &mut al_vm::Session, memo: usize, by: &By) -> bool {
    let objs = &lowered.program.objects;
    let app = objs[memo].app;
    let decl = &objs[memo].globals;
    let is_temp = |ty: &RtType| matches!(ty, RtType::Record(_, true));
    let measured_types = decl.iter().all(|g| g.ty == RtType::Boolean || is_temp(&g.ty));
    let dependency_partner = lowered.dependency.get(memo).copied().unwrap_or(false)
        && crate::install_orders::is_partner(lowered, app)
        && objs[memo].is_kind(al_ir::ObjKind::Codeunit)
        && by.app == app;
    if !(dependency_partner && measured_types && by.globals.len() == 3) {
        return false;
    }
    let engine = session.engine.clone();
    let wrappers = wrapper_events(lowered, &engine);
    let events: &Registry = &engine.events;
    // Whether subscriber routine `s` is one of `memo` of an event a wrapper of `memo`'s app passes on from `passed`.
    let wrapper_sub = |s: &(usize, usize), passed: &str| {
        s.0 == memo
            && wrappers.0.keys().any(|(w, event)| {
                (events.subscribers.get(&(*w, event.clone())).into_iter().flatten())
                    .any(|x| (x.object, x.routine) == *s)
                    && passed_as(lowered, &wrappers, *w, event, app) == Some(passed)
            })
    };
    let by_wrapper = |routines: Vec<(usize, usize)>, passed: &str| {
        !routines.is_empty() && routines.iter().all(|s| wrapper_sub(s, passed))
    };
    // No code of `memo` ran in the login before the setup ask that filled it: the watch first saw its instance in a
    // setup ask that runs in no other raise, while a wrapper's subscriber of codeunit 49's setup ask ran, which raises
    // the wrapper event `memo` subscribes to (`Session::event_targets` makes the instances of an event's subscribers
    // when the raise begins).
    let ask_subs: BTreeSet<(usize, usize)> = (crate::login_ask_cache::passing_on(lowered))
        .flat_map(|gtm| {
            events
                .subscribers
                .get(&(gtm, SETUP_EVENT.to_string()))
                .into_iter()
                .flatten()
        })
        .map(|x| (x.object, x.routine))
        .collect();
    let first_in_wrapper_ask = by.made.is_some_and(|(at, sub)| {
        at == ASK
            && sub.is_some_and(|s| {
                ask_subs.contains(&s)
                    && wrappers.0.keys().any(|(w, event)| {
                        *w == s.0
                            && passed_as(lowered, &wrappers, *w, event, app) == Some(SETUP_EVENT)
                            && (events.subscribers.get(&(*w, event.clone())).into_iter().flatten())
                                .any(|x| x.object == memo)
                    })
            })
    });
    if !first_in_wrapper_ask {
        return false;
    }
    let mut asked = Vec::new();
    let mut inserted = Vec::new();
    for &g in by.globals {
        let ty = &decl[g].ty;
        if by.raised(g) == [ASK] && *ty == RtType::Boolean && by_wrapper(by.asked_by(g), SETUP_EVENT) {
            asked.push(g);
        } else if by.raised(g) == [INSERT] && by_wrapper(by.inserted_by(g), INSERT_EVENT) {
            inserted.push(g);
        } else {
            return false;
        }
    }
    let bools: Vec<usize> = inserted
        .iter()
        .copied()
        .filter(|&g| decl[g].ty == RtType::Boolean)
        .collect();
    let temps: Vec<usize> = inserted.iter().copied().filter(|&g| is_temp(&decl[g].ty)).collect();
    if !(asked.len() == 1 && bools.len() == 1 && temps.len() == 1) {
        return false;
    }
    let on = |g: usize| matches!(session.single_global(memo, g), Some(Value::Boolean(true)));
    if !(on(asked[0]) && on(bools[0])) {
        return false;
    }
    (0..decl.len())
        .filter(|&g| is_temp(&decl[g].ty))
        .all(|g| match session.single_temp_filters_only(memo, g) {
            Some(filters) if g == temps[0] => matches!(&filters[..], [f] if f.group == 0 && empty_eq(&f.expr)),
            Some(filters) => filters.is_empty(),
            None => false,
        })
}

/// Whether filter `expr` is `= ''` on a text: the filter the probes' caches set, `SetFilter("Company Name", '=%1', '')`.
fn empty_eq(expr: &FilterExpr) -> bool {
    matches!(expr, FilterExpr::Eq(Value::Text(t)) if t.is_empty())
}

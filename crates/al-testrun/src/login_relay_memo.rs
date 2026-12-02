//! Login caches that a partner dependency app's login fills in an event the login subscriber raises, or in globals of type
//! Dictionary (al-runner issue 9977). A lower app's "System Initialization".OnAfterLogin subscriber raises an integration
//! event of its own codeunit, and a subscriber of a higher app (one that depends on it) fills a SingleInstance cache there;
//! or a login subscriber fills a cache whose globals are Dictionaries. A partner suite of a product built on a lower
//! "core" app has this shape: the core app's login refreshes the products' license caches.
//!
//! Measured, not yet pinned (assumption `partner-login-relay-memo`): the probe of corpus PR 1839
//! (DlnLoginNestedTests.al with the codeunits of DlnXaLoginRelay.al, XApp A, and DlnXbLoginMemos.al, XApp B, which
//! depends on A). XApp A's login subscriber "LT DLN XA Login Raiser" (54300) raises its own `OnLoginRelay`
//! (`[IntegrationEvent(false, false)]`, no parameters) from its body; XApp B's `FillOnLoginRelay` (54316,
//! `[EventSubscriber(..., true, true)]`) fills "LT DLN XB Nested Bool Memo" (54310: two Booleans and an Integer), "LT DLN
//! XB Nested Dict Memo" (54311: a Dictionary of [Integer, Boolean] and an Integer), "LT DLN XB Typed Memo" (54314:
//! Dictionaries of [Code[20], Decimal], [Text, Text] and [Guid, Integer] and an Integer) and XApp A's "LT DLN XA Nested
//! Dict Memo" (54302: a Dictionary of [Integer, Boolean] and an Integer). XApp B's own login subscriber `FillOnAfterLogin`
//! fills "LT DLN XB Direct Dict Memo" (54313) in its body. The first test, the second test and the next test codeunit read
//! what the login left (DLN_01 to DLN_04, DLN_B01), the same on a local BC 27.5, 28.5 and 29.0. No cell reads it from a
//! handler function or the test runner's steps (`partner_login.rs` `TEST_READS_ONLY`); the probe's own setup-ask
//! subscriber saw the caches before the login filled them, so a read there gets the rule of `suite_rows::write`
//! (`partner_login.rs` `ROW_STEP_KEPT`).
//!
//! [`watched`] names the codeunits the relay watch of `partner_login::raise` stamps (al-vm `raise_watch.rs`
//! `Session::watch_relays`), so that [`measured`], the gate `partner_login::kept` asks where main refuses, can read where
//! each global changed. Entry points: [`watched`], [`measured`].

use crate::partner_login::By;
use al_builtins::value::RtType;
use al_ir::Const;
use al_sema::lower::Lowered;
use al_vm::RelayAt;
use std::collections::{BTreeMap, BTreeSet};

/// Whether `ty` is the type of a global of one of the probe's caches: Boolean and Integer (54310 and every cache's fill
/// count), Dictionary of [Integer, Boolean] (54311, 54313, 54302), of [Code[20], Decimal], of [Text, Text] and of
/// [Guid, Integer] (54314).
fn measured_type(ty: &RtType) -> bool {
    let dict = |k: RtType, v: RtType| *ty == RtType::Dictionary(Box::new(k), Box::new(v));
    *ty == RtType::Boolean
        || *ty == RtType::Integer
        || dict(RtType::Integer, RtType::Boolean)
        || dict(RtType::Code(Some(20)), RtType::Decimal)
        || dict(RtType::Text(None), RtType::Text(None))
        || dict(RtType::Guid, RtType::Integer)
}

/// Whether `ty` is one of the probe's Dictionary types ([`measured_type`]).
fn dictionary(ty: &RtType) -> bool {
    matches!(ty, RtType::Dictionary(..)) && measured_type(ty)
}

/// Whether codeunit `memo` is a SingleInstance codeunit of a partner dependency app whose globals are all of
/// [`measured_type`] and none a Label.
fn shape(lowered: &Lowered, memo: usize) -> bool {
    let obj = &lowered.program.objects[memo];
    crate::login::single_instance(lowered, memo)
        && lowered.dependency[memo]
        && crate::install_orders::is_partner(lowered, obj.app)
        && obj.globals.iter().all(|g| measured_type(&g.ty) && !g.label)
}

/// The codeunits of [`shape`] whose change at login main refuses: one with a global of a Dictionary type, or one of an
/// app that depends on the app of one of `login_apps` (the apps of the partner login subscribers) and is not that app;
/// each with all its globals, for the relay watch of a partner login subscriber.
pub(crate) fn watched(
    lowered: &Lowered,
    depends: &dyn Fn(u32, u32) -> bool,
    login_apps: &BTreeSet<u32>,
) -> BTreeMap<usize, BTreeSet<usize>> {
    let objs = &lowered.program.objects;
    let higher = |app: u32| login_apps.iter().any(|&l| l != app && depends(app, l));
    (0..objs.len())
        .filter(|&o| shape(lowered, o) && (objs[o].globals.iter().any(|g| dictionary(&g.ty)) || higher(objs[o].app)))
        .map(|o| (o, (0..objs[o].globals.len()).collect()))
        .collect()
}

/// Whether routine `r` of object `o` has exactly the one attribute `name` with the arguments `tail` at its end.
fn only_attribute(lowered: &Lowered, (o, r): (usize, usize), name: &str, tail: &[Const]) -> bool {
    let routine = &lowered.program.objects[o].routines[r];
    matches!(&routine.attributes[..], [a] if a.name.eq_ignore_ascii_case(name) && a.args.ends_with(tail))
}

/// Whether partner login subscriber change `by` of codeunit `memo`, by subscriber `sub` of the login event that
/// `publisher` raises, is one the probe measured: `memo` is of [`shape`], each changed global changed in one stretch
/// outside any `Global Triggers` raise, the same for all, and that stretch is
/// - the subscriber's own code (54313): no other subscriber call ran, the only frame above the raise is the login
///   event's, and `memo` is of the subscriber's app; or
/// - one subscriber call `relay` of another app that depends on the subscriber's app (54316 `FillOnLoginRelay`), with
///   `[EventSubscriber(..., true, true)]` as its only attribute, to an event the subscriber raised from its own body:
///   the frames above the raise are the login event's, the subscriber's and that event's, an event of the subscriber's
///   own codeunit with no parameters and `[IntegrationEvent(false, false)]` as its only attribute; `memo` is of the
///   relay's app (54310, 54311, 54314) or of the subscriber's (54302).
///
/// The caller requires that no subscriber changed it before.
pub(crate) fn measured(
    lowered: &Lowered,
    depends: &dyn Fn(u32, u32) -> bool,
    memo: usize,
    (sub, publisher): ((usize, usize), (usize, usize)),
    by: &By,
) -> bool {
    let objs = &lowered.program.objects;
    let (sub_app, memo_app) = (by.app, objs[memo].app);
    let notes: BTreeSet<&RelayAt> = (by.globals.iter()).flat_map(|&g| by.relayed(g)).collect();
    let all_noted = by.globals.iter().all(|&g| by.relayed(g).len() == 1);
    let [one] = notes.into_iter().collect::<Vec<_>>()[..] else {
        return false;
    };
    if !(shape(lowered, memo) && all_noted && one.at.is_empty()) {
        return false;
    }
    let login_frame = (publisher.0, publisher.1, true);
    match (&one.subs[..], &one.frames[..]) {
        ([s], [f]) => *s == sub && *f == login_frame && memo_app == sub_app,
        ([s, relay], [f, own, event]) => {
            let relay_app = objs[relay.0].app;
            *s == sub
                && *f == login_frame
                && *own == (sub.0, sub.1, false)
                && event.0 == sub.0
                && event.2
                && objs[event.0].routines[event.1].params == 0
                && only_attribute(
                    lowered,
                    (event.0, event.1),
                    "IntegrationEvent",
                    &[Const::Boolean(false), Const::Boolean(false)],
                )
                && only_attribute(
                    lowered,
                    *relay,
                    "EventSubscriber",
                    &[Const::Boolean(true), Const::Boolean(true)],
                )
                && relay_app != sub_app
                && depends(relay_app, sub_app)
                && (memo_app == relay_app || memo_app == sub_app)
        }
        _ => false,
    }
}

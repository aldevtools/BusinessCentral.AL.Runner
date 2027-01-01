//! The codeunit shapes that corpus PR 2092 measured, each with the entry that waits for its cells (`by-id-dependency-codeunit`,
//! `by-id-format-address`, `by-id-system-initialization`),
//! (tests/al-language/events/subscriber-by-id/SbiCodeunitTests.al, head bff63fcf0; local runs on BC 27.5, 28.5 and 29.0 gave the
//! same results): a subscriber that names a codeunit by its bare object id is called as the one that names it by name, in the
//! same order. Each shape is read by equality of every fact it names; `by_id_measured` (events.rs) calls this module, and every
//! other bare-id codeunit shape stays as it was (the raise of its event refuses, `MissingWhy::PublisherByIdNotMeasured`).
//!
//! - A codeunit of a dependency app that is not Microsoft's, with its own IntegrationEvent or BusinessEvent
//!   ([`dependency_event`]), for the dependency app's own subscribers and for the app under test's, static or manual (a manual
//!   one only while bound): `Own_IntegrationEvent_Order` :46, `Own_BusinessEvent_Order` :59, `Own_IncludeSender_Order` :72,
//!   `Own_ManualSubscribers_BindUnbind` :85.
//! - Base Application's "Format Address" 365 OnBeforeFormatAddr, OnFormatAddrOnAfterGetCountry and OnAfterFormatAddress
//!   (`Microsoft_FormatAddress_OneCallSequence` :110, `Microsoft_FormatAddress_HandledByVarParameter` :128), for a static
//!   subscriber of the app under test or of a dependency app (the cells' subscribers XI, DI and CI are those of the dependency
//!   apps XApp A, B and C, AIL to ANH those of the app under test) ([`microsoft_event`]).
//! - The System Application's "System Initialization" 150 OnAfterInitialization and OnAfterLogin for a static subscriber of the
//!   app under test (`SystemInitialization_Login_Sequence` :149, `SystemInitialization_Login_SameAfterTests` :168). The same
//!   subscriber of a dependency app is raised at the login only, which the runtime models for the name form on its own terms;
//!   cells :149 and :168 observe it and fail there, so a dependency app's subscriber keeps main's refusal.
//!
//! - Every other integration event of a Base Application codeunit, and "Format Address" with unequal Skip flags
//!   (`by-id-base-application-codeunit`, corpus PR 3273), while a test runs only ([`served_during_a_test_only`]).
//!
//! The Skip flags of the attribute are `false, false` or `true, true` in every cell of corpus PR 2092 (`SI` and `SN` against `I`
//! and `N`): for a dependency codeunit and "System Initialization" mixed flags are not measured and refuse. Not measured, so
//! refused: BusinessEvent and IncludeSender of a Microsoft codeunit, a manual subscriber of a Microsoft codeunit, events of
//! another Microsoft app's codeunits, a dependency
//! app's subscriber to the codeunit of another dependency app, a dependency app's subscriber to "System Initialization", Global
//! Triggers and Company Triggers by id from a dependency app (the login of :149 raises them to a dependency app's subscriber; the
//! runtime does not, name form included). Line numbers are those of SbiCodeunitTests.al at bff63fcf0.

use super::{flag, is_manual, microsoft_app, split_args};
use al_builtins::assumptions::Assumption;
use al_ir as ir;

/// "Format Address" and the events of its one `FormatAddr` call (:110).
const FORMAT_ADDRESS: (u32, &str) = (365, "Format Address");
const FORMAT_ADDRESS_EVENTS: [&str; 3] = [
    "onbeforeformataddr",
    "onformataddronaftergetcountry",
    "onafterformataddress",
];
/// "System Initialization" and the two events of the login session (:149).
const SYSTEM_INITIALIZATION: (u32, &str) = (150, "System Initialization");
const SYSTEM_INITIALIZATION_EVENTS: [&str; 2] = ["onafterinitialization", "onafterlogin"];

/// SkipOnMissingLicense and SkipOnMissingPermission (arguments 4 and 5 of the attribute) are equal: the two pairs of every
/// cell, `false, false` and `true, true`.
fn equal_skip_flags(args: &[String]) -> bool {
    flag(args, 4) == flag(args, 5)
}

/// The entry of the shape of the bare-id subscriber `o` (attribute arguments `args`) to `event` of codeunit `p`, when it is in a
/// shape of this module: a dependency app's codeunit `ByIdDependencyCodeunit`, "Format Address" `ByIdFormatAddress`, "System
/// Initialization" `ByIdSystemInitialization`, another Base Application codeunit `ByIdBaseApplicationCodeunit`. Each entry waits for the cells of its shape, which pass or fail apart. `app` gives
/// the app of an object.
pub(super) fn measured<'a>(
    app: impl Fn(&ir::ObjectHead) -> Option<&'a ir::AppInfo>,
    (o, p): (&ir::ObjectHead, &ir::ObjectHead),
    event: &str,
    args: &[String],
) -> Option<Assumption> {
    let (Some(subscriber_app), Some(publisher_app)) = (app(o), app(p)) else {
        return None;
    };
    // A codeunit of a dependency app: the app's own subscribers (the same app) and the app under test's.
    let of_dependency = publisher_app.dependency && (p.app == o.app || !subscriber_app.dependency);
    if of_dependency && !microsoft_app(publisher_app) {
        return (equal_skip_flags(args) && dependency_event(p, event)).then_some(Assumption::ByIdDependencyCodeunit);
    }
    if is_manual(o) {
        return None;
    }
    microsoft_event(p, (subscriber_app, publisher_app), (event, equal_skip_flags(args)))
}

/// The subscribers of the shape of `entry` run only while a test does (`during_test.rs`): the Base Application codeunits. No cell
/// raises their events from install code or from the code that opens the company (al-runner issue 12978).
pub(super) fn served_during_a_test_only(entry: Assumption) -> bool {
    entry == Assumption::ByIdBaseApplicationCodeunit
}

/// `event` is an IntegrationEvent (IncludeSender true or false, GlobalVarAccess false, not isolated) or a BusinessEvent
/// (IncludeSender false, not isolated) of codeunit `p`: the three the probe's publisher declares (`OnIntegration`,
/// `OnBusiness`, `OnSender`).
fn dependency_event(p: &ir::ObjectHead, event: &str) -> bool {
    declares(p, event, |name, args| {
        let (global, isolated) = (flag(args, 1), flag(args, 2));
        (name.eq_ignore_ascii_case("IntegrationEvent") && !global && !isolated)
            || (name.eq_ignore_ascii_case("BusinessEvent") && !flag(args, 0) && !global)
    })
}

/// Codeunit `p` declares `event` with an attribute (name, arguments) that `is` accepts.
fn declares(p: &ir::ObjectHead, event: &str, is: impl Fn(&str, &[String]) -> bool) -> bool {
    (p.events.iter().filter(|e| e.name.eq_ignore_ascii_case(event)))
        .any(|e| e.attributes.iter().any(|a| is(&a.name, &split_args(&a.text))))
}

/// `event` of codeunit `p` of app `publisher_app` is a measured event of a Microsoft codeunit for a subscriber of
/// `subscriber_app`, with equal Skip flags or not:
///
/// - "Format Address" (id, name and app id) with equal flags, its three events, for either kind of app;
/// - "System Initialization" of the System Application with equal flags, for the app under test only. A dependency app's
///   subscriber is raised at the login only, which the runtime models for the name form on its own terms (`login.rs`,
///   `partner_login.rs`); the cells :149 and :168 that observe it fail there, so it keeps main's refusal (al-runner issue 8470);
/// - every codeunit of Base Application with an `IntegrationEvent` with no IncludeSender, no GlobalVarAccess and not isolated,
///   with any flags (`by-id-base-application-codeunit`, corpus PR 3273).
fn microsoft_event(
    p: &ir::ObjectHead,
    (subscriber_app, publisher_app): (&ir::AppInfo, &ir::AppInfo),
    (event, equal_flags): (&str, bool),
) -> Option<Assumption> {
    let named = |(id, name): (u32, &str)| p.id == Some(id) && p.name.eq_ignore_ascii_case(name);
    let base = publisher_app.id.eq_ignore_ascii_case(ir::BASE_APPLICATION_APP_ID);
    if equal_flags && base && named(FORMAT_ADDRESS) && FORMAT_ADDRESS_EVENTS.contains(&event) {
        return Some(Assumption::ByIdFormatAddress);
    }
    if equal_flags
        && named(SYSTEM_INITIALIZATION)
        && !subscriber_app.dependency
        && ir::is_system_application_codeunit(SYSTEM_INITIALIZATION.1, &p.name, &publisher_app.id)
        && SYSTEM_INITIALIZATION_EVENTS.contains(&event)
    {
        return Some(Assumption::ByIdSystemInitialization);
    }
    (base
        && publisher_app.dependency
        && declares(p, event, |name, args| {
            name.eq_ignore_ascii_case("IntegrationEvent") && !flag(args, 0) && !flag(args, 1) && !flag(args, 2)
        }))
    .then_some(Assumption::ByIdBaseApplicationCodeunit)
}

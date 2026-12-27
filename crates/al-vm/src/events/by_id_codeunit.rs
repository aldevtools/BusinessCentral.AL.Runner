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
//! The Skip flags of the attribute are `false, false` or `true, true` in every cell (`SI` and `SN` against `I` and `N`):
//! equal flags are served, mixed flags are not measured and refuse. Not measured, so refused: BusinessEvent and IncludeSender
//! of a Microsoft codeunit, a manual subscriber of a Microsoft codeunit, other events of a Microsoft codeunit, a dependency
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
/// Initialization" `ByIdSystemInitialization`. Each entry waits for the cells of its shape, which pass or fail apart. `app` gives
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
    if !equal_skip_flags(args) {
        return None;
    }
    // A codeunit of a dependency app: the app's own subscribers (the same app) and the app under test's.
    let of_dependency = publisher_app.dependency && (p.app == o.app || !subscriber_app.dependency);
    if of_dependency && !microsoft_app(publisher_app) {
        return dependency_event(p, event).then_some(Assumption::ByIdDependencyCodeunit);
    }
    if is_manual(o) {
        return None;
    }
    microsoft_event(p, (subscriber_app, publisher_app), event)
}

/// `event` is an IntegrationEvent (IncludeSender true or false, GlobalVarAccess false, not isolated) or a BusinessEvent
/// (IncludeSender false, not isolated) of codeunit `p`: the three the probe's publisher declares (`OnIntegration`,
/// `OnBusiness`, `OnSender`).
fn dependency_event(p: &ir::ObjectHead, event: &str) -> bool {
    p.events.iter().filter(|e| e.name.eq_ignore_ascii_case(event)).any(|e| {
        e.attributes.iter().any(|a| {
            let args = split_args(&a.text);
            let (global, isolated) = (flag(&args, 1), flag(&args, 2));
            (a.name.eq_ignore_ascii_case("IntegrationEvent") && !global && !isolated)
                || (a.name.eq_ignore_ascii_case("BusinessEvent") && !flag(&args, 0) && !global)
        })
    })
}

/// `event` of codeunit `p` of app `publisher_app` is one of the events measured of Microsoft's codeunits for a subscriber of
/// `subscriber_app`: "Format Address" of Base Application for either kind of app, and "System Initialization" of the System
/// Application for the app under test only, each by id, name and app id. A dependency app's subscriber to "System Initialization"
/// is raised at the login only, which the runtime models for the name form on its own terms (`login.rs`, `partner_login.rs`); the
/// cells :149 and :168 that observe it fail there, so it keeps main's refusal (al-runner issue 8470).
fn microsoft_event(
    p: &ir::ObjectHead,
    (subscriber_app, publisher_app): (&ir::AppInfo, &ir::AppInfo),
    event: &str,
) -> Option<Assumption> {
    let named = |(id, name): (u32, &str)| p.id == Some(id) && p.name.eq_ignore_ascii_case(name);
    if named(FORMAT_ADDRESS)
        && publisher_app.id.eq_ignore_ascii_case(ir::BASE_APPLICATION_APP_ID)
        && FORMAT_ADDRESS_EVENTS.contains(&event)
    {
        return Some(Assumption::ByIdFormatAddress);
    }
    (named(SYSTEM_INITIALIZATION)
        && !subscriber_app.dependency
        && ir::is_system_application_codeunit(SYSTEM_INITIALIZATION.1, &p.name, &publisher_app.id)
        && SYSTEM_INITIALIZATION_EVENTS.contains(&event))
    .then_some(Assumption::ByIdSystemInitialization)
}

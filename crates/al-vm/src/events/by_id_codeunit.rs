//! The codeunit shapes of the assumption `subscriber-publisher-by-id` that corpus PR 2092 measured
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
//!   (`Microsoft_FormatAddress_OneCallSequence` :110, `Microsoft_FormatAddress_HandledByVarParameter` :128) and the System
//!   Application's "System Initialization" 150 OnAfterInitialization and OnAfterLogin (`SystemInitialization_Login_Sequence`
//!   :149, `SystemInitialization_Login_SameAfterTests` :168) for a static subscriber of the app under test or of a dependency
//!   app ([`microsoft_event`]).
//! - The platform codeunit "Company Triggers" 2000000003 OnCompanyOpen and OnCompanyOpenCompleted for a static subscriber of a
//!   dependency app ([`dependency_company_triggers`], :149; the app under test's are corpus PR 1466's).
//!
//! The Skip flags of the attribute are `false, false` or `true, true` in every cell (`SI` and `SN` against `I` and `N`):
//! equal flags are served, mixed flags are not measured and refuse. Not measured, so refused: BusinessEvent and IncludeSender
//! of a Microsoft codeunit, a manual subscriber of a Microsoft codeunit, other events of a Microsoft codeunit, a dependency
//! app's subscriber to the codeunit of another dependency app, Global Triggers by id from a dependency app. Line numbers are
//! those of SbiCodeunitTests.al at bff63fcf0.

use super::{flag, is_manual, microsoft_app, split_args};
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
/// The events of Company Triggers 2000000003 the test session raises to the dependency apps' subscribers (:149).
const COMPANY_TRIGGER_EVENTS: [&str; 2] = ["oncompanyopen", "oncompanyopencompleted"];

/// SkipOnMissingLicense and SkipOnMissingPermission (arguments 4 and 5 of the attribute) are equal: the two pairs of every
/// cell, `false, false` and `true, true`.
fn equal_skip_flags(args: &[String]) -> bool {
    flag(args, 4) == flag(args, 5)
}

/// Whether the bare-id subscriber `o` (attribute arguments `args`) to `event` of codeunit `p` is in a shape of this module.
/// `app` gives the app of an object.
pub(super) fn measured<'a>(
    app: impl Fn(&ir::ObjectHead) -> Option<&'a ir::AppInfo>,
    (o, p): (&ir::ObjectHead, &ir::ObjectHead),
    event: &str,
    args: &[String],
) -> bool {
    let (Some(subscriber_app), Some(publisher_app)) = (app(o), app(p)) else {
        return false;
    };
    if !equal_skip_flags(args) {
        return false;
    }
    // A codeunit of a dependency app: the app's own subscribers (the same app) and the app under test's.
    let of_dependency = publisher_app.dependency && (p.app == o.app || !subscriber_app.dependency);
    if of_dependency && !microsoft_app(publisher_app) {
        return dependency_event(p, event);
    }
    !is_manual(o) && microsoft_event(p, publisher_app, event)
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

/// `event` of codeunit `p` of app `publisher_app` is one of the events measured of Microsoft's codeunits: "Format Address" of Base
/// Application and "System Initialization" of the System Application, each by id, name and app id.
fn microsoft_event(p: &ir::ObjectHead, publisher_app: &ir::AppInfo, event: &str) -> bool {
    let named = |(id, name): (u32, &str)| p.id == Some(id) && p.name.eq_ignore_ascii_case(name);
    (named(FORMAT_ADDRESS)
        && publisher_app.id.eq_ignore_ascii_case(ir::BASE_APPLICATION_APP_ID)
        && FORMAT_ADDRESS_EVENTS.contains(&event))
        || (named(SYSTEM_INITIALIZATION)
            && ir::is_system_application_codeunit(SYSTEM_INITIALIZATION.1, &p.name, &publisher_app.id)
            && SYSTEM_INITIALIZATION_EVENTS.contains(&event))
}

/// A static subscriber `o` of dependency app `app` to an event of Company Triggers 2000000003 that the test session raises.
pub(super) fn dependency_company_triggers(o: &ir::ObjectHead, app: &ir::AppInfo, event: &str, args: &[String]) -> bool {
    app.dependency && !is_manual(o) && equal_skip_flags(args) && COMPANY_TRIGGER_EVENTS.contains(&event)
}

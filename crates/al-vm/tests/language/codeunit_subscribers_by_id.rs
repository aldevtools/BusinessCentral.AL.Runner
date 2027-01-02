//! A subscriber that names a codeunit by its bare id (`[EventSubscriber(ObjectType::Codeunit, 79951, ...)]`) of a dependency app,
//! Base Application's "Format Address" 365, the System Application's "System Initialization" 150: served as the name form is and flagged `by-id-format-address`, `by-id-system-initialization` or `by-id-dependency-codeunit` in the shapes corpus PR 2092 measured
//! (SbiCodeunitTests.al at bff63fcf0, `al-vm/src/events/by_id_codeunit.rs`); every other shape refuses the raise.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_testkit::text;

/// (app id, publisher, dependency app, source); dependencies come first, the last app is the app under test and depends on all.
type App<'a> = (&'a str, &'a str, bool, &'a str);

pub(super) fn run(apps: &[App], (object, proc): (&str, &str)) -> Result<al_builtins::value::Value, Signal> {
    use al_sema::workspace::{AppKind, AppSource};
    let sources = apps
        .iter()
        .enumerate()
        .map(|(i, (id, _, _, src))| AppSource {
            id: (*id).into(),
            name: (*id).into(),
            dependencies: apps[..i].iter().map(|a| a.0.to_string()).collect(),
            files: vec![(format!("{id}.al"), src.to_string())],
        })
        .collect();
    let kinds = apps
        .iter()
        .map(|a| if a.2 { AppKind::Dependency } else { AppKind::Workspace })
        .collect();
    let (w, mut l) = al_sema::lower::compile_apps_with(sources, kinds, &Default::default(), None, Default::default());
    assert!(w.diagnostics.is_empty(), "{:?}", w.diagnostics);
    for (info, app) in std::sync::Arc::make_mut(&mut l.program).apps.iter_mut().zip(apps) {
        info.publisher = app.1.to_string();
    }
    // As a test method raises them: some shapes run during one only (`events/during_test.rs`).
    let mut built = al_testkit::Built::new(l);
    let (oi, ri) = built.routine_in(object, proc);
    let instance = built.session.instance(oi);
    built
        .session
        .calling_test_method(|s| s.call(oi, ri, instance, Vec::new()).map(|(value, _)| value))
}

fn refused(r: Result<al_builtins::value::Value, Signal>) -> String {
    match r {
        Err(Signal::Unsupported(m)) => m.to_string(),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// The result of `run` and whether it passed exactly the assumption `entry`.
fn flagged(apps: &[App], call: (&str, &str), entry: Assumption) -> (String, bool) {
    let _ = take_hits();
    let got = text(run(apps, call));
    let hits: std::collections::BTreeSet<_> = take_hits().into_iter().collect();
    (got, hits == [entry].into())
}

/// A publisher codeunit with `event` declared as written and one subscriber of the same app by the bare id `79951`.
fn publisher(event_attribute: &str) -> String {
    format!(
        r#"
codeunit 79951 Pub
{{
    {event_attribute}
    procedure OnWork(var Log: Text) begin end;
    procedure Go(): Text var L: Text; begin OnWork(L); exit(L); end;
}}
"#
    )
}

fn subscriber(codeunit: u32, flags: &str, instance: &str) -> String {
    format!(
        r#"
codeunit {codeunit} Sub{codeunit}
{{
    {instance}
    [EventSubscriber(ObjectType::Codeunit, 79951, 'OnWork', '', {flags})]
    local procedure W(var Log: Text) begin Log += 'ran{codeunit};'; end;
}}
"#
    )
}

const CALL: &str = r#"codeunit 50100 C { procedure F(): Text var P: Codeunit Pub; begin exit(P.Go()); end; }"#;
const INTEGRATION: &str = "[IntegrationEvent(false, false)]";

/// :46: the app under test's subscriber and the dependency app's own, ordered dependency first, flags equal.
#[test]
fn a_dependency_codeunits_own_event_runs_for_both_apps_flagged() {
    for flags in ["false, false", "true, true"] {
        let dep = format!("{}{}", publisher(INTEGRATION), subscriber(79970, flags, ""));
        let ws = format!("{CALL}{}", subscriber(79952, flags, ""));
        let apps = [("dep", "Partner", true, dep.as_str()), ("ws", "", false, ws.as_str())];
        assert_eq!(
            flagged(&apps, ("C", "F"), Assumption::ByIdDependencyCodeunit),
            ("ran79970;ran79952;".to_string(), true),
            "{flags}"
        );
    }
}

/// :72 :59: IncludeSender and BusinessEvent.
#[test]
fn a_dependency_codeunits_include_sender_and_business_events_run_flagged() {
    for event in ["[IntegrationEvent(true, false)]", "[BusinessEvent(false)]"] {
        let dep = publisher(event);
        let ws = format!("{CALL}{}", subscriber(79952, "false, false", ""));
        let apps = [("dep", "Partner", true, dep.as_str()), ("ws", "", false, ws.as_str())];
        assert_eq!(
            flagged(&apps, ("C", "F"), Assumption::ByIdDependencyCodeunit),
            ("ran79952;".to_string(), true),
            "{event}"
        );
    }
}

/// :85: a manual subscriber of the app under test runs only while bound; unbound, the name form's result.
#[test]
fn a_manual_subscriber_to_a_dependency_codeunit_runs_flagged_when_bound() {
    let dep = publisher(INTEGRATION);
    let ws = format!(
        "{CALL}{} codeunit 50101 D {{ procedure B(): Text var M: Codeunit Sub79952; P: Codeunit Pub; R: Text; begin BindSubscription(M); R := P.Go(); UnbindSubscription(M); exit(R + P.Go()); end; }}",
        subscriber(79952, "false, false", "EventSubscriberInstance = Manual;")
    );
    let apps = [("dep", "Partner", true, dep.as_str()), ("ws", "", false, ws.as_str())];
    assert_eq!(
        flagged(&apps, ("D", "B"), Assumption::ByIdDependencyCodeunit),
        ("ran79952;".to_string(), true)
    );
}

/// Mixed flags are not measured: the raise refuses and names the flags.
#[test]
fn mixed_skip_flags_on_a_dependency_codeunit_event_refuse() {
    for flags in ["true, false", "false, true"] {
        let dep = publisher(INTEGRATION);
        let ws = format!("{CALL}{}", subscriber(79952, flags, ""));
        let apps = [("dep", "Partner", true, dep.as_str()), ("ws", "", false, ws.as_str())];
        let m = refused(run(&apps, ("C", "F")));
        assert!(
            m.contains(&format!("by the id 79951 with the Skip flags {flags}")),
            "{m}"
        );
    }
}

/// An unmeasured shape of the publisher's event refuses: GlobalVarAccess, Isolated, BusinessEvent with IncludeSender.
#[test]
fn unmeasured_event_attributes_of_a_dependency_codeunit_refuse() {
    for event in [
        "[IntegrationEvent(false, true)]",
        "[IntegrationEvent(false, false, true)]",
        "[BusinessEvent(true)]",
    ] {
        let dep = publisher(event);
        let ws = format!("{CALL}{}", subscriber(79952, "false, false", ""));
        let apps = [("dep", "Partner", true, dep.as_str()), ("ws", "", false, ws.as_str())];
        let m = refused(run(&apps, ("C", "F")));
        assert!(m.contains("by the id 79951"), "{event}: {m}");
    }
}

/// A codeunit of a Microsoft app (the publisher Microsoft) other than the two measured: not measured, refuses.
#[test]
fn an_event_of_a_microsoft_apps_other_codeunit_refuses() {
    let dep = publisher(INTEGRATION);
    let ws = format!("{CALL}{}", subscriber(79952, "false, false", ""));
    let apps = [("dep", "Microsoft", true, dep.as_str()), ("ws", "", false, ws.as_str())];
    let m = refused(run(&apps, ("C", "F")));
    assert!(m.contains("by the id 79951"), "{m}");
}

/// A dependency app's subscriber to the codeunit of another dependency app is not measured.
#[test]
fn a_dependency_subscriber_to_another_dependencys_codeunit_refuses() {
    let a = publisher(INTEGRATION);
    let b = subscriber(79970, "false, false", "");
    let ws = CALL.to_string();
    let apps = [
        ("a", "Partner", true, a.as_str()),
        ("b", "Partner", true, b.as_str()),
        ("ws", "", false, ws.as_str()),
    ];
    let m = refused(run(&apps, ("C", "F")));
    assert!(m.contains("by the id 79951"), "{m}");
}

/// Stand-ins of the two Microsoft codeunits, in apps with the ids of Base Application and the System Application.
const FORMAT_ADDRESS: &str = r#"
codeunit 365 "Format Address"
{
    [IntegrationEvent(false, false)] procedure OnBeforeFormatAddr(var Log: Text) begin end;
    [IntegrationEvent(false, false)] procedure OnOtherEvent(var Log: Text) begin end;
    procedure Go(): Text var L: Text; begin OnBeforeFormatAddr(L); OnOtherEvent(L); exit(L); end;
}
"#;
const FORMAT_ADDRESS_SUB: &str = r#"
codeunit 50201 Sub
{
    [EventSubscriber(ObjectType::Codeunit, 365, 'OnBeforeFormatAddr', '', false, false)]
    local procedure W(var Log: Text) begin Log += 'before;'; end;
}
"#;
const CALL_FORMAT: &str =
    r#"codeunit 50100 C { procedure F(): Text var P: Codeunit "Format Address"; begin exit(P.Go()); end; }"#;

/// :110: Format Address's OnBeforeFormatAddr by id, from the app under test and from a dependency app, flagged.
#[test]
fn a_format_address_event_by_id_runs_flagged() {
    let base = al_ir::BASE_APPLICATION_APP_ID;
    let ws = format!("{CALL_FORMAT}{FORMAT_ADDRESS_SUB}");
    let apps = [
        (base, "Microsoft", true, FORMAT_ADDRESS),
        ("ws", "", false, ws.as_str()),
    ];
    assert_eq!(
        flagged(&apps, ("C", "F"), Assumption::ByIdFormatAddress),
        ("before;".to_string(), true)
    );
    let lib = FORMAT_ADDRESS_SUB;
    let apps = [
        (base, "Microsoft", true, FORMAT_ADDRESS),
        ("lib", "Partner", true, lib),
        ("ws", "", false, CALL_FORMAT),
    ];
    assert_eq!(
        flagged(&apps, ("C", "F"), Assumption::ByIdFormatAddress),
        ("before;".to_string(), true)
    );
}

/// Corpus PR 3273: mixed Skip flags on Format Address, and any other integration event of a Base Application codeunit with
/// any flags, run in the order of the apps, flagged `by-id-base-application-codeunit`.
#[test]
fn every_integration_event_of_a_base_application_codeunit_runs_flagged() {
    let base = al_ir::BASE_APPLICATION_APP_ID;
    for (event, flags) in [
        ("OnBeforeFormatAddr", "true, false"),
        ("OnBeforeFormatAddr", "false, true"),
        ("OnOtherEvent", "false, false"),
        ("OnOtherEvent", "true, true"),
    ] {
        let sub = FORMAT_ADDRESS_SUB
            .replace("OnBeforeFormatAddr", event)
            .replace("false, false)]", &format!("{flags})]"));
        let lib = sub.replace("50201 Sub", "50202 Lib").replace("'before;'", "'lib;'");
        let ws = format!("{CALL_FORMAT}{sub}");
        let apps = [
            (base, "Microsoft", true, FORMAT_ADDRESS),
            ("lib", "Partner", true, lib.as_str()),
            ("ws", "", false, ws.as_str()),
        ];
        assert_eq!(
            flagged(&apps, ("C", "F"), Assumption::ByIdBaseApplicationCodeunit),
            ("lib;before;".to_string(), true),
            "{event} {flags}"
        );
    }
}

/// A manual subscriber, IncludeSender, GlobalVarAccess, an isolated event, a BusinessEvent and another app than Base
/// Application refuse.
#[test]
fn unmeasured_base_application_shapes_refuse() {
    let base = al_ir::BASE_APPLICATION_APP_ID;
    let declared = |attribute: &str| {
        FORMAT_ADDRESS.replace(
            "[IntegrationEvent(false, false)] procedure OnBeforeFormatAddr",
            &format!("{attribute} procedure OnBeforeFormatAddr"),
        )
    };
    for (app_id, attribute) in [
        (base, "[IntegrationEvent(true, false)]"),
        (base, "[IntegrationEvent(false, true)]"),
        (base, "[IntegrationEvent(false, false, true)]"),
        (base, "[BusinessEvent(false)]"),
        ("other", "[IntegrationEvent(false, false)]"),
    ] {
        let publisher = declared(attribute);
        let sub = FORMAT_ADDRESS_SUB.replace("false, false)]", "true, false)]");
        let ws = format!("{CALL_FORMAT}{sub}");
        let apps = [
            (app_id, "Microsoft", true, publisher.as_str()),
            ("ws", "", false, ws.as_str()),
        ];
        let m = refused(run(&apps, ("C", "F")));
        assert!(m.contains("by the id 365"), "{attribute}: {m}");
    }
    let manual = FORMAT_ADDRESS_SUB.replace(
        "codeunit 50201 Sub\n{",
        "codeunit 50201 Sub\n{\n    EventSubscriberInstance = Manual;",
    );
    let bind = CALL_FORMAT.replace("begin exit", "S: Codeunit Sub; begin BindSubscription(S); exit");
    let ws = format!("{bind}{manual}");
    let apps = [
        (base, "Microsoft", true, FORMAT_ADDRESS),
        ("ws", "", false, ws.as_str()),
    ];
    let m = refused(run(&apps, ("C", "F")));
    assert!(m.contains("by the id 365"), "bound manual subscriber: {m}");
}

const SYSTEM_INITIALIZATION: &str = r#"
codeunit 150 "System Initialization"
{
    [IntegrationEvent(false, false)] procedure OnAfterLogin(var Log: Text) begin end;
    procedure Go(): Text var L: Text; begin OnAfterLogin(L); exit(L); end;
}
"#;

/// :149: System Initialization's OnAfterLogin by id (the System Application's), flagged; of another app, refuses.
#[test]
fn a_system_initialization_event_by_id_runs_only_in_the_system_application() {
    let sub = r#"
codeunit 50201 Sub
{
    [EventSubscriber(ObjectType::Codeunit, 150, 'OnAfterLogin', '', false, false)]
    local procedure W(var Log: Text) begin Log += 'login;'; end;
}
codeunit 50100 C { procedure F(): Text var P: Codeunit "System Initialization"; begin exit(P.Go()); end; }
"#;
    let apps = [
        (
            al_ir::SYSTEM_APPLICATION_APP_ID,
            "Microsoft",
            true,
            SYSTEM_INITIALIZATION,
        ),
        ("ws", "", false, sub),
    ];
    assert_eq!(
        flagged(&apps, ("C", "F"), Assumption::ByIdSystemInitialization),
        ("login;".to_string(), true)
    );
    let apps = [
        ("other", "Microsoft", true, SYSTEM_INITIALIZATION),
        ("ws", "", false, sub),
    ];
    let m = refused(run(&apps, ("C", "F")));
    assert!(m.contains("by the id 150"), "{m}");
}

/// :149 :168: a dependency app's subscriber to System Initialization is raised at the login only, which the runtime does not model
/// for it; it keeps main's refusal, for either event and either Skip flags.
#[test]
fn a_dependency_apps_system_initialization_subscriber_by_id_refuses() {
    for (event, flags) in [
        ("OnAfterLogin", "false, false"),
        ("OnAfterLogin", "true, true"),
        ("OnAfterInitialization", "false, false"),
    ] {
        let sub = format!(
            r#"
codeunit 50201 Sub
{{
    [EventSubscriber(ObjectType::Codeunit, 150, '{event}', '', {flags})]
    local procedure W(var Log: Text) begin Log += 'login;'; end;
}}
"#
        );
        let publisher = SYSTEM_INITIALIZATION
            .replace(
                "[IntegrationEvent(false, false)] procedure OnAfterLogin",
                &format!("[IntegrationEvent(false, false)] procedure {event}"),
            )
            .replace("OnAfterLogin(L)", &format!("{event}(L)"));
        let apps = [
            (al_ir::SYSTEM_APPLICATION_APP_ID, "Microsoft", true, publisher.as_str()),
            ("lib", "Partner", true, sub.as_str()),
            (
                "ws",
                "",
                false,
                r#"codeunit 50100 C { procedure F(): Text var P: Codeunit "System Initialization"; begin exit(P.Go()); end; }"#,
            ),
        ];
        let m = refused(run(&apps, ("C", "F")));
        assert!(m.contains("by the id 150"), "{event} {flags}: {m}");
    }
}

/// A manual subscriber of a Microsoft codeunit is not measured: it refuses while bound.
#[test]
fn a_manual_subscriber_to_format_address_refuses_while_bound() {
    let sub = FORMAT_ADDRESS_SUB.replace(
        "codeunit 50201 Sub\n{",
        "codeunit 50201 Sub\n{\n    EventSubscriberInstance = Manual;",
    );
    let ws = format!(
        "{CALL_FORMAT}{sub} codeunit 50101 D {{ procedure B(): Text var M: Codeunit Sub; P: Codeunit \"Format Address\"; begin BindSubscription(M); exit(P.Go()); end; }}"
    );
    let apps = [
        (al_ir::BASE_APPLICATION_APP_ID, "Microsoft", true, FORMAT_ADDRESS),
        ("ws", "", false, ws.as_str()),
    ];
    let m = refused(run(&apps, ("D", "B")));
    assert!(m.contains("by the id 365"), "{m}");
}

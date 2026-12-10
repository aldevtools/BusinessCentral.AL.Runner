//! The order of one event's subscribers across two apps when one app sees the other only through a dependency a corpus
//! run added for its floors (`AppInfo::implied_dependencies`, assumption `application-floor-implies-dependencies`,
//! al-runner issue 10087): the test is flagged only when the order differs without that dependency (al-vm
//! `app_graph.rs`). The order itself is main's (corpus:"LT BW Subscriber Order Tests"/SubscriberOrder_OneEventOfADependencyApp_AcrossFourApps for
//! dependency order, corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps for apps that do not depend on each other).

use al_builtins::assumptions::{self, Assumption};
use al_sema::workspace::AppSource;
use al_testkit::text;
use std::sync::Arc;

const PUBLISHER: &str = r#"
codeunit 61200 "Floor Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin Log += S + ';'; end;
    procedure Get(): Text begin exit(Log); end;
}
codeunit 61201 "Floor Pub"
{
    procedure Raise(): Text var L: Codeunit "Floor Log"; begin OnFloor(); exit(L.Get()); end;
    [IntegrationEvent(false, false)]
    procedure OnFloor() begin end;
}
"#;

fn sub(id: u32, tag: &str) -> String {
    format!(
        r#"codeunit {id} "Floor Sub {tag}"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Floor Pub", 'OnFloor', '', false, false)]
    local procedure H() var L: Codeunit "Floor Log"; begin L.Add('{tag}'); end;
}}
"#
    )
}

const BASE_APPLICATION: &str = al_ir::BASE_APPLICATION_APP_ID;
const SYSTEM_APPLICATION: &str = al_ir::SYSTEM_APPLICATION_APP_ID;
const BUSINESS_FOUNDATION: &str = "f3552374-a1f2-4356-848e-196002525837";

type Raised = (
    Result<al_builtins::value::Value, al_builtins::native::Signal>,
    Vec<Assumption>,
);

/// An app `id` with `dependencies` and one source file.
fn app(id: &str, dependencies: &[&str], src: String) -> AppSource {
    AppSource {
        id: id.into(),
        name: format!("Floor {id}"),
        dependencies: dependencies.iter().map(|d| d.to_string()).collect(),
        files: vec![("f.al".into(), src)],
    }
}

/// Raise the publisher's event over `apps`, where each `(app, ids)` of `implied` names dependencies only a floor implies.
fn raise_apps(apps: Vec<AppSource>, implied: &[(&str, &[&str])]) -> Raised {
    let mut lowered = al_testkit::compile_apps(apps);
    let program = Arc::make_mut(&mut lowered.program);
    for (id, ids) in implied {
        let at = program.apps.iter().position(|a| a.id == *id).expect("an implied app");
        program.apps[at].implied_dependencies = ids.iter().map(|d| d.to_string()).collect();
    }
    let mut b = al_testkit::Built::new(lowered);
    assumptions::clear_hits();
    let log = b.run_in("Floor Pub", "Raise");
    (log, assumptions::take_hits())
}

/// App `publisher` (the publisher and subscriber P) and app `dependent` (the source `dependent_src`), which depends on
/// `publisher` only through an implied dependency. The subscribers' log and the marks of the raise.
fn raise(publisher: &str, dependent: &str, dependent_src: String) -> (String, Vec<Assumption>) {
    let (log, hits) = raise_result(publisher, dependent, dependent_src);
    (text(log), hits)
}

fn raise_result(publisher: &str, dependent: &str, dependent_src: String) -> Raised {
    let apps = vec![
        app(publisher, &[], format!("{PUBLISHER}{}", sub(61290, "P"))),
        app(dependent, &[publisher], dependent_src),
    ];
    raise_apps(apps, &[(dependent, &[publisher])])
}

#[test]
fn an_order_that_differs_without_the_implied_dependency_is_flagged() {
    // With the dependency P runs first; without it the apps do not depend on each other and the lower app id ("1...")
    // runs first.
    let (log, hits) = raise(BASE_APPLICATION, "1-floor-dependent", sub(61210, "D"));
    assert_eq!(log, "P;D;");
    assert!(
        hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}

#[test]
fn an_order_that_is_the_same_without_the_implied_dependency_is_clean() {
    // Without the dependency the lower app id (Base Application, "4...") runs first: the same order.
    let (log, hits) = raise(BASE_APPLICATION, "b-floor-dependent", sub(61210, "D"));
    assert_eq!(log, "P;D;");
    assert!(
        !hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}

#[test]
fn a_raise_within_one_app_is_clean() {
    // Only P subscribes when D's app holds no subscriber: one app, no order across apps to ask.
    let (log, hits) = raise(
        BASE_APPLICATION,
        "1-floor-dependent",
        "codeunit 61211 \"Floor Empty\" { }".into(),
    );
    assert_eq!(log, "P;");
    assert!(
        !hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}

// corpus PR 1878 (not yet pinned) measures Base Application and corpus-app subscribers of one event
// (ImpliedAppTests.al:262-331), not a System Application or Business Foundation one: such a subscriber keeps the place
// its declared dependencies give (main's answer), and a test that runs it is not flagged for it.
#[test]
fn a_platform_app_subscriber_keeps_its_declared_place_and_is_clean() {
    for publisher in [SYSTEM_APPLICATION, BUSINESS_FOUNDATION] {
        // "1..." sorts before both ids: without the edge D runs first, and that stays the order.
        let (log, hits) = raise(publisher, "1-floor-dependent", sub(61210, "D"));
        assert_eq!(log, "D;P;", "{publisher}");
        assert!(
            !hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
            "{publisher}: {hits:?}"
        );
    }
}

#[test]
fn a_system_application_subscriber_does_not_stop_the_measured_base_application_order() {
    // System Application publishes; Base Application (B) and a corpus app (C, "1..." sorts before Base Application)
    // declare it, and C implies Base Application and System Application. System Application stays first (declared);
    // the measured pair puts Base Application before C. Without the implied edges C would run before Base Application.
    let apps = vec![
        app(SYSTEM_APPLICATION, &[], format!("{PUBLISHER}{}", sub(61290, "P"))),
        app(BASE_APPLICATION, &[SYSTEM_APPLICATION], sub(61291, "B")),
        app(
            "1-floor-corpus",
            &[SYSTEM_APPLICATION, BASE_APPLICATION],
            sub(61210, "C"),
        ),
    ];
    let (log, hits) = raise_apps(
        apps,
        &[("1-floor-corpus", &[BASE_APPLICATION, SYSTEM_APPLICATION])],
    );
    assert_eq!(text(log), "P;B;C;");
    assert!(
        hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}

#[test]
fn a_system_application_subscriber_moved_only_by_an_unmeasured_edge_keeps_its_declared_place() {
    // Control: C implies only System Application, not Base Application: no measured edge, the declared order D... runs.
    let apps = vec![
        app(SYSTEM_APPLICATION, &[], format!("{PUBLISHER}{}", sub(61290, "P"))),
        app("1-floor-corpus", &[SYSTEM_APPLICATION], sub(61210, "C")),
    ];
    let (log, hits) = raise_apps(apps, &[("1-floor-corpus", &[SYSTEM_APPLICATION])]);
    assert_eq!(text(log), "C;P;");
    assert!(
        !hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}

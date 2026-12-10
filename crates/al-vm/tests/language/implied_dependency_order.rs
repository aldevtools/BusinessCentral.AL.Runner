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

/// App `publisher` (the publisher and subscriber P) and app `dependent` (the source `dependent_src`), which depends on
/// `publisher` only through an implied dependency. The subscribers' log and the marks of the raise.
fn raise(publisher: &str, dependent: &str, dependent_src: String) -> (String, Vec<Assumption>) {
    let (log, hits) = raise_result(publisher, dependent, dependent_src);
    (text(log), hits)
}

fn raise_result(
    publisher: &str,
    dependent: &str,
    dependent_src: String,
) -> (
    Result<al_builtins::value::Value, al_builtins::native::Signal>,
    Vec<Assumption>,
) {
    let apps = vec![
        AppSource {
            id: publisher.into(),
            name: "Floor Publisher".into(),
            dependencies: vec![],
            files: vec![("p.al".into(), format!("{PUBLISHER}{}", sub(61290, "P")))],
        },
        AppSource {
            id: dependent.into(),
            name: "Floor Dependent".into(),
            dependencies: vec![publisher.into()],
            files: vec![("d.al".into(), dependent_src)],
        },
    ];
    let mut lowered = al_testkit::compile_apps(apps);
    let program = Arc::make_mut(&mut lowered.program);
    let at = program
        .apps
        .iter()
        .position(|a| a.id == dependent)
        .expect("the dependent app");
    program.apps[at].implied_dependencies = vec![publisher.into()];
    let mut b = al_testkit::Built::new(lowered);
    assumptions::clear_hits();
    let log = b.run_in("Floor Pub", "Raise");
    (log, assumptions::take_hits())
}

#[test]
fn an_order_that_differs_without_the_implied_dependency_is_flagged() {
    // With the dependency P runs first; without it the apps do not depend on each other and the lower app id ("b...")
    // runs first.
    let (log, hits) = raise("z-floor-publisher", "b-floor-dependent", sub(61210, "D"));
    assert_eq!(log, "P;D;");
    assert!(
        hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}

#[test]
fn an_order_that_is_the_same_without_the_implied_dependency_is_clean() {
    // Without the dependency the lower app id ("a...") runs first: the same order.
    let (log, hits) = raise("a-floor-publisher", "b-floor-dependent", sub(61210, "D"));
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
        "z-floor-publisher",
        "b-floor-dependent",
        "codeunit 61211 \"Floor Empty\" { }".into(),
    );
    assert_eq!(log, "P;");
    assert!(
        !hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}

// corpus PR 1878 (not yet pinned) measures Base Application and corpus-app subscribers of one event
// (ImpliedAppTests.al:262-331), not a System Application one: where the implied edges change the order, the raise refuses.
const SYSTEM_APPLICATION: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";

#[test]
fn a_system_application_subscriber_whose_order_the_implied_edge_changes_refuses() {
    // "1..." sorts before the System Application id: without the dependency D runs first, with it P first.
    let (log, _) = raise_result(SYSTEM_APPLICATION, "1-floor-dependent", sub(61210, "D"));
    let err = format!("{:?}", log.expect_err("refused"));
    assert!(err.contains("System Application subscriber"), "{err}");
}

#[test]
fn a_system_application_subscriber_whose_order_the_implied_edge_keeps_runs() {
    let (log, hits) = raise_result(SYSTEM_APPLICATION, "b-floor-dependent", sub(61210, "D"));
    assert_eq!(text(log), "P;D;");
    assert!(
        !hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}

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
const BUSINESS_FOUNDATION: &str = al_ir::BUSINESS_FOUNDATION_APP_ID;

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

const FLAGGED: Assumption = Assumption::ApplicationFloorImpliesDependencies;

// Probe 10149 (corpus branch probe-10149-baseapp-subscriber-order, SubscriberOrderTests.al; BC 27.5, 28.5 and 29.0):
// every System Application, Business Foundation and Base Application subscriber runs before every corpus app's, at every
// app id. Without the implied dependency the lower app id ("1...") would run first.
#[test]
fn a_platform_app_subscriber_runs_before_a_floor_corpus_app_and_the_order_is_flagged() {
    for publisher in [SYSTEM_APPLICATION, BUSINESS_FOUNDATION, BASE_APPLICATION] {
        let (log, hits) = raise(publisher, "1-floor-dependent", sub(61210, "D"));
        assert_eq!(log, "P;D;", "{publisher}");
        assert!(hits.contains(&FLAGGED), "{publisher}: {hits:?}");
    }
}

#[test]
fn an_order_that_is_the_same_without_the_implied_dependency_is_clean() {
    // Base Application ("4...") sorts before "b..." without the dependency too: the same order.
    let (log, hits) = raise(BASE_APPLICATION, "b-floor-dependent", sub(61210, "D"));
    assert_eq!(log, "P;D;");
    assert!(!hits.contains(&FLAGGED), "{hits:?}");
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
    assert!(!hits.contains(&FLAGGED), "{hits:?}");
}

#[test]
fn a_system_application_and_a_base_application_subscriber_and_a_corpus_app() {
    // C ("1...") sorts before both without its implied edges: platform apps first, in their declared order.
    let apps = vec![
        app(SYSTEM_APPLICATION, &[], format!("{PUBLISHER}{}", sub(61290, "P"))),
        app(BASE_APPLICATION, &[SYSTEM_APPLICATION], sub(61291, "B")),
        app(
            "1-floor-corpus",
            &[SYSTEM_APPLICATION, BASE_APPLICATION],
            sub(61210, "C"),
        ),
    ];
    let (log, hits) = raise_apps(apps, &[("1-floor-corpus", &[BASE_APPLICATION, SYSTEM_APPLICATION])]);
    assert_eq!(text(log), "P;B;C;");
    assert!(hits.contains(&FLAGGED), "{hits:?}");
}

#[test]
fn a_corpus_dependency_with_a_higher_app_id_runs_after_the_platform_app() {
    // C ("1...") declares F ("5...") and implies System Application; F implies it too and does not declare it. The
    // declared walk visits F before System Application; the measured order puts System Application first.
    let apps = vec![
        app(SYSTEM_APPLICATION, &[], format!("{PUBLISHER}{}", sub(61290, "P"))),
        app("5-floor-dep", &[SYSTEM_APPLICATION], sub(61220, "F")),
        app("1-floor-corpus", &["5-floor-dep", SYSTEM_APPLICATION], sub(61210, "C")),
    ];
    let (log, hits) = raise_apps(
        apps,
        &[
            ("1-floor-corpus", &[SYSTEM_APPLICATION]),
            ("5-floor-dep", &[SYSTEM_APPLICATION]),
        ],
    );
    assert_eq!(text(log), "P;F;C;");
    assert!(hits.contains(&FLAGGED), "{hits:?}");
}

#[test]
fn a_corpus_app_without_implied_dependencies_keeps_the_declared_order_and_is_clean() {
    // Control: the form of "1-plain" is not one that gets implied dependencies, so the order is main's, unflagged.
    let apps = vec![
        app(SYSTEM_APPLICATION, &[], format!("{PUBLISHER}{}", sub(61290, "P"))),
        app("1-plain", &[SYSTEM_APPLICATION], sub(61210, "A")),
        app("2-floor", &[SYSTEM_APPLICATION], sub(61220, "B")),
    ];
    let (log, hits) = raise_apps(apps, &[("2-floor", &[SYSTEM_APPLICATION])]);
    assert_eq!(text(log), "P;A;B;");
    assert!(!hits.contains(&FLAGGED), "{hits:?}");
}

#[test]
fn a_plain_subscriber_beside_an_empty_dependency_app_keeps_the_order_main_gave() {
    // "1-floor" declares nothing and implies Base Application; "2-plain" declares Base Application and no floor. Not every
    // subscriber app is a measured one, so the platform-first rule does not apply; main's order (its implied edge, Base
    // Application first, then "1", then "2") stays, and the implied edge is flagged where it changes the order.
    let apps = vec![
        app(BASE_APPLICATION, &[], format!("{PUBLISHER}{}", sub(61290, "P"))),
        app("1-floor", &[BASE_APPLICATION], sub(61210, "D")),
        app("2-plain", &[BASE_APPLICATION], sub(61220, "Q")),
    ];
    let (log, hits) = raise_apps(apps, &[("1-floor", &[BASE_APPLICATION])]);
    assert_eq!(text(log), "P;D;Q;");
    assert!(hits.contains(&FLAGGED), "{hits:?}");
}

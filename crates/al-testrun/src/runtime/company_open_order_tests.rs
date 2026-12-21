//! The order of the Company Triggers subscribers of apps under test in the test session's company open (`open_order_apps.rs`,
//! assumption `company-open-order-across-apps`). The corpus pins the order for a chain of apps under test
//! (corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence); these tests pin its edges: which apps are
//! ordered, which keep main's order by codeunit id, and which steps carry the mark.
use super::*;
use al_builtins::assumptions::Assumption;
use al_sema::workspace::{AppKind, AppSource};

/// One app of a program: its name, the apps (by index) it depends on, its source and whether it is an app under test.
type App<'a> = (&'a str, &'a [usize], &'a str, bool);

const LOG: &str = "codeunit 50900 Log { SingleInstance = true; var L: Text; procedure Add(E: Text) begin L += E + ';'; end; procedure Take(): Text begin exit(L); end; }";

fn sub(id: u32, name: &str, event: &str) -> String {
    format!(
        "codeunit {id} \"{name} {id}\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", '{event}', '', false, false)] local procedure S() var Log: Codeunit Log; begin Log.Add('{name}'); end; }}"
    )
}

/// What the subscribers wrote to the log when the test session opened the company, and the marks that step carried.
fn opened(apps: &[App<'_>]) -> (String, Option<al_builtins::assumptions::HitBits>) {
    let sources = (apps.iter().enumerate())
        .map(|(i, (name, deps, src, _))| AppSource {
            id: format!("app{i}"),
            name: name.to_string(),
            dependencies: deps.iter().map(|d| format!("app{d}")).collect(),
            files: vec![(format!("app{i}.al"), src.to_string())],
        })
        .collect();
    let kinds = apps
        .iter()
        .map(|a| if a.3 { AppKind::Workspace } else { AppKind::Dependency })
        .collect();
    let (ws, l) = al_sema::lower::compile_apps(sources, kinds, &Default::default());
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let mut engine = Engine::new(l.program.clone(), blocked);
    std::sync::Arc::get_mut(&mut engine)
        .expect("a fresh engine")
        .emit_version = al_vm::emit_version::EmitVersion::known(29022);
    let mut session = Session::new(engine);
    let wrote = crate::install::test_session_company_open(&l, &mut session, false, &[], false).expect("the step runs");
    let log = (l.program.objects.iter()).position(|o| o.name == "Log").unwrap();
    let take = (l.program.objects[log].routines.iter()).position(|r| r.name == "Take").unwrap();
    let inst = session.instance(log);
    let text = match session.call(log, take, inst, Vec::new()) {
        Ok((al_builtins::value::Value::Text(t), _)) => t.to_string(),
        other => panic!("{other:?}"),
    };
    (text, wrote.company_open_marks.map(|m| m.marks))
}

fn marked(marks: Option<al_builtins::assumptions::HitBits>) -> bool {
    marks.is_some_and(|m| m.has(Assumption::CompanyOpenOrderAcrossApps))
}

/// Apps A <- B <- C under test, the subscriber codeunit ids falling along the chain: dependency order, the apps' subscribers
/// of one app in codeunit id order, and the places the order moved carry the mark.
#[test]
fn a_chain_of_apps_under_test_runs_app_by_app_in_dependency_order() {
    let a = format!("{LOG} {} {}", sub(50991, "A2", "OnCompanyOpen"), sub(50990, "A1", "OnCompanyOpen"));
    let b = sub(50950, "B", "OnCompanyOpen");
    let c = sub(50920, "C", "OnCompanyOpen");
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true), ("C", &[1], &c, true)]);
    assert_eq!(log, "A1;A2;B;C;");
    assert!(marked(marks));
}

/// A chain through a middle app that holds no subscriber is still a chain (the apps compared are the apps with subscribers).
#[test]
fn a_chain_through_an_app_without_subscribers_is_a_chain() {
    let a = format!("{LOG} {}", sub(50990, "A", "OnCompanyOpen"));
    let c = sub(50920, "C", "OnCompanyOpen");
    let (log, _) = opened(&[("A", &[], &a, true), ("B", &[0], "", true), ("C", &[1], &c, true)]);
    assert_eq!(log, "A;C;");
}

/// OnCompanyOpenCompleted follows the same order as OnCompanyOpen.
#[test]
fn the_completed_event_runs_in_the_same_order() {
    let a = format!("{LOG} {}", sub(50990, "A", "OnCompanyOpenCompleted"));
    let b = sub(50920, "B", "OnCompanyOpenCompleted");
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;B;");
    assert!(marked(marks));
}

/// Where the codeunit ids already fall along the dependencies, nothing moved: no mark.
#[test]
fn a_chain_in_dependency_order_already_moves_nothing() {
    let a = format!("{LOG} {}", sub(50910, "A", "OnCompanyOpen"));
    let b = sub(50920, "B", "OnCompanyOpen");
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;B;");
    assert!(!marked(marks));
}

/// Two apps that do not depend on one another keep main's order by codeunit id (BC's order for them is not measured here), also
/// when a third app they both depend on is ordered before them.
#[test]
fn apps_that_do_not_depend_on_one_another_keep_the_order_by_codeunit_id() {
    let a = format!("{LOG} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = sub(50950, "B", "OnCompanyOpen");
    let c = sub(50920, "C", "OnCompanyOpen");
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true), ("C", &[0], &c, true)]);
    assert_eq!(log, "C;B;A;");
    assert!(!marked(marks));
}

/// A subscriber of a dependency app (not under test) is not one of the apps ordered: it keeps its place by codeunit id.
#[test]
fn a_dependency_apps_subscriber_keeps_its_place() {
    let a = format!("{LOG} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = sub(50950, "B", "OnCompanyOpen");
    let c = sub(50920, "C", "OnCompanyOpen");
    let (log, _) = opened(&[("A", &[], &a, false), ("B", &[0], &b, true), ("C", &[1], &c, true)]);
    assert_eq!(log, "C;B;");
}

/// One app under test: the order by codeunit id, nothing moved.
#[test]
fn one_app_runs_in_codeunit_id_order() {
    let a = format!("{LOG} {} {}", sub(50991, "A2", "OnCompanyOpen"), sub(50990, "A1", "OnCompanyOpen"));
    let (log, marks) = opened(&[("A", &[], &a, true)]);
    assert_eq!(log, "A1;A2;");
    assert!(!marked(marks));
}

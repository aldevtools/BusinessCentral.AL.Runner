//! The order of the Company Triggers subscribers of apps under test in the test session's company open (`open_order_apps.rs`,
//! assumption `company-open-order-across-apps`). The corpus pins the order for a chain of apps under test
//! (corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence); these tests pin its edges: which apps are
//! ordered, which keep main's order by codeunit id, and which steps carry the mark.
use super::*;
use al_builtins::assumptions::Assumption;
use al_sema::workspace::{AppKind, AppSource};

/// One app of a program: its name, the apps (by index) it depends on, its source and whether it is an app under test.
type App<'a> = (&'a str, &'a [usize], &'a str, bool);

const LOG: &str =
    "table 50900 Seen { fields { field(1; Id; Integer) { } field(2; E; Text[30]) { } } keys { key(PK; Id) { } } }";
const OTHER_LOG: &str =
    "table 50901 SeenToo { fields { field(1; Id; Integer) { } field(2; E; Text[30]) { } } keys { key(PK; Id) { } } }";
const READER: &str = "codeunit 50902 Reader { procedure Take(): Text var S: Record Seen; T: Text; begin if S.FindSet() then repeat T += S.E + ';'; until S.Next() = 0; exit(T); end; }";

fn sub(id: u32, name: &str, event: &str) -> String {
    sub_in(id, name, event, "Seen")
}

fn sub_in(id: u32, name: &str, event: &str, table: &str) -> String {
    format!(
        "codeunit {id} \"{name} {id}\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", '{event}', '', false, false)] local procedure S() var L: Record {table}; begin L.Id := L.Count() + 1; L.E := '{name}'; L.Insert(); end; }}"
    )
}

/// The program of `apps`, lowered, with an engine whose emit version is known.
fn program(apps: &[App<'_>]) -> (al_sema::lower::Lowered, std::sync::Arc<Engine>) {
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
    let (ws, l) = al_sema::lower::compile_apps_with(
        sources,
        kinds,
        &Default::default(),
        None,
        // The dependency apps' Company Triggers subscribers are compiled (the login's raise).
        al_sema::check::Roots {
            company_install_events: true,
            ..Default::default()
        },
    );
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
    (l, engine)
}

/// What the subscribers wrote to the log when the test session opened the company, what the step carried, and the marks every
/// test carries.
fn opened_with(
    apps: &[App<'_>],
) -> (
    String,
    crate::install::CompanyOpenWrites,
    al_builtins::assumptions::HitBits,
) {
    al_builtins::assumptions::clear_hits();
    let (l, engine) = program(apps);
    let mut session = Session::new(engine);
    let wrote = crate::install::test_session_company_open(&l, &mut session, false, &[], false).expect("the step runs");
    let global = al_builtins::assumptions::take_hit_bits();
    let Some(reader) = (l.program.objects.iter()).position(|o| o.name == "Reader") else {
        return (String::new(), wrote, global);
    };
    let inst = session.instance(reader);
    let text = match session.call(reader, 0, inst, Vec::new()) {
        Ok((al_builtins::value::Value::Text(t), _)) => t.to_string(),
        other => panic!("{other:?}"),
    };
    (text, wrote, global)
}

/// [`opened_with`]: the log and the marks of the order a test that sees what a crossed step wrote carries.
fn opened(apps: &[App<'_>]) -> (String, Option<al_builtins::assumptions::HitBits>) {
    let (text, wrote, _) = opened_with(apps);
    (text, wrote.company_open_order.map(|m| m.marks))
}

fn marked(marks: Option<al_builtins::assumptions::HitBits>) -> bool {
    marks.is_some_and(|m| m.has(Assumption::CompanyOpenOrderAcrossApps))
}

/// Apps A <- B <- C under test, the subscriber codeunit ids falling along the chain: dependency order, the apps' subscribers
/// of one app in codeunit id order, and the places the order moved carry the mark.
#[test]
fn a_chain_of_apps_under_test_runs_app_by_app_in_dependency_order() {
    let a = format!(
        "{LOG} {READER} {} {}",
        sub(50991, "A2", "OnCompanyOpen"),
        sub(50990, "A1", "OnCompanyOpen")
    );
    let b = sub(50950, "B", "OnCompanyOpen");
    let c = sub(50920, "C", "OnCompanyOpen");
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true), ("C", &[1], &c, true)]);
    assert_eq!(log, "A1;A2;B;C;");
    assert!(marked(marks));
}

/// A chain through a middle app that holds no subscriber is still a chain (the apps compared are the apps with subscribers).
#[test]
fn a_chain_through_an_app_without_subscribers_is_a_chain() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let c = sub(50920, "C", "OnCompanyOpen");
    let (log, _) = opened(&[("A", &[], &a, true), ("B", &[0], "", true), ("C", &[1], &c, true)]);
    assert_eq!(log, "A;C;");
}

/// OnCompanyOpenCompleted follows the same order as OnCompanyOpen.
#[test]
fn the_completed_event_runs_in_the_same_order() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpenCompleted"));
    let b = sub(50920, "B", "OnCompanyOpenCompleted");
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;B;");
    assert!(marked(marks));
}

/// Where the codeunit ids already fall along the dependencies, nothing moved: no mark.
#[test]
fn a_chain_in_dependency_order_already_moves_nothing() {
    let a = format!("{LOG} {READER} {}", sub(50910, "A", "OnCompanyOpen"));
    let b = sub(50920, "B", "OnCompanyOpen");
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;B;");
    assert!(!marked(marks));
}

/// Two apps that do not depend on one another keep main's order by codeunit id (BC's order for them is not measured here), also
/// when a third app they both depend on is ordered before them.
#[test]
fn apps_that_do_not_depend_on_one_another_keep_the_order_by_codeunit_id() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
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
    let b = format!("{READER} {}", sub(50950, "B", "OnCompanyOpen"));
    let c = sub(50920, "C", "OnCompanyOpen");
    let (log, _) = opened(&[("A", &[], &a, false), ("B", &[0], &b, true), ("C", &[1], &c, true)]);
    assert_eq!(log, "B;C;");
}

/// One app under test: the order by codeunit id, nothing moved.
#[test]
fn one_app_runs_in_codeunit_id_order() {
    let a = format!(
        "{LOG} {READER} {} {}",
        sub(50991, "A2", "OnCompanyOpen"),
        sub(50990, "A1", "OnCompanyOpen")
    );
    let (log, marks) = opened(&[("A", &[], &a, true)]);
    assert_eq!(log, "A1;A2;");
    assert!(!marked(marks));
}

/// Steps that share nothing (each writes a table of its own, no SingleInstance codeunit between them) run in dependency
/// order too, but no test can see the difference: no mark.
#[test]
fn steps_that_share_nothing_carry_no_mark() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!("{OTHER_LOG} {}", sub_in(50920, "B", "OnCompanyOpen", "SeenToo"));
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;");
    assert!(!marked(marks));
}

/// A subscriber `id` that runs `body` with the locals `vars`, at OnCompanyOpen.
fn step(id: u32, name: &str, vars: &str, body: &str) -> String {
    format!(
        "codeunit {id} \"{name} {id}\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)] local procedure S() var {vars} begin {body} end; }}"
    )
}

const SINGLE: &str = "codeunit 50905 Single { SingleInstance = true; var N: Integer; procedure Set(V: Integer) begin N := V; end; procedure Get(): Integer begin exit(N); end; }";
const TRIG: &str = "table 50903 Trig { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }";
const SUB: &str = "codeunit 50904 TrigSub { [EventSubscriber(ObjectType::Table, Database::Trig, 'OnAfterInsertEvent', '', false, false)] local procedure H() var S: Record Seen; U: Record SeenToo; begin U.Id := S.Count(); U.E := 'T'; U.Insert(); end; }";

/// A subscriber `id` of OnCompanyOpenCompleted that does nothing.
fn completed(id: u32, name: &str) -> String {
    step(id, name, "", "").replace("'OnCompanyOpen'", "'OnCompanyOpenCompleted'")
}

/// The order of the slots a company open holds, by the name of the codeunit of each subscriber (dependency apps' too).
fn slots(apps: &[App<'_>]) -> Vec<String> {
    let (l, engine) = program(apps);
    let (order, _) = crate::install::open_order(&l, &engine, |_, _| true, (false, false), true);
    order
        .into_iter()
        .filter_map(|s| match s {
            crate::install::Opens::Subscriber(o, _) => Some(l.program.objects[o].name.clone()),
            _ => None,
        })
        .collect()
}

/// A dependency app's subscriber whose id lies between those of the apps under test: BC's order of it against theirs is not
/// measured, so nothing moves across it (main's order by codeunit id). B (50920) depends on A (50990), which depends on the
/// dependency app D (50950): main runs B, D, A, and A must not run before its own dependency D.
#[test]
fn a_dependency_apps_subscriber_between_the_places_keeps_main_order() {
    let (d, a, b) = (completed(50950, "D"), completed(50990, "A"), completed(50920, "B"));
    let order = slots(&[("A", &[2], &a, true), ("B", &[0], &b, true), ("D", &[], &d, false)]);
    assert_eq!(order, ["B 50920", "D 50950", "A 50990"]);
}

/// The same chain with the dependency app's subscriber outside the places: the apps under test are ordered.
#[test]
fn a_dependency_apps_subscriber_outside_the_places_does_not_stop_the_order() {
    let (d, a, b) = (completed(50999, "D"), completed(50990, "A"), completed(50920, "B"));
    let order = slots(&[("A", &[2], &a, true), ("B", &[0], &b, true), ("D", &[], &d, false)]);
    assert_eq!(order, ["A 50990", "B 50920", "D 50999"]);
}

/// B reads table Seen through a RecordRef and writes the count to SeenToo; A wrote Seen. The reach of B is not known
/// statically, so the pair conflicts and a test that sees what B wrote carries the mark.
#[test]
fn a_step_that_opens_a_recordref_conflicts() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!(
        "{OTHER_LOG} {}",
        step(
            50920,
            "B",
            "R: RecordRef; L: Record SeenToo;",
            "R.Open(50900); L.Id := R.Count(); L.E := 'B'; L.Insert();"
        )
    );
    let (_, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert!(marked(marks));
}

/// B's insert into table Trig raises a subscriber that reads Seen, which A wrote: the reach of B includes its subscribers.
#[test]
fn a_step_whose_subscriber_reads_what_the_other_wrote_conflicts() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!(
        "{OTHER_LOG} {TRIG} {SUB} {}",
        step(50920, "B", "L: Record Trig;", "L.Id := 1; L.Insert();")
    );
    let (_, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert!(marked(marks));
}

/// A sets a SingleInstance codeunit's global; B's table subscriber reads it: the singles of B's subscribers count.
#[test]
fn a_step_whose_subscriber_reaches_the_others_singleinstance_codeunit_conflicts() {
    let a = format!(
        "{LOG} {READER} {SINGLE} {}",
        step(50990, "A", "S: Codeunit Single;", "S.Set(7);")
    );
    let sub_single = "codeunit 50904 TrigSub { [EventSubscriber(ObjectType::Table, Database::Trig, 'OnAfterInsertEvent', '', false, false)] local procedure H() var S: Codeunit Single; begin if S.Get() = 0 then; end; }";
    let b = format!(
        "{TRIG} {sub_single} {}",
        step(50920, "B", "L: Record Trig;", "L.Id := 1; L.Insert();")
    );
    let (_, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert!(marked(marks));
}

/// Two steps that reach one SingleInstance codeunit directly.
#[test]
fn two_steps_that_reach_one_singleinstance_codeunit_conflict() {
    let a = format!(
        "{LOG} {READER} {SINGLE} {}",
        step(50990, "A", "S: Codeunit Single;", "S.Set(7);")
    );
    let b = step(50920, "B", "S: Codeunit Single;", "S.Set(8);");
    let (_, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert!(marked(marks));
}

/// A chain A, B, C whose ids run C, B, A: B keeps its place in the middle but both others cross it. B sets WorkDate, which
/// no table carries, so the pair shares nothing else: every test carries the mark.
#[test]
fn a_crossed_step_that_kept_its_place_and_set_work_date_marks_every_test() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = step(50950, "B", "", "WorkDate(DMY2Date(1, 1, 2030));");
    let c = sub_in(50910, "C", "OnCompanyOpen", "Seen");
    let (_, _, global) = opened_with(&[("A", &[], &a, true), ("B", &[0], &b, true), ("C", &[1], &c, true)]);
    assert!(global.has(Assumption::CompanyOpenOrderAcrossApps));
}

/// The same chain where no step sets such state: no mark of every test.
#[test]
fn a_crossed_step_that_changes_no_such_state_marks_no_test_of_every_test() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = step(50950, "B", "", "");
    let c = sub_in(50910, "C", "OnCompanyOpen", "Seen");
    let (_, _, global) = opened_with(&[("A", &[], &a, true), ("B", &[0], &b, true), ("C", &[1], &c, true)]);
    assert!(!global.has(Assumption::CompanyOpenOrderAcrossApps));
}

/// A step that binds a manual subscriber and moved: a read of the manual event bindings carries the mark.
#[test]
fn a_crossed_step_that_binds_a_manual_subscriber_marks_the_bindings_read() {
    // The binding outlives the step: a SingleInstance codeunit holds the bound instance.
    let manual = "codeunit 50906 Pub { [IntegrationEvent(false, false)] procedure Raise() begin end; } codeunit 50907 ManualSub { EventSubscriberInstance = Manual; [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'Raise', '', false, false)] local procedure R() begin end; } codeunit 50908 Holder { SingleInstance = true; var M: Codeunit ManualSub; procedure Bind() begin BindSubscription(M); end; }";
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!("{manual} {}", step(50920, "B", "H: Codeunit Holder;", "H.Bind();"));
    let (_, wrote, _) = opened_with(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert!(wrote.company_open_bindings.has(Assumption::CompanyOpenOrderAcrossApps));
}

/// A filter in filter group 1 that a crossed step sets applies to every access to its table: the table of the filter is one
/// the order mark follows, though the step changed no row of it (the steps conflict on a SingleInstance codeunit).
#[test]
fn a_filter_group_1_a_crossed_step_sets_marks_the_tests_that_read_its_table() {
    let a = format!("{SINGLE} {}", step(50990, "A", "S: Codeunit Single;", "S.Set(7);"));
    let b = format!(
        "{OTHER_LOG} {}",
        step(
            50920,
            "B",
            "L: Record SeenToo; S: Codeunit Single;",
            "S.Set(8); L.FilterGroup(1); L.SetRange(Id, 5);"
        )
    );
    let apps: [App; 2] = [("A", &[], &a, true), ("B", &[0], &b, true)];
    let (_, wrote, _) = opened_with(&apps);
    let other = program(&apps)
        .0
        .program
        .objects
        .iter()
        .position(|o| o.name == "SeenToo")
        .unwrap() as u32;
    let held = wrote.company_open_order.expect("the steps conflict");
    assert!(held.tables.contains(&other));
}

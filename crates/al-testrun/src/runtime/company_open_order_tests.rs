//! The order of the Company Triggers subscribers of apps under test in the test session's company open
//! (`open_order_apps.rs`). The corpus pins that an app's subscribers run after those of the apps it depends on
//! (corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence); these tests pin its edges: which subscribers the
//! dependencies order and which keep the order by codeunit id.
use super::*;
use al_builtins::assumptions::{Assumption, HitBits};
use al_sema::workspace::{AppKind, AppSource};

/// One app of a program: its name, the apps (by index) it depends on, its source and whether it is an app under test.
pub(super) type App<'a> = (&'a str, &'a [usize], &'a str, bool);

const LOG: &str =
    "table 50900 Seen { fields { field(1; Id; Integer) { } field(2; E; Text[30]) { } } keys { key(PK; Id) { } } }";
const READER: &str = "codeunit 50905 Empty { trigger OnRun() begin end; } codeunit 50902 Reader { procedure Take(): Text var S: Record Seen; T: Text; begin if S.FindSet() then repeat T += S.E + ';'; until S.Next() = 0; exit(T); end; }";

fn sub(id: u32, name: &str, event: &str) -> String {
    format!(
        "codeunit {id} \"{name} {id}\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", '{event}', '', false, false)] local procedure S() var L: Record Seen; begin L.Id := L.Count() + 1; L.E := '{name}'; L.Insert(); end; }}"
    )
}

/// The program of `apps`, lowered, with an engine whose emit version is known.
pub(super) fn program(apps: &[App<'_>]) -> (al_sema::lower::Lowered, std::sync::Arc<Engine>) {
    // The app ids ascend with the index.
    let ids: Vec<String> = (0..apps.len()).map(|i| format!("app{i}")).collect();
    program_with_ids(&ids, apps)
}

/// [`program`] with the app id of each app.
pub(super) fn program_with_ids(ids: &[String], apps: &[App<'_>]) -> (al_sema::lower::Lowered, std::sync::Arc<Engine>) {
    let sources = (apps.iter().enumerate())
        .map(|(i, (name, deps, src, _))| AppSource {
            id: ids[i].clone(),
            name: name.to_string(),
            dependencies: deps.iter().map(|&d| ids[d].clone()).collect(),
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

/// What the subscribers wrote to the log when the test session opened the company.
fn opened(apps: &[App<'_>]) -> String {
    try_opened(apps).expect("the step runs")
}

/// The company of the test session opened with `apps`: the program, the session and what the open wrote.
fn open(apps: &[App<'_>]) -> Result<(al_sema::lower::Lowered, Session, crate::install::CompanyOpenWrites), String> {
    let (l, engine) = program(apps);
    let mut session = Session::new(engine);
    // As a test codeunit under Disabled isolation enters it (`enter_test_codeunit`): StartSession starts a session there.
    session.in_test_codeunit = true;
    session.hub_disabled = true;
    let wrote = crate::install::test_session_company_open(&l, &mut session, true, &[], Default::default())
        .map_err(|not| not.why)?;
    Ok((l, session, wrote))
}

/// The tables whose readers carry a mark of the open, and whether `company-open-app-order` is the mark (`Followed::finish`).
fn marked_tables(apps: &[App<'_>]) -> (Vec<String>, bool) {
    let (l, _, wrote) = open(apps).expect("the step runs");
    wrote.company_open_marks.map_or((Vec::new(), false), |held| {
        let only = held.marks == HitBits::EMPTY.with(Assumption::CompanyOpenAppOrder);
        let name = |table: u32| l.program.objects[table as usize].name.clone();
        (held.tables.into_iter().map(name).collect(), only)
    })
}

/// [`opened`], or why the company did not open.
fn try_opened(apps: &[App<'_>]) -> Result<String, String> {
    let (l, mut session, _) = open(apps)?;
    let reader = (l.program.objects.iter())
        .position(|o| o.name == "Reader")
        .expect("a Reader");
    let inst = session.instance(reader);
    match session.call(reader, 0, inst, Vec::new()) {
        Ok((al_builtins::value::Value::Text(t), _)) => Ok(t.to_string()),
        other => panic!("{other:?}"),
    }
}

/// Apps A <- B <- C under test, the subscriber codeunit ids falling along the chain: dependency order, the apps' subscribers
/// of one app in codeunit id order.
#[test]
fn a_chain_of_apps_under_test_runs_app_by_app_in_dependency_order() {
    let a = format!(
        "{LOG} {READER} {} {}",
        sub(50991, "A2", "OnCompanyOpen"),
        sub(50990, "A1", "OnCompanyOpen")
    );
    let b = sub(50950, "B", "OnCompanyOpen");
    let c = sub(50920, "C", "OnCompanyOpen");
    let apps: [App<'_>; 3] = [("A", &[], &a, true), ("B", &[0], &b, true), ("C", &[1], &c, true)];
    assert_eq!(opened(&apps), "A1;A2;B;C;");
    // The order does not rest on `company-open-app-order`: no test that reads the log is marked.
    assert_eq!(marked_tables(&apps), (vec![], false));
}

/// A chain through a middle app that holds no subscriber is still a chain (the apps compared are the apps with subscribers).
#[test]
fn a_chain_through_an_app_without_subscribers_is_a_chain() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let c = sub(50920, "C", "OnCompanyOpen");
    let log = opened(&[("A", &[], &a, true), ("B", &[0], "", true), ("C", &[1], &c, true)]);
    assert_eq!(log, "A;C;");
}

/// OnCompanyOpenCompleted follows the same order as OnCompanyOpen.
#[test]
fn the_completed_event_runs_in_the_same_order() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpenCompleted"));
    let b = sub(50920, "B", "OnCompanyOpenCompleted");
    let log = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;B;");
}

/// Where the codeunit ids already fall along the dependencies, the order is the same.
#[test]
fn a_chain_in_dependency_order_already_moves_nothing() {
    let a = format!("{LOG} {READER} {}", sub(50910, "A", "OnCompanyOpen"));
    let b = sub(50920, "B", "OnCompanyOpen");
    let log = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;B;");
}

/// Apps without a relation run by app id, and an app both depend on runs before them (corpus-pr2935:"LT CO App Order Tests"):
/// the apps of corpus-pr2655:"LT COS Tests", where XApp A runs before XApps B and D, which do not depend on one another.
#[test]
fn an_unrelated_pair_of_apps_does_not_stop_the_order_of_the_related_ones() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = sub(50950, "B", "OnCompanyOpen");
    let d = sub(50920, "D", "OnCompanyOpen");
    let m = sub(50910, "M", "OnCompanyOpen");
    let apps: [App<'_>; 4] = [
        ("A", &[], &a, true),
        ("B", &[0], &b, true),
        ("D", &[0], &d, true),
        ("M", &[1], &m, true),
    ];
    assert_eq!(opened(&apps), "A;B;D;M;");
    // The apps are no chain, so the order rests on `company-open-app-order`: a test that reads the log is marked.
    assert_eq!(marked_tables(&apps), (vec!["Seen".to_string()], true));
}

/// Apps without any relation run by app id, the subscribers of one app together, in codeunit id order.
#[test]
fn apps_that_do_not_depend_on_one_another_run_by_app_id() {
    let a = format!("{} {}", completed(50990, "A2"), completed(50930, "A1"));
    let (b, c) = (completed(50950, "B"), completed(50920, "C"));
    let apps: [App<'_>; 3] = [("A", &[], &a, true), ("B", &[], &b, true), ("C", &[], &c, true)];
    assert_eq!(slots(&apps), ["A1 50930", "A2 50990", "B 50950", "C 50920"]);
    assert_eq!(assumed(&apps), [true; 4]);
}

/// Apps whose ids ascend as their codeunit ids do: the order by codeunit id, no mark.
#[test]
fn apps_whose_ids_ascend_with_their_codeunit_ids_move_nothing() {
    let (a, b) = (completed(50920, "A"), completed(50950, "B"));
    let apps: [App<'_>; 2] = [("A", &[], &a, true), ("B", &[], &b, true)];
    assert_eq!(slots(&apps), ["A 50920", "B 50950"]);
    assert_eq!(assumed(&apps), [false; 2]);
}

/// The apps of the measurement behind corpus-pr2935:"LT CO App Order Tests" (tag, the first characters of its app id,
/// subscriber codeunit ids, dependencies): the names of its subscribers in the test session's order, which is the order of a
/// started session too (corpus-pr2935:"LT CO App Order Ses Tests"/StartedSessionRunsTheSameOrder). BC 27.5, 28.5 and 29.0 gave
/// the orders the tests below assert, in both sessions. Microsoft's subscriber (SYS) is raised by its events there, not here.
fn measured(tags: &[&str]) -> String {
    type Measured = (
        &'static str,
        &'static str,
        &'static [(u32, &'static str)],
        &'static [&'static str],
    );
    const APPS: &[Measured] = &[
        ("SYS", al_ir::SYSTEM_APPLICATION_APP_ID, &[(50999, "SYS")], &[]),
        ("F", "00000001", &[(50131, "F")], &[]),
        ("H2", "c2000000", &[(50122, "H2")], &[]),
        ("H1", "c8000000", &[(50121, "H1")], &[]),
        ("G", "02000000", &[(50123, "G")], &["H1", "H2"]),
        ("E0", "05000000", &[(50132, "E0")], &[]),
        ("Q", "10000000", &[(50103, "Qa"), (50100, "Qz")], &[]),
        ("R", "20000000", &[(50102, "R")], &[]),
        ("P", "30000000", &[(50101, "P")], &[]),
        ("D1", "a1000000", &[(50116, "D1")], &[]),
        ("A", "a5000000", &[(50111, "A")], &[]),
        ("B", "a7000000", &[(50112, "B")], &["A"]),
        ("C", "a3000000", &[(50113, "C")], &["B"]),
        ("D3", "a4000000", &[(50115, "D3")], &[]),
        ("D2", "a9000000", &[(50114, "D2")], &[]),
        // Apps without a subscriber: M1, N1, N2, N4 and the test app T.
        ("M1", "01000000", &[], &["Z1"]),
        ("Z1", "09000000", &[(50124, "Z1")], &[]),
        ("B1", "05500000", &[(50125, "B1")], &[]),
        ("N1", "01200000", &[], &["N2"]),
        ("N2", "07000000", &[], &["Z3"]),
        ("Z3", "09500000", &[(50126, "Z3")], &[]),
        ("A4", "01500000", &[(50127, "A4")], &["N4"]),
        ("N4", "03000000", &[], &["Z4"]),
        ("Z4", "0a000000", &[(50128, "Z4")], &[]),
        ("X", "b0000000", &[(50129, "X")], &[]),
        ("Y", "d0000000", &[(50130, "Y")], &[]),
        ("U", "c0000000", &[(50133, "U")], &[]),
        ("T", "80000000", &[], &["X", "Y"]),
    ];
    let apps: Vec<_> = APPS.iter().filter(|a| tags.contains(&a.0)).collect();
    let ids: Vec<String> = apps.iter().map(|a| a.1.to_string()).collect();
    let sources: Vec<String> = (apps.iter())
        .map(|a| a.2.iter().map(|&(id, name)| completed(id, name)).collect())
        .collect();
    let deps: Vec<Vec<usize>> = (apps.iter())
        .map(|a| {
            (a.3.iter())
                .map(|d| apps.iter().position(|x| x.0 == *d).expect("a listed dependency"))
                .collect()
        })
        .collect();
    let sources: Vec<App<'_>> = (apps.iter().enumerate())
        .map(|(i, a)| (a.0, &deps[i][..], &sources[i][..], a.0 != "SYS"))
        .collect();
    let (lowered, engine) = program_with_ids(&ids, &sources);
    let started: Vec<String> = (crate::started_open::plan(&lowered, &engine.events).iter())
        .map(|step| match step {
            al_vm::started_open::OpenStep::Completed(o, _) => tag(&lowered.program.objects[*o].name),
            other => panic!("{other:?}"),
        })
        .collect();
    let names: Vec<String> = subscriber_names((lowered, engine)).iter().map(|n| tag(n)).collect();
    let raised: Vec<&String> = names.iter().filter(|n| *n != "SYS").collect();
    assert_eq!(started.iter().collect::<Vec<_>>(), raised, "the started session");
    names.join(";")
}

fn tag(name: &str) -> String {
    name.split(' ').next().unwrap_or_default().to_string()
}

#[test]
fn microsofts_subscriber_runs_before_an_app_with_a_lower_id() {
    assert_eq!(measured(&["F", "SYS"]), "SYS;F");
}

#[test]
fn unrelated_apps_run_by_app_id() {
    assert_eq!(measured(&["P", "R", "F"]), "F;R;P");
}

/// C (a3) depends on B (a7), which depends on A (a5): the three run where C's id puts them.
#[test]
fn a_chain_runs_where_the_id_of_its_last_app_puts_it() {
    assert_eq!(measured(&["D2", "A", "B", "C", "D3", "D1"]), "D1;A;B;C;D3;D2");
}

/// G declares H1 (c8) before H2 (c2).
#[test]
fn the_dependencies_of_an_app_run_by_app_id_not_as_declared() {
    assert_eq!(measured(&["H1", "H2", "G"]), "H2;H1;G");
}

#[test]
fn the_codeunits_of_one_app_run_by_codeunit_id() {
    assert_eq!(measured(&["Q"]), "Qz;Qa");
}

#[test]
fn the_apps_of_the_measurement_run_in_the_measured_order() {
    let all = [
        "SYS", "F", "H2", "H1", "G", "E0", "Q", "R", "P", "D1", "A", "B", "C", "D3", "D2",
    ];
    assert_eq!(measured(&all), "SYS;F;H2;H1;G;E0;Qz;Qa;R;P;D1;A;B;C;D3;D2");
}

/// M1 (01) has no subscriber and depends on Z1 (09): Z1 runs at M1's place, before B1 (05).
#[test]
fn an_app_without_a_subscriber_brings_its_dependency_forward() {
    assert_eq!(measured(&["B1", "Z1"]), "B1;Z1");
    assert_eq!(measured(&["M1", "B1", "Z1"]), "Z1;B1");
}

/// N1 (01) and N2 (07) have no subscriber, N1 depends on N2 and N2 on Z3 (09): Z3 runs at N1's place. N4, between A4 and Z4,
/// has none either.
#[test]
fn a_chain_of_apps_without_subscribers_brings_the_last_one_forward() {
    assert_eq!(measured(&["N1", "N2", "Z3", "B1"]), "Z3;B1");
    assert_eq!(measured(&["A4", "N4", "Z4", "B1"]), "Z4;A4;B1");
}

/// The test app T (80) has no subscriber and depends on X (b0) and Y (d0): both run before U (c0).
#[test]
fn a_test_app_without_a_subscriber_brings_its_dependencies_forward() {
    assert_eq!(measured(&["U", "X", "Y"]), "X;U;Y");
    assert_eq!(measured(&["U", "T", "X", "Y"]), "X;Y;U");
}

/// The OnCompanyOpen subscribers of a dependency app do not run in the test session's company open (`install.rs`), and the
/// apps under test keep the order of their dependencies.
#[test]
fn a_dependency_apps_open_subscriber_does_not_run_in_the_test_session() {
    let a = format!("{LOG} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!("{READER} {}", sub(50950, "B", "OnCompanyOpen"));
    let c = sub(50920, "C", "OnCompanyOpen");
    let log = opened(&[("A", &[], &a, false), ("B", &[0], &b, true), ("C", &[1], &c, true)]);
    assert_eq!(log, "B;C;");
}

/// One app under test: the order by codeunit id.
#[test]
fn one_app_runs_in_codeunit_id_order() {
    let a = format!(
        "{LOG} {READER} {} {}",
        sub(50991, "A2", "OnCompanyOpen"),
        sub(50990, "A1", "OnCompanyOpen")
    );
    let log = opened(&[("A", &[], &a, true)]);
    assert_eq!(log, "A1;A2;");
}

/// A subscriber `id` that runs `body` with the locals `vars`, at OnCompanyOpen.
fn step(id: u32, name: &str, vars: &str, body: &str) -> String {
    format!(
        "codeunit {id} \"{name} {id}\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)] local procedure S() var {vars} begin {body} end; }}"
    )
}

/// A subscriber `id` of OnCompanyOpenCompleted that does nothing.
fn completed(id: u32, name: &str) -> String {
    step(id, name, "", "").replace("'OnCompanyOpen'", "'OnCompanyOpenCompleted'")
}

/// Per step of a company open, dependency apps' subscribers included: whether its place rests on `company-open-app-order`.
fn assumed(apps: &[App<'_>]) -> Vec<bool> {
    let (l, engine) = program(apps);
    let order = crate::install::open_order(&l, &engine.events, |_, _| true, (false, false), true);
    (0..order.steps.len())
        .map(|step| order.marks(step).has(Assumption::CompanyOpenAppOrder))
        .collect()
}

/// The order of the slots a company open holds, by the name of the codeunit of each subscriber (dependency apps' too).
fn slots(apps: &[App<'_>]) -> Vec<String> {
    subscriber_names(program(apps))
}

fn subscriber_names((l, engine): (al_sema::lower::Lowered, std::sync::Arc<Engine>)) -> Vec<String> {
    let order = crate::install::open_order(&l, &engine.events, |_, _| true, (false, false), true);
    (order.steps)
        .into_iter()
        .filter_map(|s| match s {
            crate::install::Opens::Subscriber(o, _) => Some(l.program.objects[o].name.clone()),
            _ => None,
        })
        .collect()
}

/// A dependency app is ordered like an app under test: B (50920) depends on A (50990), which depends on the dependency app D,
/// wherever D's codeunit id lies (corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence: a chain of apps, and BC has
/// no notion of an app under test).
#[test]
fn a_dependency_apps_subscriber_runs_before_the_apps_that_depend_on_it() {
    for id in [50950, 50999] {
        let (d, a, b) = (completed(id, "D"), completed(50990, "A"), completed(50920, "B"));
        let apps: [App<'_>; 3] = [("A", &[2], &a, true), ("B", &[0], &b, true), ("D", &[], &d, false)];
        assert_eq!(slots(&apps), [format!("D {id}"), "A 50990".into(), "B 50920".into()]);
        // D's subscriber leaves its place by codeunit id.
        assert_eq!(assumed(&apps), [true; 3], "{id}");
    }
}

/// A dependency app's subscriber that keeps its place before the chain of the apps under test marks nothing: main's order.
#[test]
fn a_dependency_apps_subscriber_before_the_chain_leaves_it_unmarked() {
    let (d, a, b) = (completed(50910, "D"), completed(50990, "A"), completed(50920, "B"));
    let apps: [App<'_>; 3] = [("A", &[2], &a, true), ("B", &[0], &b, true), ("D", &[], &d, false)];
    assert_eq!(slots(&apps), ["D 50910", "A 50990", "B 50920"]);
    assert_eq!(assumed(&apps), [false; 3]);
}

/// A chain with an unrelated dependency app whose codeunit id lies inside the chain's: it runs after the chain (its app id
/// sorts last), marked.
#[test]
fn an_unrelated_dependency_apps_subscriber_moves_behind_the_chain() {
    let (a, b, c) = (completed(50920, "A"), completed(50910, "B"), completed(50940, "C"));
    let d = completed(50930, "D");
    let apps: [App<'_>; 4] = [
        ("A", &[], &a, true),
        ("B", &[0], &b, true),
        ("C", &[1], &c, true),
        ("D", &[], &d, false),
    ];
    assert_eq!(slots(&apps), ["A 50920", "B 50910", "C 50940", "D 50930"]);
    assert_eq!(assumed(&apps), [true; 4]);
}

/// The steps before the first one that leaves its place by codeunit id carry no mark, those of the event before included.
#[test]
fn only_the_steps_from_the_first_moved_one_on_rest_on_the_order_of_the_apps() {
    let a = format!("{} {}", step(50991, "O", "", ""), completed(50990, "A"));
    let (b, x) = (completed(50920, "B"), completed(50910, "X"));
    let apps: [App<'_>; 3] = [("A", &[], &a, true), ("B", &[0], &b, true), ("X", &[], &x, true)];
    assert_eq!(slots(&apps), ["O 50991", "A 50990", "B 50920", "X 50910"]);
    assert_eq!(assumed(&apps), [false, true, true, true]);
}

/// What App B's subscriber of `event` reads after App A, which runs first, wrote a committed row and then did `act` in
/// its own subscriber of `first`. B records `answer`, an expression of its variables; `call` runs before it.
fn after(first: &str, act: &str, event: &str, (vars, call, answer): (&str, &str, &str)) -> String {
    let a = step(
        50990,
        "A",
        "L: Record Seen;",
        &format!("L.Id := 1; L.E := 'A'; L.Insert(); Commit(); {act}"),
    )
    .replace("'OnCompanyOpen'", &format!("'{first}'"));
    let b = step(
        50910,
        "B",
        &format!("R: Record Seen; {vars}"),
        &format!("{call} R.Id := 10; R.E := {answer}; R.Insert();"),
    )
    .replace("'OnCompanyOpen'", &format!("'{event}'"));
    let all = opened(&[
        ("A", &[], &format!("{LOG} {READER} {PORT} {a}"), true),
        ("B", &[0], &b, true),
    ]);
    all.rsplit_terminator(';').next().unwrap_or("").to_string()
}

const PORT: &str = "xmlport 50900 P { Direction = Import; schema { textelement(Root) { tableelement(T; Imp) { MinOccurs = Zero; fieldelement(K; T.K) { } } } } } table 50901 Imp { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { } } } table 50903 Src { fields { field(1; K; Integer) { } field(2; B; Blob) { } } keys { key(PK; K) { } } }";
const INSERT: &str = "L.Id := 2; L.Insert();";
const LOCK: &str = "L.LockTable();";
const IN_WRITE: (&str, &str, &str) = ("", "", "Format(Database.IsInWriteTransaction(), 0, 9)");
const MIN_ROW: (&str, &str, &str) = ("", "", "Format(Database.MinimumActiveRowVersion() > 0, 0, 9)");
const TX_TYPE: (&str, &str, &str) = (
    "",
    "CurrentTransactionType(TransactionType::UpdateNoLocks);",
    "Format(CurrentTransactionType)",
);
const XML: (&str, &str, &str) = (
    "S: Record Src temporary; I: InStream; O: OutStream; Ok: Boolean;",
    "S.B.CreateOutStream(O, TextEncoding::UTF8); O.WriteText('<?xml version=\"1.0\" encoding=\"UTF-8\"?><Root></Root>'); S.B.CreateInStream(I, TextEncoding::UTF8); Ok := Xmlport.Import(50900, I);",
    "CopyStr(Format(Ok, 0, 9) + ' ' + GetLastErrorCode(), 1, 30)",
);

/// The cells of corpus-pr2655:"LT COS Tests": the OnCompanyOpen subscribers share one transaction.
#[test]
fn an_on_company_open_subscriber_meets_the_pending_transaction_of_the_one_before() {
    let ev = "OnCompanyOpen";
    assert_eq!(after(ev, INSERT, ev, IN_WRITE), "true");
    for act in [INSERT, LOCK] {
        assert_eq!(after(ev, act, ev, MIN_ROW), "true", "{act}");
        assert_eq!(after(ev, act, ev, TX_TYPE), "UpdateNoLocks", "{act}");
        assert_eq!(after(ev, act, ev, XML), "false DB:Ok", "{act}");
    }
}

/// The same cells: every OnCompanyOpenCompleted subscriber starts with no write transaction, what was pending committed.
#[test]
fn an_on_company_open_completed_subscriber_starts_with_no_pending_transaction() {
    let ev = "OnCompanyOpenCompleted";
    for first in ["OnCompanyOpen", ev] {
        for act in [INSERT, LOCK] {
            assert_eq!(after(first, act, ev, IN_WRITE), "false", "{first} {act}");
            assert_eq!(after(first, act, ev, MIN_ROW), "true", "{first} {act}");
            assert_eq!(after(first, act, ev, TX_TYPE), "UpdateNoLocks", "{first} {act}");
            assert_eq!(after(first, act, ev, XML), "true ", "{first} {act}");
        }
    }
}

/// What App B reads of a set to `ty` after App A, which runs first, committed a row and then did `act`.
fn set_after(act: &str, ty: &str) -> String {
    let a = step(
        50990,
        "A",
        "L: Record Seen; Ref: RecordRef;",
        &format!("L.Id := 1; L.E := 'A'; L.Insert(); Commit(); {act}"),
    );
    let b = format!(
        "codeunit 50910 \"B\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)] local procedure S() var R: Record Seen; begin R.Id := 10; if TrySet() then R.E := 'set ' + Format(CurrentTransactionType) else R.E := CopyStr(GetLastErrorCode(), 1, 26); R.Insert(); end; [TryFunction] local procedure TrySet() begin CurrentTransactionType(TransactionType::{ty}); end; }}"
    );
    let all = opened(&[("A", &[], &format!("{LOG} {READER} {a}"), true), ("B", &[0], &b, true)]);
    all.rsplit_terminator(';').next().unwrap_or("").to_string()
}

/// The same transaction: after App A's lock or write, B's set of another type raises or has no effect, as after a write
/// (corpus-pr2655:"LT COS Tests").
#[test]
fn a_set_of_another_type_after_a_dependency_apps_lock_or_write_is_as_after_a_write() {
    let cells = [
        ("Update", "DB:CannotChangeTransaction"),
        ("Snapshot", "DB:CannotChangeTransaction"),
        ("Browse", "set UpdateNoLocks"),
        ("Report", "set UpdateNoLocks"),
    ];
    let acts = [
        LOCK,
        INSERT,
        "L.ReadIsolation := IsolationLevel::UpdLock; if L.FindSet() then;",
        "L.ReadIsolation := IsolationLevel::RepeatableRead; if L.FindSet() then;",
        "Ref.Open(Database::Seen); Ref.LockTable();",
        "Ref.Open(Database::Seen); Ref.ReadIsolation := IsolationLevel::UpdLock; if Ref.FindSet() then;",
    ];
    for (ty, answer) in cells {
        for act in acts {
            assert_eq!(set_after(act, ty), answer, "{ty} {act}");
        }
    }
}

/// A read of App A that starts no transaction leaves nothing that stops B's set: it takes effect. A Find('-') and a
/// FindSet that return a row start it: the set is as after a write (corpus-pr2655:"LT COS Tests").
#[test]
fn a_set_of_another_type_after_a_dependency_apps_read_depends_on_the_read() {
    let starts_nothing = [
        "if L.FindFirst() then;",
        "if L.Get(1) then;",
        "if L.IsEmpty() then;",
        "if L.Count() = 0 then;",
        "L.SetRange(Id, 7); if L.FindSet() then;",
        "Ref.Open(Database::Seen); if Ref.FindLast() then;",
    ];
    let starts = [
        "if L.FindSet() then;",
        "if L.Find('-') then;",
        "Ref.Open(Database::Seen); if Ref.FindSet() then;",
        "Ref.Open(Database::Seen); if Ref.Find('-') then;",
    ];
    let started = [
        ("Update", "DB:CannotChangeTransaction"),
        ("Snapshot", "DB:CannotChangeTransaction"),
        ("Browse", "set UpdateNoLocks"),
        ("Report", "set UpdateNoLocks"),
    ];
    for (ty, answer) in started {
        for act in starts_nothing {
            assert_eq!(set_after(act, ty), format!("set {ty}"), "{act}");
        }
        for act in starts {
            assert_eq!(set_after(act, ty), answer, "{ty} {act}");
        }
    }
}

/// A locking ReadIsolation on a temporary record starts nothing: B's set takes effect (corpus-pr2655:"LT COS Tests").
#[test]
fn a_set_after_a_locking_isolation_on_a_temporary_record_takes_effect() {
    let a = step(
        50990,
        "A",
        "T: Record Seen temporary;",
        "T.ReadIsolation := IsolationLevel::UpdLock; if T.FindSet() then;",
    );
    let b = step(
        50910,
        "B",
        "R: Record Seen;",
        "CurrentTransactionType(TransactionType::Update); R.Id := 10; R.E := Format(CurrentTransactionType) + Format(Database.IsInWriteTransaction(), 0, 9); R.Insert();",
    );
    let all = opened(&[("A", &[], &format!("{LOG} {READER} {a}"), true), ("B", &[0], &b, true)]);
    assert_eq!(all.rsplit_terminator(';').next(), Some("Updatefalse"));
}

/// Every OnCompanyOpenCompleted subscriber starts at UpdateNoLocks with nothing started, whatever the one before set
/// and read, and each of its sets takes effect (corpus-pr2655:"LT COS Tests").
#[test]
fn a_completed_subscriber_starts_at_update_no_locks_with_nothing_started() {
    let at_completed = |s: String| s.replace("'OnCompanyOpen'", "'OnCompanyOpenCompleted'");
    let a = at_completed(step(
        50990,
        "A",
        "L: Record Seen;",
        "L.Id := 1; L.E := 'A'; L.Insert(); Commit(); CurrentTransactionType(TransactionType::Browse); if L.FindSet() then;",
    ));
    let b = at_completed(step(
        50910,
        "B",
        "R: Record Seen; T: Text;",
        "T := Format(CurrentTransactionType = TransactionType::UpdateNoLocks, 0, 9); CurrentTransactionType(TransactionType::Report); T += Format(CurrentTransactionType); CurrentTransactionType(TransactionType::UpdateNoLocks); R.Id := 10; R.E := T + Format(CurrentTransactionType = TransactionType::UpdateNoLocks, 0, 9); R.Insert();",
    ));
    let all = opened(&[("A", &[], &format!("{LOG} {READER} {a}"), true), ("B", &[0], &b, true)]);
    assert_eq!(all.rsplit_terminator(';').next(), Some("trueReporttrue"));
}

const ISOLATION_LOCKS: [&str; 4] = [
    "L.ReadIsolation := IsolationLevel::UpdLock; if L.FindSet() then;",
    "L.ReadIsolation := IsolationLevel::RepeatableRead; if L.FindSet() then;",
    "Ref.Open(Database::Seen); Ref.LockTable();",
    "Ref.Open(Database::Seen); Ref.ReadIsolation := IsolationLevel::UpdLock; if Ref.FindSet() then;",
];

/// What App B reads of `call` after App A, which runs first, committed a row and then did `act`.
fn after_lock(act: &str, event: &str, call: (&str, &str, &str)) -> String {
    let a = step(
        50990,
        "A",
        "L: Record Seen; Ref: RecordRef;",
        &format!("L.Id := 1; L.E := 'A'; L.Insert(); Commit(); {act}"),
    )
    .replace("'OnCompanyOpen'", &format!("'{event}'"));
    let (vars, body, answer) = call;
    let b = format!(
        "codeunit 50910 \"B\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", '{event}', '', false, false)] local procedure S() var R: Record Seen; {vars} begin R.Id := 10; {body} R.E := {answer}; R.Insert(); end; [TryFunction] local procedure TryRun() begin if Codeunit.Run(50905) then; end; }}"
    );
    let all = opened(&[
        ("A", &[], &format!("{LOG} {READER} {PORT} {a}"), true),
        ("B", &[0], &b, true),
    ]);
    all.rsplit_terminator(';').next().unwrap_or("").to_string()
}

const RUN: (&str, &str, &str) = ("Ran: Boolean;", "Ran := TryRun();", "Format(Ran, 0, 9)");
const SESSION: (&str, &str, &str) = (
    "Id: Integer; Ok: Boolean;",
    "Ok := StartSession(Id, 50905);",
    "Format(Ok, 0, 9)",
);

/// Every locking read and RecordRef lock of App A leaves B the transaction of a LockTable (corpus-pr2655:"LT COS Tests").
#[test]
fn an_on_company_open_subscriber_meets_every_kind_of_lock() {
    let ev = "OnCompanyOpen";
    for act in ISOLATION_LOCKS {
        assert_eq!(after_lock(act, ev, IN_WRITE), "true", "{act}");
        assert_eq!(after_lock(act, ev, MIN_ROW), "true", "{act}");
        assert_eq!(after_lock(act, ev, TX_TYPE), "UpdateNoLocks", "{act}");
        assert_eq!(after_lock(act, ev, RUN), "false", "{act}");
        assert_eq!(after_lock(act, ev, XML), "false DB:Ok", "{act}");
    }
}

/// The same locks are gone for an OnCompanyOpenCompleted subscriber (corpus-pr2655:"LT COS Tests").
#[test]
fn an_on_company_open_completed_subscriber_meets_no_lock() {
    let ev = "OnCompanyOpenCompleted";
    for act in ISOLATION_LOCKS {
        assert_eq!(after_lock(act, ev, IN_WRITE), "false", "{act}");
        assert_eq!(after_lock(act, ev, MIN_ROW), "true", "{act}");
        assert_eq!(after_lock(act, ev, RUN), "true", "{act}");
        assert_eq!(after_lock(act, ev, XML), "true ", "{act}");
        assert_eq!(after_lock(act, ev, SESSION), "true", "{act}");
    }
}

/// The log after subscriber A of `event` wrote a row, committed, wrote a second row and raised, and B of the same event ran.
fn after_error(event: &str) -> Result<String, String> {
    let a = step(
        50990,
        "A",
        "L: Record Seen;",
        "L.Id := 1; L.E := 'A1'; L.Insert(); Commit(); L.Id := 2; L.E := 'A2'; L.Insert(); Error('boom');",
    )
    .replace("'OnCompanyOpen'", &format!("'{event}'"));
    let b = step(50910, "B", "R: Record Seen;", "R.Id := 10; R.E := 'B ' + GetLastErrorText() + ' ' + Format(Database.IsInWriteTransaction(), 0, 9); R.Insert();")
        .replace("'OnCompanyOpen'", &format!("'{event}'"));
    try_opened(&[("A", &[], &format!("{LOG} {READER} {a}"), true), ("B", &[0], &b, true)])
}

/// An error of a subscriber ends the company open of the test session, also one of OnCompanyOpenCompleted: the codeunit is not run.
/// The cells that swallow it run in started sessions (corpus-pr2655:"LT COS Tests"/CompanyOpenCompleted_SubscriberError).
#[test]
fn an_error_in_a_subscriber_ends_the_company_open_of_the_test_session() {
    for event in ["OnCompanyOpen", "OnCompanyOpenCompleted"] {
        let why = after_error(event).expect_err("the company does not open");
        assert!(
            why.ends_with("failed before the first test (behaviour not pinned): boom"),
            "{event}: {why}"
        );
    }
}

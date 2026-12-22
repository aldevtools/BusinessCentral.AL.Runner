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

/// [`opened_with`]: the log and the marks every test carries.
fn opened(apps: &[App<'_>]) -> (String, al_builtins::assumptions::HitBits) {
    let (text, _, global) = opened_with(apps);
    (text, global)
}

/// Every test carries the mark of the order.
fn marked(marks: al_builtins::assumptions::HitBits) -> bool {
    marks.has(Assumption::CompanyOpenOrderAcrossApps)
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

/// MED 1 of review round 3. Two crossed steps that each insert into a table of their own share no table, but both draw from
/// the one row version counter: the order of the two `SystemRowVersion` values is the other one than by codeunit id, and a
/// test that compares them across the two tables sees it. Every test carries the mark.
#[test]
fn two_crossed_steps_that_both_write_rows_mark_every_test() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!("{OTHER_LOG} {}", sub_in(50920, "B", "OnCompanyOpen", "SeenToo"));
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;");
    assert!(marked(marks));
}

/// A crossed step that reads the last used row version while the other writes a row: the value it reads is the other one
/// than by codeunit id.
#[test]
fn a_crossed_step_that_reads_the_last_used_row_version_meets_one_that_writes() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = step(50920, "B", "V: BigInteger;", "V := Database.LastUsedRowVersion();");
    assert!(marked(opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]).1));
}

/// Steps that share nothing (one writes a table of its own, the other reads its own table and writes nothing; no
/// SingleInstance codeunit between them) run in dependency order too, but the two orders leave the same: no mark.
#[test]
fn steps_that_share_nothing_carry_no_mark() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!(
        "{OTHER_LOG} {}",
        step(50920, "B", "U: Record SeenToo;", "if U.IsEmpty() then;")
    );
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;");
    assert!(!marked(marks));
}

/// HIGH 1 of review round 3. A (the lower app, the higher codeunit id) inserts into Seen. B inserts into Flag only when Seen
/// is empty. By codeunit id B runs first and Flag holds a row; in dependency order A runs first and Flag stays empty. No
/// step of the order that ran wrote Flag, so no recorded set names it: a test that reads only Flag must carry the mark.
#[test]
fn a_write_only_the_other_order_makes_marks_every_test() {
    let flag = "table 50915 Flag { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }";
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!(
        "{flag} {}",
        step(
            50920,
            "B",
            "S: Record Seen; F: Record Flag;",
            "if S.IsEmpty() then begin F.Id := 1; F.Insert(); end;"
        )
    );
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "A;");
    assert!(marked(marks));
}

/// HIGH 2 of review round 3. A binds a manual subscriber that stays bound (a SingleInstance codeunit holds it). B raises the
/// event, and the subscriber inserts into Flag. By codeunit id B runs first and nothing is bound; in dependency order A runs
/// first and Flag gets a row. B accessed nothing A changed in a table or a SingleInstance codeunit: the binding is what B's
/// raise read. A test that reads only Flag must carry the mark.
#[test]
fn a_binding_one_step_makes_and_a_later_step_raises_into_marks_every_test() {
    let manual = "table 50915 Flag { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } } codeunit 50906 Pub { [IntegrationEvent(false, false)] procedure Raise() begin end; } codeunit 50907 ManualSub { EventSubscriberInstance = Manual; [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'Raise', '', false, false)] local procedure R() var F: Record Flag; begin F.Id := 1; F.Insert(); end; } codeunit 50908 Holder { SingleInstance = true; var M: Codeunit ManualSub; procedure Bind() begin BindSubscription(M); end; }";
    let reads_flag =
        "codeunit 50902 Reader { procedure Take(): Text var F: Record Flag; begin exit(Format(F.Count())); end; }";
    let a = format!(
        "{manual} {reads_flag} {}",
        step(50990, "A", "H: Codeunit Holder;", "H.Bind();")
    );
    let b = step(50920, "B", "P: Codeunit Pub;", "P.Raise();");
    let (log, marks) = opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    assert_eq!(log, "1", "A bound before B raised");
    assert!(marked(marks));
}

/// A subscriber `id` that runs `body` with the locals `vars`, at OnCompanyOpen.
fn step(id: u32, name: &str, vars: &str, body: &str) -> String {
    format!(
        "codeunit {id} \"{name} {id}\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)] local procedure S() var {vars} begin {body} end; }}"
    )
}

const SINGLE: &str = "codeunit 50905 Single { SingleInstance = true; var N: Integer; procedure Set(V: Integer) begin N := V; end; procedure Get(): Integer begin exit(N); end; }";
const TRIG: &str = "table 50903 Trig { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }";
const SUB: &str = "codeunit 50904 TrigSub { [EventSubscriber(ObjectType::Table, Database::Trig, 'OnAfterInsertEvent', '', false, false)] local procedure H() var S: Record Seen; begin if S.IsEmpty() then; end; }";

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

/// B reads table Seen through a RecordRef.
#[test]
fn a_step_that_opens_a_recordref_conflicts() {
    assert!(b_reads_seen_by(
        "",
        "R: RecordRef;",
        "R.Open(50900); if R.IsEmpty() then;"
    ));
}

/// B's insert into table Trig raises a subscriber that reads Seen: what a step's subscribers access counts.
#[test]
fn a_step_whose_subscriber_reads_what_the_other_wrote_conflicts() {
    assert!(b_reads_seen_by(
        &format!("{TRIG} {SUB}"),
        "L: Record Trig temporary;",
        "L.Id := 1; L.Insert();"
    ));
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

/// The same chain where no step sets such state and only one writes rows: no mark.
#[test]
fn a_crossed_step_that_changes_no_such_state_marks_no_test_of_every_test() {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = step(50950, "B", "", "");
    let c = step(50910, "C", "", "");
    let (_, _, global) = opened_with(&[("A", &[], &a, true), ("B", &[0], &b, true), ("C", &[1], &c, true)]);
    assert!(!global.has(Assumption::CompanyOpenOrderAcrossApps));
}

/// A (50990, the app lower in the chain) inserts into Seen. B (50920) runs `body` with `vars` and writes no row of the
/// database (a route that needs an insert takes a temporary record), so the two draw no row versions against each other
/// and the only thing they share is what `body` reads of Seen, through the route under test. `extra`: more objects of B's
/// app. Whether every test carries the mark.
fn b_reads_seen_by(extra: &str, vars: &str, body: &str) -> bool {
    let a = format!("{LOG} {READER} {}", sub(50990, "A", "OnCompanyOpen"));
    let b = format!("{OTHER_LOG} {extra} {}", step(50920, "B", vars, body));
    marked(opened(&[("A", &[], &a, true), ("B", &[0], &b, true)]).1)
}

/// The OnInsert trigger of a table B inserts into reads Seen.
#[test]
fn a_table_trigger_that_reads_what_the_other_wrote_conflicts() {
    let t = "table 50910 TrigR { fields { field(1; Id; Integer) { } field(2; N; Integer) { } } keys { key(PK; Id) { } } trigger OnInsert() var S: Record Seen; begin N := S.Count(); end; }";
    assert!(b_reads_seen_by(
        t,
        "T: Record TrigR temporary;",
        "T.Id := 1; T.Insert(true);"
    ));
}

/// B reads Seen through a Query.
#[test]
fn a_query_that_reads_what_the_other_wrote_conflicts() {
    let q = "query 50911 SeenQ { elements { dataitem(S; Seen) { column(Id; Id) { } } } }";
    assert!(b_reads_seen_by(
        q,
        "Q: Query SeenQ;",
        "Q.Open(); while Q.Read() do; Q.Close();"
    ));
}

/// B reads Seen through an element of a record array.
#[test]
fn a_record_array_that_reads_what_the_other_wrote_conflicts() {
    assert!(b_reads_seen_by(
        "",
        "R: array[2] of Record Seen;",
        "if R[2].IsEmpty() then;"
    ));
}

const RUNS: &str = "codeunit 50912 RunsSeen { trigger OnRun() var S: Record Seen; begin if S.IsEmpty() then; end; }";

/// B runs a codeunit by its name; the OnRun of it reads Seen.
#[test]
fn a_codeunit_run_by_name_that_reads_what_the_other_wrote_conflicts() {
    assert!(b_reads_seen_by(RUNS, "", "Codeunit.Run(Codeunit::RunsSeen);"));
}

/// B runs a codeunit by an id in a variable.
#[test]
fn a_codeunit_run_by_an_id_in_a_variable_that_reads_what_the_other_wrote_conflicts() {
    assert!(b_reads_seen_by(RUNS, "Id: Integer;", "Id := 50912; Codeunit.Run(Id);"));
}

/// B reads Seen through a record held in an element of an array of Variant.
#[test]
fn an_array_of_variant_that_holds_a_record_conflicts() {
    assert!(b_reads_seen_by(
        "",
        "V: array[2] of Variant; S: Record Seen; R: Record Seen;",
        "V[1] := S; R := V[1]; if R.IsEmpty() then;"
    ));
}

/// B reads Seen through a record held in a List of [Variant].
#[test]
fn a_list_of_variant_that_holds_a_record_conflicts() {
    assert!(b_reads_seen_by(
        "",
        "L: List of [Variant]; S: Record Seen; R: Record Seen;",
        "L.Add(S); R := L.Get(1); if R.IsEmpty() then;"
    ));
}

/// B reads a flow field of another table that counts Seen.
#[test]
fn a_flowfield_that_counts_what_the_other_wrote_conflicts() {
    let t = "table 50913 Flow { fields { field(1; Id; Integer) { } field(2; C; Integer) { FieldClass = FlowField; CalcFormula = count(Seen); } } keys { key(PK; Id) { } } }";
    assert!(b_reads_seen_by(
        t,
        "F: Record Flow temporary;",
        "F.Id := 1; F.Insert(); F.CalcFields(C);"
    ));
}

/// B does not touch Seen at all and writes no row: no conflict however it runs.
#[test]
fn a_step_that_reads_nothing_the_other_wrote_does_not_conflict() {
    assert!(!b_reads_seen_by("", "U: Record SeenToo;", "if U.IsEmpty() then;"));
}

/// Whether two crossed steps that run `a_body` and `b_body` mark every test, with a TryFunction `Fails.Try` beside them.
fn last_error_crossed(a_body: &str, b_body: &str) -> bool {
    let fails = "codeunit 50914 Fails { [TryFunction] procedure Try() begin Error('x'); end; }";
    let a = format!("{fails} {}", step(50990, "A", "F: Codeunit Fails; T: Text;", a_body));
    let b = step(50920, "B", "F: Codeunit Fails; T: Text;", b_body);
    let (_, _, global) = opened_with(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    global.has(Assumption::CompanyOpenOrderAcrossApps)
}

/// One crossed step clears the last error (corpus:"LT IS9 Subs"/CompanyOpen does, tests/al-language-install-session/
/// IsInstallSession.al:169-176) and the other neither reads nor writes it: both orders leave the same.
#[test]
fn a_last_error_one_step_clears_and_the_other_never_reads_marks_no_test() {
    assert!(!last_error_crossed("", "ClearLastError();"));
    assert!(!last_error_crossed("", "if not F.Try() then;"));
    assert!(!last_error_crossed("T := GetLastErrorText();", ""));
    assert!(!last_error_crossed(
        "T := GetLastErrorText();",
        "T := GetLastErrorCode();"
    ));
}

/// One crossed step reads the last error the other writes, or both write it: the orders differ.
#[test]
fn a_last_error_one_step_writes_and_the_other_reads_or_writes_marks_every_test() {
    for read in [
        "T := GetLastErrorText();",
        "T := GetLastErrorText(true);",
        "T := GetLastErrorCode();",
        "T := GetLastErrorCallStack();",
    ] {
        assert!(last_error_crossed(read, "ClearLastError();"), "{read}");
        assert!(last_error_crossed(read, "if not F.Try() then;"), "{read}");
    }
    assert!(last_error_crossed("ClearLastError();", "if not F.Try() then;"));
    // The value written is the one already there: the other order still leaves the other step's.
    assert!(last_error_crossed("ClearLastError(); ", "ClearLastError();"));
}

/// A SingleInstance codeunit that holds `global` (set by `Set`), with a reader `Has`.
fn memo(global: &str, set: &str) -> String {
    format!(
        "codeunit 50909 Memo {{ SingleInstance = true; var {global} N: Integer; procedure Set() begin {set} end; procedure Has(): Boolean begin exit(N = 0); end; }}"
    )
}

/// Apps X <- A <- B under test with the ids X 50910, B 50920, A 50990: only A and B cross. X runs `first` before both; A
/// runs `a_body`, B runs `b_body`, each with a `M: Codeunit Memo` local. Whether every test carries the mark.
fn after_a_first_step(memo: &str, a_body: &str, b_body: &str) -> bool {
    let x = format!(
        "{LOG} {READER} {memo} {}",
        step(50910, "X", "M: Codeunit Memo;", "M.Set();")
    );
    let a = step(50990, "A", "M: Codeunit Memo;", a_body);
    let b = step(50920, "B", "M: Codeunit Memo;", b_body);
    marked(opened(&[("X", &[], &x, true), ("A", &[0], &a, true), ("B", &[1], &b, true)]).1)
}

const SECRET: &str = "S: SecretText;";
const SET_SECRET: &str = "S := SecretStrSubstNo('x');";

/// An earlier step left a SecretText in a SingleInstance codeunit (the login subscriber of
/// corpus:"LGN RS Write Subs"/AfterLogin does). A SecretText has no comparable form, so the stamp counts the codeunit as
/// changed by every later step. Two crossed steps that make no call on the codeunit did not change it: no mark.
#[test]
fn a_secret_text_an_earlier_step_left_is_not_changed_by_steps_that_do_not_call_its_codeunit() {
    assert!(!after_a_first_step(&memo(SECRET, SET_SECRET), "", ""));
}

/// The same, but one crossed step calls the codeunit and the other reads it: whether the call changed the SecretText is not
/// known, so the pair conflicts.
#[test]
fn a_secret_text_counts_as_changed_by_a_step_that_calls_its_codeunit() {
    assert!(after_a_first_step(
        &memo(SECRET, SET_SECRET),
        "M.Set();",
        "if M.Has() then;"
    ));
    assert!(after_a_first_step(
        &memo(SECRET, SET_SECRET),
        "if M.Has() then;",
        "if M.Has() then;"
    ));
}

/// The same with another global without a comparable form beside the SecretText: a variable elsewhere can share such a
/// value, so the codeunit counts as changed by steps that do not call it, as before.
#[test]
fn another_global_without_a_comparable_form_still_counts_as_changed() {
    let both = memo(
        "S: SecretText; H: HttpClient;",
        "S := SecretStrSubstNo('x'); H.Timeout(5);",
    );
    assert!(after_a_first_step(&both, "", ""));
}

/// Whether two crossed steps mark every test: A (the lower app, the higher codeunit id) runs `a_body`, B runs `b_body`.
/// Both have a record `L` of table Seen, a record `U` of SeenToo and the SingleInstance codeunit `M`.
fn transaction_crossed(a_body: &str, b_body: &str) -> bool {
    let vars = "L: Record Seen; U: Record SeenToo; M: Codeunit Single;";
    let a = format!("{LOG} {OTHER_LOG} {SINGLE} {}", step(50990, "A", vars, a_body));
    let b = step(50920, "B", vars, b_body);
    let (_, _, global) = opened_with(&[("A", &[], &a, true), ("B", &[0], &b, true)]);
    global.has(Assumption::CompanyOpenOrderAcrossApps)
}

const ASKS_WRITE_TX: &str = "if not Database.IsInWriteTransaction() then M.Set(1);";

/// The company open does not commit between two subscribers, so the write transaction one step opens is open for the
/// next: a step that asks for it gets another answer in the other order (review of PR 11055, round 4: B accessed no
/// table A changed, only A wrote rows, and only B called the SingleInstance codeunit).
#[test]
fn a_step_that_asks_for_the_write_transaction_another_step_opened_marks_every_test() {
    assert!(transaction_crossed("L.Id := 1; L.Insert();", ASKS_WRITE_TX));
    assert!(transaction_crossed(ASKS_WRITE_TX, "L.Id := 1; L.Insert();"));
}

/// A lock opens the write transaction too (corpus:"Test Codeunit Run Write Tx"/RN_LockTable_WriteTransactionState).
#[test]
fn a_step_that_asks_for_the_write_transaction_another_steps_lock_opened_marks_every_test() {
    assert!(transaction_crossed("L.LockTable();", ASKS_WRITE_TX));
}

/// One step sets the transaction type; the other reads it, or writes rows under it.
#[test]
fn a_transaction_type_one_step_sets_and_the_other_reads_or_writes_under_marks_every_test() {
    let set = "CurrentTransactionType(TransactionType::Update);";
    assert!(transaction_crossed(
        set,
        "if CurrentTransactionType() = TransactionType::Update then M.Set(1);"
    ));
    assert!(transaction_crossed(set, "U.Id := 1; U.Insert();"));
}

/// A step that writes rows and one that neither asks for the transaction nor touches the table: both orders leave the same.
#[test]
fn a_step_that_never_asks_for_the_transaction_marks_no_test_beside_one_that_writes() {
    assert!(!transaction_crossed("L.Id := 1; L.Insert();", "M.Set(1);"));
    assert!(!transaction_crossed("L.Id := 1; L.Insert();", "if U.IsEmpty() then;"));
}

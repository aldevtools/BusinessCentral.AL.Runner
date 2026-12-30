//! A filter in filter group 1 across install sessions (al-runner issue 8071; pinned by
//! corpus:"LT G1S Install Session Tests", owner al-vm `group1_sessions.rs`).
use super::tests::outcomes_and_hits_of_apps;
use super::*;

/// System Application's login, as the install session raises it: "System Initialization Impl." subscribes to Company
/// Triggers OnCompanyOpenCompleted and raises "System Initialization".OnAfterLogin.
const DEP: &str = "codeunit 150 \"System Initialization\" { procedure Raise() begin OnAfterLogin(); end;
        [IntegrationEvent(false, false)] procedure OnAfterLogin() begin end; }
    codeunit 151 \"System Initialization Impl.\" {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
        local procedure InitCompany() var S: Codeunit \"System Initialization\"; begin S.Raise(); end; }";

/// The reporter's app A (issue 8071): a table, a subscriber that sets a group 1 filter on it, and an empty install
/// codeunit; `event` is the subscriber's attribute.
fn app_a(event: &str, body: &str) -> String {
    format!(
        "table 60950 Item {{ fields {{ field(1; No; Code[20]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        codeunit 60951 Setter {{
            [EventSubscriber(ObjectType::Codeunit, {event}, '', false, false)]
            local procedure Login() {body} }}
        codeunit 60952 InstA {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}"
    )
}

const LOGIN: &str = "Codeunit::\"System Initialization\", 'OnAfterLogin'";
const SET_BY_RECORD: &str =
    "var I: Record Item; begin I.FilterGroup(1); I.SetRange(Blocked, false); I.FilterGroup(0); end;";

/// App B: an install codeunit that writes a row, a test that reads it, and a test that touches no table.
const APP_B: &str = "table 60960 Setup { fields { field(1; K; Code[10]) { } } }
    codeunit 60961 InstB { Subtype = Install;
        trigger OnInstallAppPerCompany() var S: Record Setup; begin if S.Insert() then; end; }
    codeunit 60962 T { Subtype = Test;
        [Test] procedure InstallRan() var S: Record Setup; begin S.Get(); end;
        [Test] procedure NoTable() begin end; }";

/// App B, whose install code reads A's table.
const APP_B_READS: &str = "table 60960 Setup { fields { field(1; K; Code[10]) { } } }
    codeunit 60961 InstB { Subtype = Install;
        trigger OnInstallAppPerCompany() var I: Record Item; S: Record Setup; begin if I.IsEmpty() then; if S.Insert() then; end; }
    codeunit 60962 T { Subtype = Test;
        [Test] procedure InstallRan() var S: Record Setup; begin S.Get(); end; }";

/// The outcomes and hits of B's tests, with the dependency app `DEP` and the apps under test A and B.
fn run(a: &str, b: &str) -> super::tests::OutcomesAndHits {
    outcomes_and_hits_of_apps(&[("dep", &[], DEP), ("a", &["dep"], a), ("b", &["a"], b)], "T")
}

fn outcome(a: &str, b: &str) -> Outcome {
    run(a, b).0[0].1.clone()
}

/// Asserts B's tests passed clean: no assumption marks (the behavior is pinned).
fn passes_clean(a: &str, b: &str) {
    let (o, hits) = run(a, b);
    assert!(o.iter().all(|(_, out)| *out == Outcome::Pass), "{o:?}");
    assert!(hits.iter().all(|(_, h)| h.is_empty()), "{hits:?}");
}

// The reporter's repro (issue 8071; corpus:"LT G1S XA Log"/OnAfterLogin, corpus:"LT G1S Install Session Tests"/G1S_LoginFilter_ClearedInInstallCode): a group 1 filter A's
// OnAfterLogin subscriber set in A's install session is not there in B's install session, where the subscriber sets it
// again. B's install code runs, and its tests pass clean.
#[test]
fn a_group1_filter_of_one_install_session_does_not_reach_the_next() {
    passes_clean(&app_a(LOGIN, SET_BY_RECORD), APP_B);
}

// Cell b (corpus:"LT G1S Install Session Tests"/G1S_B_OtherAppInstallSession; corpus:"LT G1S XA Install"/OnInstallAppPerCompany): a filter A's install routine left set, read with a new
// record in B's install session: both rows, no filter.
#[test]
fn the_next_install_session_reads_the_table_without_the_filter() {
    let a = "table 60950 Item { fields { field(1; No; Code[20]) { } field(2; Qty; Integer) { } } }
        codeunit 60952 InstA { Subtype = Install;
            trigger OnInstallAppPerCompany() var I: Record Item; S: Record Item;
            begin S.No := 'R1'; S.Qty := 1; S.Insert(); S.No := 'R2'; S.Qty := 5; S.Insert();
                I.FilterGroup(1); I.SetFilter(Qty, '>=3'); I.FilterGroup(0); end; }";
    let b = "table 60960 Log { fields { field(1; K; Code[10]) { } field(2; Seen; Text[100]) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var I: Record Item; L: Record Log; G1: Text;
            begin I.FilterGroup(1); G1 := I.GetFilters(); I.FilterGroup(0); L.Seen := StrSubstNo('count=%1;g1=%2', I.Count(), G1); L.Insert(); end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var L: Record Log; begin L.Get(); if L.Seen <> 'count=2;g1=' then Error('%1', L.Seen); end; }";
    passes_clean(a, b);
}

// A dependency app's install session (the install baseline, `baseline_roots.rs`): a filter its install routine left set
// is not there in the app under test's install session (corpus:"LT G1S Install Session Tests"/G1S_Main_InstallSession). The tests pass clean on the
// baseline.
#[test]
fn a_dependency_apps_install_session_ends_its_group1_filter() {
    let dep = "table 60940 Feature { fields { field(1; K; Code[10]) { } field(2; On; Boolean) { } } }
        codeunit 60941 DepInst { Subtype = Install;
            trigger OnInstallAppPerCompany() var F: Record Feature; G: Record Feature;
            begin F.K := 'A'; F.Insert(); F.K := 'B'; F.On := true; F.Insert(); G.FilterGroup(1); G.SetRange(On, true); G.FilterGroup(0); end; }";
    let main = "table 60960 Log { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var F: Record Feature; L: Record Log; begin L.N := F.Count(); L.Insert(); end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var L: Record Log; begin L.Get(); if L.N <> 2 then Error('%1', L.N); end;
            [Test] procedure NoTable() begin end; }";
    let o = on_dependency_baseline(dep, main);
    assert_eq!(o, [(Outcome::Pass, false), (Outcome::Pass, false)]);
}

/// Asserts B's tests passed: the set ended with its install session, made in a place no pinned test has (assumption `group-one-filter-forms-other-variable`, install sets).
/// The mark of the assumption is on the call that reads the table afterwards (al-vm tests/store/global_filter_group.rs
/// `the_end_of_an_install_session_ends_only_the_sets_made_in_one`). Here that is B's install code, whose assumptions are
/// a note of the run (`baseline.rs`), not a mark on a test.
fn passes(a: &str, b: &str) {
    let (o, _) = run(a, b);
    assert!(o.iter().all(|(_, out)| *out == Outcome::Pass), "{o:?}");
}

// Ends with the install session (assumption `group-one-filter-forms-other-variable`, install sets): a group 1 filter a Company Triggers subscriber set (not an
// OnAfterLogin subscriber).
#[test]
fn a_filter_of_a_company_triggers_subscriber_ends() {
    let a = app_a(
        "Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted'",
        SET_BY_RECORD,
    );
    passes(&a, APP_B);
}

// Ends with the install session (assumption `group-one-filter-forms-other-variable`, install sets): a group 1 filter an "Extension Triggers" install subscriber set (not
// the install codeunit's trigger).
#[test]
fn a_filter_of_an_extension_triggers_subscriber_ends() {
    let a = app_a(
        "Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany'",
        SET_BY_RECORD,
    );
    passes(&a, APP_B_READS);
}

// Ends with the install session (assumption `group-one-filter-forms-other-variable`, install sets): a group 1 filter set in the per-database part of A's install session.
#[test]
fn a_filter_of_the_per_database_part_ends() {
    let a = "table 60950 Item { DataPerCompany = false; fields { field(1; No; Code[20]) { } field(2; Blocked; Boolean) { } } }
        codeunit 60952 InstA { Subtype = Install;
            trigger OnInstallAppPerDatabase() var I: Record Item; begin I.FilterGroup(1); I.SetRange(Blocked, false); I.FilterGroup(0); end; }";
    passes(a, APP_B_READS);
}

// Ends with the install session (assumption `group-one-filter-forms-other-variable`, install sets): a group 1 filter an OnAfterLogin subscriber set through a FieldRef.
#[test]
fn a_filter_set_through_a_fieldref_ends() {
    let a = app_a(
        LOGIN,
        "var R: RecordRef; F: FieldRef; begin R.Open(60950); R.FilterGroup(1); F := R.Field(2); F.SetRange(false); end;",
    );
    passes(&a, APP_B);
}

/// App B, whose install code stores the count of A's table `Other`, and a test that expects `n`.
fn app_b_counts(n: i32) -> String {
    format!(
        "table 60960 Setup {{ fields {{ field(1; K; Code[10]) {{ }} field(2; N; Integer) {{ }} }} }}
        codeunit 60961 InstB {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var O: Record Other; S: Record Setup; begin S.N := O.Count(); if S.Insert() then; end; }}
        codeunit 60962 T {{ Subtype = Test;
            [Test] procedure Seen() var S: Record Setup; begin S.Get(); if S.N <> {n} then Error('%1', S.N); end; }}"
    )
}

/// App A: table `Other`, whose install trigger writes two rows (one blocked) and then runs `tail`; `more` adds objects.
fn app_a_other(tail: &str, more: &str) -> String {
    format!(
        "table 60950 Other {{ fields {{ field(1; No; Code[20]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        codeunit 60952 InstA {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var O: Record Other; G: Record Other; F: Record Other; H: Codeunit Helper; L: Record Log;
            begin O.No := 'A'; O.Blocked := true; O.Insert(); O.No := 'B'; O.Blocked := false; O.Insert(); {tail} end; }}
        codeunit 60953 Helper {{ procedure SetIt() var G: Record Other; begin G.FilterGroup(1); G.SetRange(Blocked, true); G.FilterGroup(0); end;
            [IntegrationEvent(false, false)] procedure OnSomething() begin end; }}
        table 60954 Log {{ fields {{ field(1; No; Code[20]) {{ }} }}
            trigger OnInsert() var H: Codeunit Helper; begin H.SetIt(); end; }}
        {more}"
    )
}

/// In A's install trigger: the filter set in the trigger's own body (corpus:"LT G1S XA Install"/OnInstallAppPerCompany).
const SET_IN_TRIGGER: &str = "G.FilterGroup(1); G.SetRange(Blocked, true); G.FilterGroup(0);";

// A's install trigger sets the filter and then stops (CopyFilter in filter group 1 of the filtered field, refused on
// another record of the table): its rows are rolled back, and its filter is gone in B's install session, which counts no
// row.
#[test]
fn a_filter_of_a_setter_that_stops_ends_with_the_install_session() {
    let a = app_a_other(
        &format!("{SET_IN_TRIGGER} F.FilterGroup(1); F.CopyFilter(Blocked, F.Blocked);"),
        "",
    );
    let o = outcome(&a, &app_b_counts(0));
    assert_eq!(o, Outcome::Pass);
}

// The control: the same setter run to its end. B's install code counts both rows, and its test passes clean.
#[test]
fn a_filter_of_a_setter_that_ran_to_its_end_ends() {
    passes_clean(&app_a_other(SET_IN_TRIGGER, ""), &app_b_counts(2));
}

// An install routine that reads A's table after its filter ended and writes nothing: it runs, and the tests pass clean.
#[test]
fn a_routine_that_reads_the_ended_table_runs() {
    let b = "table 60960 Setup { fields { field(1; K; Code[10]) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var O: Record Other; S: Record Setup; begin O.SetRange(Blocked, false); if O.IsEmpty() then S.Insert(); end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure SetupEmpty() var S: Record Setup; begin if not S.IsEmpty() then Error('B wrote'); end;
            [Test] procedure NoTable() begin end; }";
    passes_clean(&app_a_other(SET_IN_TRIGGER, ""), b);
}

// Ends with the install session (assumption `group-one-filter-forms-other-variable`, install sets): a procedure the install trigger calls sets it.
#[test]
fn a_filter_of_a_procedure_the_trigger_calls_ends() {
    passes(&app_a_other("H.SetIt();", ""), &app_b_counts(2));
}

// Ends with the install session (assumption `group-one-filter-forms-other-variable`, install sets): a table's OnInsert trigger that the install trigger runs sets it.
#[test]
fn a_filter_of_a_table_trigger_ends() {
    passes(&app_a_other("L.No := 'X'; L.Insert(true);", ""), &app_b_counts(2));
}

// Ends with the install session (assumption `group-one-filter-forms-other-variable`, install sets): a subscriber to the app's own event, raised by the install trigger.
#[test]
fn a_filter_of_an_own_event_subscriber_ends() {
    let sub = format!(
        "codeunit 60955 Sub {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::Helper, 'OnSomething', '', false, false)]
            local procedure S() {SET_OTHER_BODY} }}"
    );
    passes(&app_a_other("H.OnSomething();", &sub), &app_b_counts(2));
}

const SET_OTHER_BODY: &str =
    "var G: Record Other; begin G.FilterGroup(1); G.SetRange(Blocked, true); G.FilterGroup(0); end;";

// Ends with the install session (assumption `group-one-filter-forms-other-variable`, install sets): a procedure the OnAfterLogin subscriber calls sets it (the
// reporter's layout otherwise).
#[test]
fn a_filter_of_a_procedure_the_login_subscriber_calls_ends() {
    let a = app_a(LOGIN, "var H: Codeunit Helper; begin H.SetIt(); end;")
        + "codeunit 60953 Helper { procedure SetIt() var I: Record Item; begin I.FilterGroup(1); I.SetRange(Blocked, false); I.FilterGroup(0); end; }";
    passes(&a, APP_B);
}

/// The tests of `main` (codeunit `T`) on the install baseline of dependency app `dep`, as the baseline cache keeps it:
/// the outcomes and, per test, whether it carries an assumption mark.
fn on_dependency_baseline(dep: &str, main: &str) -> Vec<(Outcome, bool)> {
    let (o, hits) = super::app_outcomes_tests::outcomes_on_dependency_baseline(dep, main);
    (o.into_iter())
        .map(|(n, out)| {
            let hit = hits.iter().any(|(m, h)| *m == n && !h.is_empty());
            (out, hit)
        })
        .collect()
}

// Cell d (corpus:"LT G1S Install Session Tests"/G1S_TestSession): the test session reads the table whose filter a dependency app's install
// session ended, with no install code after it, on the install baseline.
#[test]
fn a_test_reads_the_ended_table_on_the_baseline() {
    let dep = "table 60940 Feature { fields { field(1; K; Code[10]) { } field(2; On; Boolean) { } } }
        codeunit 60941 DepInst { Subtype = Install;
            trigger OnInstallAppPerCompany() var F: Record Feature; G: Record Feature;
            begin F.K := 'A'; F.Insert(); F.K := 'B'; F.On := true; F.Insert(); G.FilterGroup(1); G.SetRange(On, true); G.FilterGroup(0); end; }";
    let main = "codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var F: Record Feature; begin if F.Count() <> 2 then Error('%1', F.Count()); end;
            [Test] procedure NoTable() begin end; }";
    let o = on_dependency_baseline(dep, main);
    assert_eq!(o, [(Outcome::Pass, false), (Outcome::Pass, false)]);
}

/// The outcome of a test that reads what a dependency app's install code stored and then makes the call that is refused
/// without assumption `group-one-filter-forms-other-variable`; `keeps` is how the install code got the stored value 2.
fn call_beside_a_value_of_install_code(keeps: &str) -> (Outcome, bool) {
    let dep = format!(
        "table 60940 Feature {{ fields {{ field(1; K; Integer) {{ }} field(2; On; Boolean) {{ }} }} }}
        table 60942 Kept {{ fields {{ field(1; K; Integer) {{ }} field(2; N; Integer) {{ }}
            field(3; Cnt; Integer) {{ FieldClass = FlowField; CalcFormula = count(Feature); }} }} }}
        codeunit 60941 DepInst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var F: Record Feature; G: Record Feature; H: Record Kept;
            begin F.K := 1; F.Insert(); F.K := 2; F.On := true; F.Insert(); G.FilterGroup(1); G.SetRange(On, true); G.FilterGroup(0);
                H.K := 1; H.Insert(); {keeps} H.Modify(); end; }}"
    );
    let main = "codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var H: Record Kept; F: Record Feature; G: Record Feature;
            begin H.Get(1); G.FilterGroup(1); G.SetRange(On, true); G.FilterGroup(0);
                if F.Count() <> 1 then Error('count'); if H.N <> 2 then Error('kept %1', H.N); end; }";
    on_dependency_baseline(&dep, main).remove(0)
}

// A value install code read past the set of its table (a FlowField) reaches the test in a stored row, through the bytes of the
// install baseline: the test makes no call that is refused without the assumption (al-vm `group1_sessions/main_rows.rs`).
#[test]
fn a_value_install_code_read_past_the_set_stands_beside_no_refused_call() {
    let (outcome, _) = call_beside_a_value_of_install_code("H.CalcFields(Cnt); H.N := H.Cnt;");
    assert!(matches!(outcome, Outcome::NotRun(_)), "{outcome:?}");
    let alone = call_beside_a_value_of_install_code("H.N := 2;");
    assert_eq!(alone, (Outcome::Pass, true), "nothing was read past the set");
}

// The same for a dependency app's install routine (the install baseline, `baseline_roots.rs`).
#[test]
fn a_filter_of_a_dependency_setter_that_stops_ends_with_the_install_session() {
    let dep = "table 60940 Feature { fields { field(1; K; Code[10]) { } field(2; On; Boolean) { } } }
        codeunit 60941 DepInst { Subtype = Install;
            trigger OnInstallAppPerCompany() var F: Record Feature; G: Record Feature; N: Record Feature;
            begin F.K := 'A'; F.Insert(); F.K := 'B'; F.On := true; F.Insert(); G.FilterGroup(1); G.SetRange(On, true); G.FilterGroup(0);
                N.FilterGroup(1); N.CopyFilter(On, N.On); end; }";
    let main = "table 60960 Log { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var F: Record Feature; L: Record Log; begin L.N := F.Count(); L.Insert(); end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var L: Record Log; begin L.Get(); if L.N <> 0 then Error('%1', L.N); end; }";
    let o = on_dependency_baseline(dep, main);
    assert_eq!(o, [(Outcome::Pass, false)]);
}

/// The test session's first write of a table is a second record's Insert under the set of the first; `setup` is the
/// body of the `Global Triggers` subscriber that answers for that table.
fn first_write_under_a_set(setup: &str) -> Outcome {
    let a = format!(
        "table 60950 Item {{ fields {{ field(1; No; Code[20]) {{ }} field(2; Tag; Integer) {{ }} }} keys {{ key(PK; No) {{ }} }} }}
        codeunit 60953 Setup {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", GetDatabaseTableTriggerSetup, '', false, false)]
            local procedure S(TableId: Integer; var OnDatabaseInsert: Boolean) begin {setup} end; }}
        codeunit 60962 T {{ Subtype = Test;
            [Test] procedure Writes() var Holder: Record Item; Other: Record Item;
            begin Holder.FilterGroup(1); Holder.SetRange(Tag, 1); Holder.FilterGroup(0);
                Other.No := 'A'; Other.Tag := 1; Other.Insert(); if Other.Count() <> 1 then Error('%1', Other.Count()); end; }}"
    );
    outcomes_and_hits_of_apps(&[("a", &[], &a)], "T").0[0].1.clone()
}

// The write asks the setup itself, and an answer that leaves the trigger off serves it
// (corpus-pr2655:"LT G2 Install"/OnInstallAppPerCompany).
#[test]
fn a_first_write_under_a_set_with_the_global_trigger_off_runs() {
    assert_eq!(first_write_under_a_set(""), Outcome::Pass);
}

// The same write whose setup turns the trigger on keeps main's refusal: no cell has a global trigger over a set.
#[test]
fn a_first_write_under_a_set_with_the_global_trigger_on_is_not_run() {
    let out = first_write_under_a_set("if TableId = Database::Item then OnDatabaseInsert := true;");
    assert!(
        matches!(&out, Outcome::NotRun(why) if why.contains("with its global database trigger on")),
        "{out:?}"
    );
}

/// The interfaces of a data-driven test, which the harness apps have no System app for.
const DATA_DRIVEN: &str = "interface ITestContext {}
    interface ITestDataSource {
        procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text];
        procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext; }";

// A data source makes a refused call and takes its filter back: main lists no case, and no case sets the mark itself.
// The cases carry it all the same.
#[test]
fn the_cases_of_a_data_source_that_made_a_refused_call_are_flagged() {
    let a = "table 60950 Item { fields { field(1; No; Code[20]) { } field(2; Blocked; Boolean) { } } }
        codeunit 60951 Ctx implements ITestContext {}
        codeunit 60952 Source implements ITestDataSource {
            procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
            var Holder, Other: Record Item; Ids: List of [Text];
            begin
                Holder.FilterGroup(1); Holder.SetRange(Blocked, false);
                Other.FilterGroup(1); Other.SetRange(Blocked, true); Other.SetRange(Blocked);
                Ids.Add('one'); exit(Ids);
            end;
            procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
            var C: Codeunit Ctx;
            begin exit(C); end; }
        codeunit 60962 T { Subtype = Test;
            [TestDataSource(Codeunit::Source, 'x')] procedure A(Context: Interface ITestContext) begin end; }";
    let (out, hits) = outcomes_and_hits_of_apps(&[("dep", &[], DATA_DRIVEN), ("a", &["dep"], a)], "T");
    assert_eq!(out, [("A[one]".to_string(), Outcome::Pass)]);
    assert_eq!(
        hits.iter().flat_map(|(_, h)| h).collect::<Vec<_>>(),
        [&"group-one-filter-forms-other-variable"]
    );
}

/// A table with a FlowField over it, and a login or company-open subscriber (`event`) that writes the group 1 set
/// through a variable that does not hold it: main refuses that call and runs no test.
/// The app of that shape: `on_run` is the body of the test codeunit's OnRun trigger, `""` for none. The subscriber also
/// writes `Log`, for an OnRun that the company open refuses.
fn refused_call_before_the_tests(event: &str, on_run: &str) -> String {
    let on_run = match on_run {
        "" => String::new(),
        body => format!("trigger OnRun() {body}"),
    };
    format!(
        "table 60950 Item {{ fields {{ field(1; No; Code[20]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        table 60951 Host {{ fields {{ field(1; K; Integer) {{ }}
            field(2; Cnt; Integer) {{ FieldClass = FlowField; CalcFormula = count(Item); }} }} }}
        table 60952 Log {{ fields {{ field(1; K; Integer) {{ }} }} }}
        codeunit 60951 Setter {{
            [EventSubscriber(ObjectType::Codeunit, {event}, '', false, false)]
            local procedure Login()
            var Holder, Other: Record Item; L: Record Log;
            begin
                Holder.FilterGroup(1); Holder.SetRange(Blocked, false);
                Other.FilterGroup(1); Other.SetRange(Blocked, true);
                L.K := 1; if L.Insert() then;
            end; }}
        codeunit 60962 T {{ Subtype = Test;
            {on_run}
            [Test] procedure First() var H: Record Host; begin H.CalcFields(Cnt); end;
            [Test] procedure Second() var H: Record Host; begin H.CalcFields(Cnt); end; }}"
    )
}

// The call of the login or company-open code holds for every test of the codeunit, not only the first: each reads rows
// that ignore the set. A refused OnRun, also one refused before it began, does not end it.
#[test]
fn a_refused_call_of_the_login_or_company_open_holds_for_every_test() {
    let company = "Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted'";
    let at_lowering = "var a: Integer; d: Date; begin a := Date2DMY(d, 6); end;";
    let company_open_refuses = "var L: Record Log; begin if L.Get(1) then; end;";
    for (event, on_run) in [
        (LOGIN, ""),
        (LOGIN, at_lowering),
        (company, ""),
        (company, at_lowering),
        (company, company_open_refuses),
    ] {
        let a = refused_call_before_the_tests(event, on_run);
        let out = outcomes_and_hits_of_apps(&[("dep", &[], DEP), ("a", &["dep"], &a)], "T").0;
        both_refused(&out, &format!("{event} {on_run}"));
    }
}

// The same where the second session takes the login's start in place of running it. Only a login raised through
// Microsoft's code is replayed: over its stand-in (`login_tests::DEP`), with a subscriber to the event that makes the
// login raised (`login::RAISE_ONLY`).
#[test]
fn a_refused_call_of_a_replayed_login_holds_for_every_test() {
    use super::login_replay_tests::{compiled_with, run_as};
    let at_lowering = "var a: Integer; d: Date; begin a := Date2DMY(d, 6); end;";
    let company_open_refuses = "var L: Record Log; begin if L.Get(1) then; end;";
    for on_run in ["", at_lowering, company_open_refuses] {
        let raises = "codeunit 60955 Raises {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Guided Experience\", 'OnRegisterManualSetup', '', false, false)]
            local procedure Register() begin end; }";
        let (engine, l) = compiled_with(&(refused_call_before_the_tests(LOGIN, on_run) + raises));
        for session in ["run", "replayed"] {
            let opts = RunOptions {
                login_replay: true,
                ..Default::default()
            };
            let out = run_as(&engine, &l, "T", opts).outcomes;
            both_refused(&out, &format!("{session} {on_run}"));
        }
        let starts = crate::login_start::starts(&engine);
        assert_eq!(starts.replayed(), 1, "{on_run}: {:?}", starts.line());
    }
}

/// Asserts both tests of `refused_call_before_the_tests` were not run for their read past the set.
fn both_refused(out: &[(String, Outcome)], what: &str) {
    assert_eq!(out.len(), 2, "{what}: {out:?}");
    for (name, o) in out {
        assert!(
            matches!(o, Outcome::NotRun(why) if why.contains("A read of rows by the runtime itself")),
            "{what} {name}: {o:?}"
        );
    }
}

// A data source makes a refused call and returns an identifier twice: the failed result of its list is flagged, as the
// cases of a list are.
#[test]
fn the_failed_list_of_a_data_source_that_made_a_refused_call_is_flagged() {
    let a = "table 60950 Item { fields { field(1; No; Code[20]) { } field(2; Blocked; Boolean) { } } }
        codeunit 60951 Ctx implements ITestContext {}
        codeunit 60952 Source implements ITestDataSource {
            procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
            var Holder, Other: Record Item; Ids: List of [Text];
            begin
                Holder.FilterGroup(1); Holder.SetRange(Blocked, false);
                Other.FilterGroup(1); Other.SetRange(Blocked, true); Other.SetRange(Blocked);
                Ids.Add('one'); Ids.Add('one'); exit(Ids);
            end;
            procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
            var C: Codeunit Ctx;
            begin exit(C); end; }
        codeunit 60962 T { Subtype = Test;
            [TestDataSource(Codeunit::Source, 'x')] procedure A(Context: Interface ITestContext) begin end; }";
    let (out, hits) = outcomes_and_hits_of_apps(&[("dep", &[], DATA_DRIVEN), ("a", &["dep"], a)], "T");
    assert!(matches!(&out[..], [(n, Outcome::Fail(_))] if n == "A"), "{out:?}");
    assert_eq!(
        hits.iter().flat_map(|(_, h)| h).collect::<Vec<_>>(),
        [&"group-one-filter-forms-other-variable"]
    );
}

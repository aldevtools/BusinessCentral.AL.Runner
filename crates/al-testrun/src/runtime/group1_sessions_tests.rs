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

// A's install trigger sets the filter and then stops (Next with a step, refused on a record of the filtered table): its rows
// are rolled back, and its filter is gone in B's install session, which counts no row.
#[test]
fn a_filter_of_a_setter_that_stops_ends_with_the_install_session() {
    let a = app_a_other(&format!("{SET_IN_TRIGGER} if F.Next(2) = 0 then;"), "");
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
                if N.Next(2) = 0 then; end; }";
    let main = "table 60960 Log { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var F: Record Feature; L: Record Log; begin L.N := F.Count(); L.Insert(); end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var L: Record Log; begin L.Get(); if L.N <> 0 then Error('%1', L.N); end; }";
    let o = on_dependency_baseline(dep, main);
    assert_eq!(o, [(Outcome::Pass, false)]);
}

/// The test session's first write of a table is a second record's Insert under the set of the first, and the
/// `Global Triggers` subscriber leaves the triggers off.
fn first_write_under_a_set() -> Outcome {
    let a =
        "table 60950 Item { fields { field(1; No; Code[20]) { } field(2; Tag; Integer) { } } keys { key(PK; No) { } } }
        codeunit 60953 Setup {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", GetDatabaseTableTriggerSetup, '', false, false)]
            local procedure S(TableId: Integer; var OnDatabaseInsert: Boolean) begin end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Writes() var Holder: Record Item; Other: Record Item;
            begin Holder.FilterGroup(1); Holder.SetRange(Tag, 1); Holder.FilterGroup(0);
                Other.No := 'A'; Other.Tag := 1; Other.Insert(); if Other.Count() <> 1 then Error('%1', Other.Count()); end; }";
    outcomes_and_hits_of_apps(&[("a", &[], a)], "T").0[0].1.clone()
}

// The write asks the setup itself, and an answer that leaves the trigger off serves it
// (corpus-pr2655:"LT G2 Install"/OnInstallAppPerCompany). With the triggers on the case is in the corpus
// (corpus-pr2953:"LT G1M Event Set Tests"/FirstWrite_Insert_SetByAnotherVariable).
#[test]
fn a_first_write_under_a_set_with_the_global_trigger_off_runs() {
    assert_eq!(first_write_under_a_set(), Outcome::Pass);
}

/// The measurement app of a first write (standalone-g1m-round-2-matrix-6df2867a6857.json, cells `First_*_pk_Rec`):
/// install code seeds six rows, so the test's DeleteAll or ModifyAll is the session's first write of the table. The
/// writer has its own filters in groups 0 and 2; `events` is the body of the setup subscriber after the table check.
/// The test fails with the cell's text unless it is `expected`.
fn first_write_cell(events: &str, shape: &str, stmt: &str, expected: &str) -> Outcome {
    let a = format!(
        "table 60950 Item {{ fields {{ field(1; Grp; Code[10]) {{ }} field(2; \"No.\"; Code[20]) {{ }} field(3; Qty; Integer) {{ }}
            field(4; Amt; Integer) {{ }} field(5; Note; Integer) {{ }} }} keys {{ key(PK; Grp, \"No.\") {{ }} key(K2; Qty) {{ }} }} }}
        codeunit 60952 Seed {{ Subtype = Install; trigger OnInstallAppPerCompany() var R: Record Item; I: Integer;
            begin for I := 1 to 6 do begin R.Init(); R.Grp := 'A'; R.\"No.\" := Format(I); R.Qty := I; R.Amt := I * 10; R.Insert(); end; end; }}
        codeunit 60953 Ctx {{ SingleInstance = true;
            var T: Text; Shape: Text; EventNo: Integer; Armed: Boolean;
            procedure Arm(NewShape: Text) begin Shape := NewShape; EventNo := 0; T := ''; Armed := true; end;
            procedure Disarm(): Text begin Armed := false; exit(T); end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
            local procedure Setup(TableId: Integer; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean)
            begin if TableId <> Database::Item then exit; {events} end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'OnDatabaseModify', '', false, false)]
            local procedure OnMod(RecRef: RecordRef) begin Seen('m', RecRef); end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'OnDatabaseDelete', '', false, false)]
            local procedure OnDel(RecRef: RecordRef) begin Seen('d', RecRef); end;
            local procedure Seen(Ev: Text; var RecRef: RecordRef) var N: RecordRef;
            begin
                if not Armed then exit;
                EventNo += 1;
                See(Ev, RecRef);
                if (EventNo <> 1) or (Shape = 'keep') then exit;
                N.Open(Database::Item);
                N.FilterGroup(1);
                case Shape of
                    'replace': N.Field(3).SetRange(4, 6);
                    'open': N.Field(3).SetFilter('>=4');
                    else N.Field(3).SetRange();
                end;
                N.FilterGroup(0);
                See('post ' + Ev, RecRef);
            end;
            local procedure See(Ev: Text; var RecRef: RecordRef) var X: Text; F: Text; G: Integer; I: Integer;
            begin
                X := Ev + Format(RecRef.Field(2).Value);
                if RecRef.FilterGroup() <> 0 then X += ' g' + Format(RecRef.FilterGroup());
                G := RecRef.FilterGroup();
                for I := 0 to 3 do begin
                    RecRef.FilterGroup(I);
                    F := RecRef.GetFilters();
                    if F <> '' then X += ' ' + Format(I) + '[' + F + ']';
                end;
                RecRef.FilterGroup(G);
                X += ' n' + Format(RecRef.Count()) + ' k' + Format(RecRef.CurrentKeyIndex());
                if not RecRef.Ascending() then X += 'D';
                T += X + '|';
            end; }}
        codeunit 60962 T {{ Subtype = Test;
            [Test] procedure Writes() var C: Codeunit Ctx; W: Record Item; S: Record Item; R: Record Item;
                Rows: Text; Events: Text; Writer: Text; Now: Text; X: Text;
            begin
                S.FilterGroup(1); S.SetFilter(Qty, '2..6'); S.FilterGroup(0);
                W.SetRange(Grp, 'A'); W.FilterGroup(2); W.SetFilter(Note, '<=999'); W.FilterGroup(0);
                C.Arm('{shape}');
                if '{stmt}' = 'DeleteAll' then W.DeleteAll(true) else W.ModifyAll(Note, 30, true);
                Events := C.Disarm();
                Writer := '0[' + W.GetFilters() + ']';
                W.FilterGroup(1); Writer += ' 1[' + W.GetFilters() + ']';
                W.FilterGroup(2); Writer += ' 2[' + W.GetFilters() + ']';
                R.FilterGroup(1); Now := R.GetFilters(); R.SetRange(Qty); R.FilterGroup(0);
                if R.FindSet() then repeat Rows += R.\"No.\" + ':' + Format(R.Qty) + ':' + Format(R.Note) + ' '; until R.Next() = 0;
                X := StrSubstNo('OBS %1 w=%2 set=[%3] rows=%4#', Events, Writer, Now, Rows);
                if X <> '{expected}' then Error('%1', X);
            end; }}"
    );
    outcomes_and_hits_of_apps(&[("a", &[], &a)], "T").0[0].1.clone()
}

const EVENTS_ON: &str = "OnDatabaseModify := true; OnDatabaseDelete := true;";

/// A first write's text: the event lines, then the writer with `set` between its own filters, the set and the rows.
fn first_write_text(events: &str, set: &str, rows: &str) -> String {
    let group1 = if set.is_empty() { "" } else { set };
    format!("OBS {events} w=0[Grp: A] 1[{group1}] 2[Note: <=999] set=[{set}] rows={rows} #")
}

/// The line of one event: the row, the set's filters between the writer's own, and the count.
fn event_line(row: &str, set: &str, n: u32) -> String {
    let set = if set.is_empty() {
        String::new()
    } else {
        format!(" 1[{set}]")
    };
    format!("{row} 0[Grp: A]{set} 2[Note: <=999] n{n} k1|")
}

fn assert_first_write(shape: &str, stmt: &str, lines: &[(&str, &str, u32)], set: &str, rows: &str) {
    let events: String = lines.iter().map(|(row, set, n)| event_line(row, set, *n)).collect();
    let expected = first_write_text(&events, set, rows).replace('\'', "''");
    assert_eq!(first_write_cell(EVENTS_ON, shape, stmt, &expected), Outcome::Pass);
}

const SET: &str = "Qty: 2..6";
const NEW_SET: &str = "Qty: 4..6";

// Cell First_DeleteAll_keep_pk_Rec: the first write starts with the writer's own group 2 filter.
#[test]
fn a_first_delete_all_with_an_own_group2_filter_goes_by_the_set() {
    let lines = [
        ("d2", SET, 5),
        ("d3", SET, 4),
        ("d4", SET, 3),
        ("d5", SET, 2),
        ("d6", SET, 1),
    ];
    assert_first_write("keep", "DeleteAll", &lines, SET, "1:1:0");
}

// Cell First_DeleteAll_replace_pk_Rec.
#[test]
fn a_first_delete_all_goes_on_with_the_set_its_event_made() {
    let lines = [
        ("d2", SET, 5),
        ("post d2", NEW_SET, 3),
        ("d4", NEW_SET, 3),
        ("d5", NEW_SET, 2),
        ("d6", NEW_SET, 1),
    ];
    assert_first_write("replace", "DeleteAll", &lines, NEW_SET, "1:1:0 3:3:0");
}

// Cell First_DeleteAll_takeback_pk_Rec.
#[test]
fn a_first_delete_all_goes_on_without_the_set_its_event_took_back() {
    let lines = [
        ("d2", SET, 5),
        ("post d2", "", 6),
        ("d3", "", 5),
        ("d4", "", 4),
        ("d5", "", 3),
        ("d6", "", 2),
    ];
    assert_first_write("takeback", "DeleteAll", &lines, "", "1:1:0");
}

// Cell First_ModifyAll_keep_pk_Rec.
#[test]
fn a_first_modify_all_with_an_own_group2_filter_goes_by_the_set() {
    let lines = ["m2", "m3", "m4", "m5", "m6"].map(|row| (row, SET, 5));
    let rows = "1:1:0 2:2:30 3:3:30 4:4:30 5:5:30 6:6:30";
    assert_first_write("keep", "ModifyAll", &lines, SET, rows);
}

// Cell First_ModifyAll_replace_pk_Rec.
#[test]
fn a_first_modify_all_goes_on_with_the_set_its_event_made() {
    let lines = [
        ("m2", SET, 5),
        ("post m2", NEW_SET, 3),
        ("m4", NEW_SET, 3),
        ("m5", NEW_SET, 3),
        ("m6", NEW_SET, 3),
    ];
    let rows = "1:1:0 2:2:30 3:3:0 4:4:30 5:5:30 6:6:30";
    assert_first_write("replace", "ModifyAll", &lines, NEW_SET, rows);
}

// Cells First_ModifyAll_replace_pk_Rec and O6_Q5_ModifyAll_event (standalone-lg5-open-range-cells-6330eb921365.json).
#[test]
fn a_first_modify_all_goes_on_with_the_open_range_its_event_made() {
    let open = "Qty: >=4";
    let lines = [
        ("m2", SET, 5),
        ("post m2", open, 3),
        ("m4", open, 3),
        ("m5", open, 3),
        ("m6", open, 3),
    ];
    let rows = "1:1:0 2:2:30 3:3:0 4:4:30 5:5:30 6:6:30";
    assert_first_write("open", "ModifyAll", &lines, open, rows);
}

// Cell First_ModifyAll_takeback_pk_Rec.
#[test]
fn a_first_modify_all_goes_on_without_the_set_its_event_took_back() {
    let lines = [
        ("m2", SET, 5),
        ("post m2", "", 6),
        ("m3", "", 6),
        ("m4", "", 6),
        ("m5", "", 6),
        ("m6", "", 6),
    ];
    let rows = "1:1:0 2:2:30 3:3:30 4:4:30 5:5:30 6:6:30";
    assert_first_write("takeback", "ModifyAll", &lines, "", rows);
}

// Not measured: the writer has an own group 2 filter and the table has no database event.
#[test]
fn a_first_delete_all_with_an_own_group2_filter_and_no_database_event_is_not_run() {
    let out = first_write_cell("", "keep", "DeleteAll", "");
    assert!(
        matches!(&out, Outcome::NotRun(why) if why.contains("with its own filters in filter group 2 and no such trigger")),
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

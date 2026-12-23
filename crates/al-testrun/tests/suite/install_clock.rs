//! Install code runs 5 minutes before the run clock (ADR-045 amendment 2026-12-23), and a test may read SystemCreatedAt of
//! the install rows of every table: the read passes assumption `install-row-created-at` (al-vm `install_rows.rs`).
//! SystemModifiedAt and SystemRowVersion keep the refusal of ADR-046 amendment 1, A2 item d.

use super::install_subscriber_by_id::{app, result_of};
use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;
use al_testrun::host::{RunClock, SystemClock, run_clock_start};
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun, TestResult};

/// `if Insert() then`, the form of every install row the corpus cases of the entry read.
const CHECKED: &str = "if R.Insert() then;";

/// The result of `test` of an app with table Row, two install codeunits whose OnInstallAppPerCompany adds one row each (keys 1
/// and 2) with the statements `first` and `second`, and the objects `more`.
fn with(first: &str, second: &str, more: &str, test: &str) -> TestResult {
    let src = source(first, second, more);
    result_of(vec![app("test", &[], src)], vec![al_sema::AppKind::Workspace], test)
}

fn source(first: &str, second: &str, more: &str) -> String {
    format!(
        r#"
table 50300 "Row" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Login; DateTime) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
table 50306 "Source" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
table 50307 "Copied" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 50301 "First"
{{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var R: Record "Row"; Ref: RecordRef; DT: DataTransfer; begin R.Id := 1; {first} end;
}}
codeunit 50302 "Second"
{{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var R: Record "Row"; Ref: RecordRef; DT: DataTransfer; begin R.Id := 2; {second} end;
}}
{more}
codeunit 50310 "Clock Tests"
{{
    Subtype = Test;
    [Test] procedure RunOrder() var A: Record "Row"; B: Record "Row"; begin
        A.Get(1); B.Get(2);
        if A.SystemCreatedAt > B.SystemCreatedAt then Error('first %1, second %2', A.SystemCreatedAt, B.SystemCreatedAt);
        if B.SystemCreatedAt >= CurrentDateTime then Error('second %1, now %2', B.SystemCreatedAt, CurrentDateTime);
    end;
    [Test] procedure SameDay() var A: Record "Row"; begin
        A.Get(1);
        if DT2Date(A.SystemCreatedAt) <> Today then Error('row %1, today %2', A.SystemCreatedAt, Today);
        if CopyStr(Format(DT2Time(A.SystemCreatedAt), 0, 9), 1, 8) <> '12:29:56' then Error('row %1', Format(A.SystemCreatedAt, 0, 9));
        if CopyStr(Format(Time, 0, 9), 1, 8) <> '12:34:56' then Error('test %1', Format(Time, 0, 9));
    end;
    [Test] procedure OtherField() var A: Record "Row"; begin A.Get(1); end;
    [Test] procedure ThroughRef() var A: RecordRef; D: DateTime; begin
        A.Open(50300); A.FindFirst(); D := A.Field(A.SystemCreatedAtNo).Value; if D >= CurrentDateTime then Error('later');
    end;
    [Test] procedure Filtered() var A: Record "Row"; begin
        A.SetFilter(SystemCreatedAt, '<%1', CurrentDateTime); if A.Count <> 2 then Error('%1 rows', A.Count);
    end;
    [Test] procedure Sorted() var A: Record "Row"; begin A.SetCurrentKey(SystemCreatedAt); A.FindFirst(); end;
    [Test] procedure Modified() var A: Record "Row"; begin A.Get(1); if A.SystemModifiedAt > CurrentDateTime then Error('later'); end;
    [Test] procedure Version() var A: Record "Row"; begin A.Get(1); if A.SystemRowVersion = 0 then Error('none'); end;
}}
"#
    )
}

fn passes_marked(r: &TestResult) {
    assert_eq!(r.outcome, Outcome::Pass, "{}", r.test);
    assert_eq!(r.assumptions, vec![Assumption::InstallRowCreatedAt], "{}", r.test);
}

fn refused(r: &TestResult, field: &str) {
    match &r.outcome {
        Outcome::NotRun(why) if why.contains(&format!("{field} of a row of Row that install code wrote")) => {}
        o => panic!("{}: {o:?}", r.test),
    }
}

#[test]
fn created_at_of_rows_two_routines_add_with_a_checked_insert_is_served_and_marked() {
    passes_marked(&with(CHECKED, CHECKED, "", "RunOrder"));
    passes_marked(&with(CHECKED, CHECKED, "", "ThroughRef"));
}

/// A RecordRef write that adds no row, and a CopyRows or a RecordRef insert into another table, add no row to it.
#[test]
fn created_at_is_served_when_a_routine_adds_rows_to_other_tables_in_other_ways() {
    for more in [
        "Ref.GetTable(R); if Ref.Modify() then;",
        "Ref.Open(50306); Ref.Field(1).Value := 1; if Ref.Insert() then;",
        "DT.SetTables(Database::Source, Database::Copied); DT.AddFieldValue(1, 1); DT.CopyRows();",
    ] {
        passes_marked(&with(&format!("{CHECKED} {more}"), CHECKED, "", "RunOrder"));
    }
}

#[test]
fn install_code_runs_five_minutes_before_the_tests_on_the_same_day() {
    passes_marked(&with(CHECKED, CHECKED, "", "SameDay"));
}

/// A find or count filtered or sorted on the stamp reads it too.
#[test]
fn a_record_filtered_or_sorted_on_the_stamp_is_marked() {
    passes_marked(&with(CHECKED, CHECKED, "", "Filtered"));
    passes_marked(&with(CHECKED, CHECKED, "", "Sorted"));
}

#[test]
fn a_test_that_does_not_read_the_stamp_is_a_clean_pass() {
    let r = with(CHECKED, CHECKED, "", "OtherField");
    assert_eq!((r.outcome, r.assumptions), (Outcome::Pass, vec![]));
}

#[test]
fn the_other_two_fields_of_the_same_rows_stay_refused() {
    refused(&with(CHECKED, CHECKED, "", "Modified"), "SystemModifiedAt");
    refused(&with(CHECKED, CHECKED, "", "Version"), "SystemRowVersion");
}

#[test]
fn created_at_is_served_for_every_insert_form() {
    for other in [
        "R.Insert();",
        "if R.Insert(false) then;",
        "if R.Insert(true) then;",
        "if R.Insert(false, false) then;",
        "if R.Insert() then; DT.SetTables(Database::Source, Database::Row); DT.AddFieldValue(1, 1); DT.CopyRows();",
        "Ref.GetTable(R); if Ref.Insert() then;",
        "Ref.Open(50300); Ref.Field(1).Value := R.Id; if Ref.Insert() then;",
    ] {
        for (first, second) in [(other, CHECKED), (CHECKED, other)] {
            passes_marked(&with(first, second, "", "RunOrder"));
        }
    }
}

/// The order of two subscribers of one codeunit is not pinned, so SystemCreatedAt of the rows they add stays refused.
#[test]
fn created_at_stays_refused_for_two_install_subscribers_of_one_codeunit() {
    let pair = r#"
table 50303 "Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50304 "Pair"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure One() var R: Record "Row"; begin R.Id := 3; if R.Insert() then; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Two() var O: Record "Other"; begin O.Id := 1; if O.Insert() then; end;
}
"#;
    let r = with(CHECKED, CHECKED, pair, "RunOrder");
    assert!(
        matches!(&r.outcome, Outcome::NotRun(why) if why.contains("SystemCreatedAt of a row of Row")),
        "{:?}",
        r.outcome
    );
}

/// The per-database part has one routine, so its own rows have a known order, but it adds its row with a plain Insert.
#[test]
fn created_at_is_served_when_the_other_part_adds_a_row_with_a_plain_insert() {
    let database = r#"
codeunit 50305 "Database"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var R: Record "Row"; begin R.Id := 4; R.Insert(); end;
}
"#;
    // Row holds one set of rows for all companies: the per-database part cannot write a per-company table.
    let src = source(CHECKED, CHECKED, database).replacen(
        "table 50300 \"Row\" {",
        "table 50300 \"Row\" { DataPerCompany = false;",
        1,
    );
    passes_marked(&result_of(
        vec![app("test", &[], src)],
        vec![al_sema::AppKind::Workspace],
        "RunOrder",
    ));
}

/// Every install session that runs while the app is installed runs its Company Triggers and login subscribers, those of
/// later apps included, so such a table can hold rows of other sessions (issue 11009:
/// corpus-pr2395:"LT IC Install CCT Tests"/InstallSession_CanCreateTask_InSubscribers).
#[test]
fn created_at_is_served_for_a_table_a_company_open_or_login_subscriber_writes() {
    let system = r#"
codeunit 150 "System Initialization"
{
    [IntegrationEvent(false, false)] procedure OnAfterInitialization() begin end;
    [IntegrationEvent(false, false)] procedure OnAfterLogin() begin end;
}
codeunit 151 "System Initialization Impl."
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Opened() var S: Codeunit "System Initialization"; begin S.OnAfterInitialization(); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed() var S: Codeunit "System Initialization"; begin S.OnAfterLogin(); end;
}
"#;
    for (publisher, event) in [
        ("Company Triggers", "OnCompanyOpen"),
        ("Company Triggers", "OnCompanyOpenCompleted"),
        ("System Initialization", "OnAfterInitialization"),
        ("System Initialization", "OnAfterLogin"),
    ] {
        let opens = |table: &str| {
            format!(
                r#"
codeunit 50308 "Opens"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"{publisher}", '{event}', '', false, false)]
    local procedure Opened() var R: Record "{table}"; begin R.Id := 5; if R.Insert() then; end;
}}
"#
            )
        };
        let run = |table: &str| {
            result_of(
                vec![
                    app("system", &[], system.into()),
                    app("test", &["system"], source(CHECKED, CHECKED, &opens(table))),
                ],
                vec![al_sema::AppKind::Dependency, al_sema::AppKind::Workspace],
                "RunOrder",
            )
        };
        passes_marked(&run("Row"));
        passes_marked(&run("Source"));
    }
}

/// Table Row with one install routine, which adds row 1 and stores the Today it saw.
const ONE_ROUTINE: &str = r#"
table 50300 "Row" { fields { field(1; Id; Integer) { } field(2; Day; Date) { } } keys { key(PK; Id) { } } }
codeunit 50301 "First"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var R: Record "Row"; begin R.Id := 1; R.Day := Today; if R.Insert() then; end;
}
codeunit 50310 "Clock Tests"
{
    Subtype = Test;
    [Test] procedure Sorted() var A: Record "Row"; begin
        A.SetCurrentKey(SystemCreatedAt); A.FindFirst();
        if A.SystemCreatedAt > CurrentDateTime then Error('later');
    end;
    [Test] procedure BeforeLogin() var A: Record "Row"; S: Record "Active Session"; begin
        A.FindLast(); S.Get(ServiceInstanceId(), SessionId());
        if A.SystemCreatedAt >= S."Login Datetime" then Error('row %1, login %2', A.SystemCreatedAt, S."Login Datetime");
    end;
    [Test] procedure AfterLogin() var A: Record "Row"; S: Record "Active Session"; begin
        S.Get(ServiceInstanceId(), SessionId());
        if S."Login Datetime" > CurrentDateTime then Error('login %1, now %2', S."Login Datetime", CurrentDateTime);
        A.Id := 9; A.Insert();
        if A.SystemCreatedAt <= S."Login Datetime" then Error('row %1, login %2', A.SystemCreatedAt, S."Login Datetime");
        if A.SystemCreatedAt > CurrentDateTime then Error('row %1, now %2', A.SystemCreatedAt, CurrentDateTime);
    end;
    [Test] procedure InstallDay() var A: Record "Row"; begin
        A.Get(1); if A.Day <> Today then Error('install %1, today %2', A.Day, Today);
    end;
}
"#;

/// The result of `test` of the app of [`ONE_ROUTINE`].
fn one_routine(test: &str) -> TestResult {
    result_with_platform(ONE_ROUTINE, test)
}

/// The result of `test` of the app `src`, with the platform `System` app, which declares `Active Session`.
fn result_with_platform(src: &str, test: &str) -> TestResult {
    let system = al_deps::package::read_package(&std::fs::read(al_testfiles::system_app()).expect("System.app"))
        .expect("System.app reads")
        .1;
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let apps = vec![
        app("test", &[platform], src.into()),
        al_sema::workspace::AppSource {
            id: platform.into(),
            name: "System".into(),
            dependencies: vec![],
            files: system,
        },
    ];
    result_of(
        apps,
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        test,
    )
}

/// How many install routines the app has does not matter: the mark follows the stamp.
#[test]
fn a_sort_on_the_stamp_of_a_one_routine_table_is_marked() {
    passes_marked(&one_routine("Sorted"));
}

/// The result of a test with the body `body` (variables: A of table Row, T temporary, Q of query Joined).
fn body(body: &str) -> TestResult {
    let more = format!(
        r#"
table 50314 "Free" {{ fields {{ field(1; Id; Integer) {{ }} field(2; At; DateTime) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
query 50315 "Filtered" {{ elements {{ dataitem(R; "Row") {{ DataItemTableFilter = SystemCreatedAt = filter(<> ''); column(Id; Id) {{ }} }} }} }}
query 50316 "Linked" {{ elements {{ dataitem(F; "Free") {{ column(FreeId; Id) {{ }}
    dataitem(R; "Row") {{ DataItemLink = SystemCreatedAt = F.At; column(Id; Id) {{ }} }} }} }} }}
query 50317 "Up" {{ elements {{ dataitem(R; "Row") {{ column(Id; Id) {{ }}
    dataitem(F; "Free") {{ DataItemLink = At = R.SystemCreatedAt; column(FreeId; Id) {{ }} }} }} }} }}
codeunit 50318 "Body Tests"
{{
    Subtype = Test;
    [Test] procedure Body() var A: Record "Row"; T: Record "Row" temporary; F: Record "Free"; Q1: Query "Filtered"; Q2: Query "Linked"; Q3: Query "Up"; begin {body} end;
}}
"#
    );
    with(CHECKED, CHECKED, &more, "Body")
}

/// The stamp tells who wrote the row: also in a temporary copy, and after the test changed the row.
#[test]
fn the_stamp_of_a_copied_or_changed_install_row_is_marked() {
    for read in [
        "A.Get(1); T := A; T.Insert(); T.Get(1); if T.SystemCreatedAt = 0DT then Error('blank');",
        "A.Get(1); T := A; T.Insert(); T.SetCurrentKey(SystemCreatedAt); T.FindFirst();",
        "A.Get(1); T := A; T.Insert(); T.SetFilter(SystemCreatedAt, '<>%1', 0DT); if T.Count = 0 then Error('none');",
        "A.Get(1); A.Login := CurrentDateTime; A.Modify(); A.Get(1); if A.SystemCreatedAt = 0DT then Error('blank');",
        "A.Get(1); A.Login := CurrentDateTime; A.Modify(); A.SetCurrentKey(SystemCreatedAt); A.FindFirst();",
    ] {
        passes_marked(&body(read));
    }
}

/// Rows of the test in the same table, or in another one, have stamps of the test.
#[test]
fn the_stamp_of_a_row_the_test_added_is_a_clean_pass() {
    for read in [
        "A.Id := 9; A.Insert(); A.Get(9); if A.SystemCreatedAt = 0DT then Error('blank');",
        "A.DeleteAll(); A.Id := 9; A.Insert(); A.SetCurrentKey(SystemCreatedAt); A.FindFirst();",
        "F.Id := 9; F.Insert(); F.SetCurrentKey(SystemCreatedAt); F.FindFirst(); if F.Next() <> 0 then Error('two');",
    ] {
        let r = body(read);
        assert_eq!((r.outcome, r.assumptions), (Outcome::Pass, vec![]), "{read}");
    }
}

#[test]
fn a_query_filtered_or_linked_on_the_stamp_is_marked() {
    for read in [
        "Q1.Open(); if Q1.Read() then;",
        "Q2.Open(); if Q2.Read() then;",
        "Q3.Open(); if Q3.Read() then;",
    ] {
        passes_marked(&body(read));
    }
}

/// The row is older than the login only because install code ran before the run clock.
#[test]
fn a_stamp_compared_with_the_login_is_marked_also_with_one_routine() {
    passes_marked(&one_routine("BeforeLogin"));
}

/// Install code that takes longer than its lead (here 13 hours) ends before the login all the same: the login and the clock
/// of the tests move on (ADR-045 amendment 2026-12-23, condition 1).
#[test]
fn install_code_longer_than_the_lead_is_older_than_the_login() {
    let long = ONE_ROUTINE.replace(
        "if R.Insert() then; end;",
        "if R.Insert() then; Sleep(46800000); R.Id := 2; if R.Insert() then; end;",
    );
    assert_ne!(long, ONE_ROUTINE);
    for test in ["BeforeLogin", "AfterLogin"] {
        assert_eq!(result_with_platform(&long, test).outcome, Outcome::Pass, "{test}");
    }
}

/// The run clock at 00:02:56: the lead stops at midnight, so install code and the test read the same Today.
#[test]
fn install_code_just_after_midnight_reads_the_day_of_the_tests() {
    let start = run_clock_start(SystemClock::wall()) - 752 * 60_000;
    let opts = RunOptions {
        run_clock: Some(RunClock::At(start)),
        ..Default::default()
    };
    let rt = CorpusRuntime::try_run_suites_with(
        vec![app("test", &[], ONE_ROUTINE.into())],
        vec![al_sema::AppKind::Workspace],
        &[Manifest::default()],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    )
    .expect("runs");
    let r = rt
        .results()
        .iter()
        .find(|t| t.test == "InstallDay")
        .expect("the test ran");
    assert_eq!(r.outcome, Outcome::Pass);
}

/// A query column and a FlowField give the stamps without a row read.
#[test]
fn a_query_and_a_flowfield_over_the_stamps_are_marked() {
    let more = r#"
query 50311 "Stamps" { elements { dataitem(R; "Row") { column(Id; Id) { } column(Created; SystemCreatedAt) { } } } }
table 50312 "Head"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Last; DateTime) { FieldClass = FlowField; CalcFormula = max("Row".SystemCreatedAt); }
    }
    keys { key(PK; Id) { } }
}
codeunit 50313 "Indirect"
{
    Subtype = Test;
    [Test] procedure Queried() var Q: Query "Stamps"; begin
        Q.Open(); if not Q.Read() then Error('no row'); if Q.Created = 0DT then Error('blank');
    end;
    [Test] procedure Summed() var H: Record "Head"; begin
        H.Id := 1; H.Insert(); H.CalcFields(Last); if H.Last = 0DT then Error('blank');
    end;
}
"#;
    passes_marked(&with(CHECKED, CHECKED, more, "Queried"));
    passes_marked(&with(CHECKED, CHECKED, more, "Summed"));
}

/// An app with one install routine, which fills the field At of table "Stamped" with CurrentDateTime.
const STAMPED: &str = r#"
table 50320 "Stamped" { fields { field(1; Id; Integer) { } field(2; At; DateTime) { } } keys { key(PK; Id) { } } }
table 50323 "Head" { fields { field(1; Id; Integer) { }
    field(2; Latest; DateTime) { FieldClass = FlowField; CalcFormula = max("Stamped".At); } } keys { key(PK; Id) { } } }
codeunit 50321 "Stamper"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var S: Record "Stamped"; H: Record "Head"; begin S.Id := 1; S.At := CurrentDateTime; S.Insert(); H.Id := 1; H.Insert(); end;
}
query 50324 "Ats" { elements { dataitem(S; "Stamped") { column(At; At) { } } } }
codeunit 50322 "Stamped Tests"
{
    Subtype = Test;
    [Test] procedure ModifiedAt() var S: Record "Stamped"; begin S.Get(1); if S.SystemModifiedAt >= CurrentDateTime then Error('later'); end;
    [Test] procedure ModifiedAtByFilter() var S: Record "Stamped"; begin S.SetFilter(SystemModifiedAt, '<%1', CurrentDateTime); if S.Count <> 1 then Error('%1', S.Count); end;
    [Test] procedure Filled() var S: Record "Stamped"; begin S.Get(1); if S.At >= CurrentDateTime then Error('later'); end;
    [Test] procedure FilledByFilter() var S: Record "Stamped"; begin S.SetFilter(At, '<%1', CurrentDateTime); if S.Count <> 1 then Error('%1', S.Count); end;
    [Test] procedure FilledBySort() var S: Record "Stamped"; begin S.SetCurrentKey(At); S.FindFirst(); end;
    [Test] procedure FilledByQuery() var Q: Query "Ats"; begin Q.Open(); Q.Read(); if Q.At >= CurrentDateTime then Error('later'); end;
    [Test] procedure FilledByFlowField() var H: Record "Head"; begin H.Get(1); H.CalcFields(Latest); if H.Latest >= CurrentDateTime then Error('later'); end;
    [Test] procedure OtherField() var S: Record "Stamped"; begin S.Get(1); if S.Id <> 1 then Error('id'); end;
}
"#;

fn stamped(test: &str) -> TestResult {
    let apps = vec![app("test", &[], STAMPED.to_string())];
    result_of(apps, vec![al_sema::AppKind::Workspace], test)
}

/// The mark follows the value: every DateTime of the install clock that a test reads from a field.
#[test]
fn a_datetime_of_the_install_clock_is_marked_in_every_field_and_reader() {
    for test in [
        "ModifiedAt",
        "ModifiedAtByFilter",
        "Filled",
        "FilledByFilter",
        "FilledBySort",
        "FilledByQuery",
        "FilledByFlowField",
    ] {
        passes_marked(&stamped(test));
    }
    let other = stamped("OtherField");
    assert_eq!(other.outcome, Outcome::Pass);
    assert_eq!(other.assumptions, vec![]);
}

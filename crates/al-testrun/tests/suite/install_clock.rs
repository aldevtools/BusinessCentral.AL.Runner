//! `SystemCreatedAt` of an install row, read by a record's own field in a test session, answers a time before the Login
//! Datetime and passes assumption `install-row-created-at` (ADR-045 amendment 2026-12-24, al-vm `install_rows.rs`).
//! Nothing else changes: install code, its clock, the stored rows and every other reader are on the run clock.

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
        if CurrentDateTime - B.SystemCreatedAt < 300000 then Error('second %1, now %2', B.SystemCreatedAt, CurrentDateTime);
    end;
    [Test] procedure OtherField() var A: Record "Row"; begin A.Get(1); end;
    [Test] procedure ThroughRef() var A: RecordRef; D: DateTime; begin
        A.Open(50300); A.FindFirst(); D := A.Field(A.SystemCreatedAtNo).Value;
    end;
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

fn passes_clean(r: &TestResult) {
    assert_eq!(r.outcome, Outcome::Pass, "{}", r.test);
    assert_eq!(r.assumptions, vec![], "{}", r.test);
}

fn refused(r: &TestResult, field: &str) {
    match &r.outcome {
        Outcome::NotRun(why) if why.contains(&format!("{field} of a row of Row that install code wrote")) => {}
        o => panic!("{}: {o:?}", r.test),
    }
}

/// An app with one install routine, which keeps what its own clock and stamps read in the row it adds. `Fresh` is a time of
/// the run clock (less than a minute old), `Shifted` one a shifted read answers (5 minutes or more before now).
const ONE: &str = r#"
table 50400 "Kept"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; At; DateTime) { }
        field(3; Tm; Time) { }
        field(4; Txt; Text[50]) { }
        field(5; Seen; DateTime) { }
        field(6; Body; Blob) { }
    }
    keys { key(PK; Id) { } }
}
codeunit 50401 "Keeper"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var R: Record "Kept"; begin
        R.Id := 1; R.At := CurrentDateTime; R.Tm := Time; R.Txt := Format(CurrentDateTime, 0, 9);
        if R.Insert() then;
        R.Get(1); R.Seen := R.SystemCreatedAt; R.Modify();
    end;
}
query 50402 "Stamps" { elements { dataitem(R; "Kept") { column(Created; SystemCreatedAt) { } } } }
table 50403 "Head"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Latest; DateTime) { FieldClass = FlowField; CalcFormula = max("Kept".SystemCreatedAt); }
    }
    keys { key(PK; Id) { } }
}
page 50404 "Kept Card" { PageType = Card; SourceTable = "Kept"; layout { area(Content) { field(Created; Rec.SystemCreatedAt) { } } } }
xmlport 50405 "Kept Out" { schema { textelement(Root) { tableelement(R; "Kept") { fieldelement(Created; R.SystemCreatedAt) { } } } } }
codeunit 50406 "Kept Tests"
{
    Subtype = Test;
    local procedure Fresh(D: DateTime) begin
        if (D = 0DT) or (CurrentDateTime - D >= 60000) then Error('not on the run clock: %1, now %2', D, CurrentDateTime);
    end;
    local procedure Shifted(D: DateTime) begin
        if (D = 0DT) or (CurrentDateTime - D < 300000) then Error('not shifted: %1, now %2', D, CurrentDateTime);
    end;
    [Test] procedure FieldFilterRef() var R: Record "Kept"; F: Record "Kept"; Ref: RecordRef; Read: DateTime; Stored: DateTime; begin
        R.Get(1); Read := R.SystemCreatedAt; Shifted(Read);
        F.SetRange(SystemCreatedAt, Read); if F.Count <> 0 then Error('the filter reads the stored stamp');
        Ref.Open(50400); Ref.FindFirst(); Stored := Ref.Field(Ref.SystemCreatedAtNo).Value; Fresh(Stored);
        F.SetRange(SystemCreatedAt, Stored); if F.Count <> 1 then Error('filter %1', F.Count);
    end;
    [Test] procedure InstallValues() var R: Record "Kept"; begin
        R.Get(1); Fresh(R.At); Fresh(R.Seen);
        if Time - R.Tm >= 60000 then Error('time %1', R.Tm);
    end;
    [Test] procedure Copies() var R: Record "Kept"; D: DateTime; begin
        R.Get(1); Evaluate(D, R.Txt, 9); Fresh(D); Fresh(CreateDateTime(Today, R.Tm));
    end;
    [Test] procedure Sorted() var R: Record "Kept"; begin R.SetCurrentKey(SystemCreatedAt); R.FindFirst(); Fresh(R.At); end;
    [Test] procedure Filtered() var R: Record "Kept"; begin R.SetFilter(SystemCreatedAt, '>%1', CurrentDateTime - 60000); if R.Count <> 1 then Error('%1', R.Count); end;
    [Test] procedure Tested() var R: Record "Kept"; begin R.Get(1); R.TestField(SystemCreatedAt); end;
    [Test] procedure Ref() var Ref: RecordRef; begin Ref.Open(50400); Ref.FindFirst(); Fresh(Ref.Field(Ref.SystemCreatedAtNo).Value); end;
    [Test] procedure Queried() var Q: Query "Stamps"; begin Q.Open(); Q.Read(); Fresh(Q.Created); end;
    [Test] procedure Summed() var H: Record "Head"; begin H.Id := 1; H.Insert(); H.CalcFields(Latest); Fresh(H.Latest); end;
    [Test] procedure Paged() var P: TestPage "Kept Card"; begin P.OpenView(); Fresh(P.Created.AsDateTime()); end;
    [Test] procedure Exported() var R: Record "Kept"; O: OutStream; I: InStream; Line: Text; All: Text; D: DateTime; begin
        R.Get(1); R.Body.CreateOutStream(O); Xmlport.Export(50405, O); R.Body.CreateInStream(I);
        while not I.EOS do begin I.ReadText(Line); All += Line; end;
        All := CopyStr(All, StrPos(All, '<Created>') + 9);
        Evaluate(D, CopyStr(All, 1, StrPos(All, '<') - 1)); Fresh(D);
    end;
    [Test] procedure Changed() var R: Record "Kept"; begin R.Get(1); R.At := 0DT; R.Modify(); R.Get(1); Fresh(R.SystemCreatedAt); end;
    [Test] procedure Temporary() var R: Record "Kept"; T: Record "Kept" temporary; begin
        R.Get(1); T := R; T.Insert(); T.Get(1); Fresh(T.SystemCreatedAt);
    end;
    [Test] procedure ModifiedAt() var R: Record "Kept"; begin R.Get(1); Fresh(R.SystemModifiedAt); end;
    [Test] procedure Added() var R: Record "Kept"; begin R.Id := 9; R.Insert(); R.Get(9); Fresh(R.SystemCreatedAt); end;
}
"#;

fn one(test: &str) -> TestResult {
    result_of(
        vec![app("test", &[], ONE.into())],
        vec![al_sema::AppKind::Workspace],
        test,
    )
}

/// The record's own field read is shifted and marked; a filter and FieldRef.Value of the same row read the stored stamp
/// (the limit the assumption entry names).
#[test]
fn the_field_read_is_shifted_and_marked_and_filter_and_fieldref_read_the_stored_stamp() {
    passes_marked(&one("FieldFilterRef"));
}

#[test]
fn install_code_reads_its_own_clock_and_stamps_as_on_main() {
    passes_clean(&one("InstallValues"));
}

#[test]
fn a_time_or_text_copy_of_the_install_clock_is_main_s_value_and_clean() {
    passes_clean(&one("Copies"));
}

#[test]
fn the_other_readers_of_the_stamp_answer_as_on_main_and_carry_no_mark() {
    for test in [
        "Sorted", "Filtered", "Tested", "Ref", "Queried", "Summed", "Paged", "Exported", "Added",
    ] {
        passes_clean(&one(test));
    }
}

#[test]
fn created_at_of_a_row_the_test_modified_is_main_s() {
    passes_clean(&one("Changed"));
}

#[test]
fn created_at_of_a_temporary_copy_is_main_s() {
    passes_clean(&one("Temporary"));
}

#[test]
fn modified_at_of_an_install_row_is_main_s() {
    passes_clean(&one("ModifiedAt"));
}

/// Two routines: a row of each, a Login Datetime read from Active Session.
const LOGIN: &str = r#"
table 50410 "Logged" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50411 "Log One" { Subtype = Install; trigger OnInstallAppPerCompany() var R: Record "Logged"; begin R.Id := 1; if R.Insert() then; end; }
codeunit 50412 "Log Two" { Subtype = Install; trigger OnInstallAppPerCompany() var R: Record "Logged"; begin R.Id := 2; if R.Insert() then; end; }
codeunit 50413 "Login Tests"
{
    Subtype = Test;
    local procedure Before() var A: Record "Logged"; B: Record "Logged"; S: Record "Active Session"; begin
        A.Get(1); B.Get(2); S.Get(ServiceInstanceId(), SessionId());
        if A.SystemCreatedAt > B.SystemCreatedAt then Error('order %1 %2', A.SystemCreatedAt, B.SystemCreatedAt);
        if S."Login Datetime" - B.SystemCreatedAt < 300000 then Error('row %1, login %2', B.SystemCreatedAt, S."Login Datetime");
    end;
    [Test] procedure BeforeLogin() begin Before(); Sleep(90000000); end;
}
codeunit 50414 "Later Login Tests"
{
    Subtype = Test;
    [Test] procedure BeforeLaterLogin() var A: Record "Logged"; S: Record "Active Session"; begin
        A.Get(2); S.Get(ServiceInstanceId(), SessionId());
        if S."Login Datetime" - A.SystemCreatedAt < 300000 then Error('row %1, login %2', A.SystemCreatedAt, S."Login Datetime");
    end;
}
"#;

#[test]
fn created_at_of_an_install_row_is_five_minutes_or_more_before_the_login() {
    passes_marked(&result_with_platform(LOGIN, "BeforeLogin"));
}

#[test]
fn install_code_longer_than_the_lead_is_older_than_the_login() {
    let long = LOGIN.replace(
        "R.Id := 1; if R.Insert() then;",
        "R.Id := 1; if R.Insert() then; Sleep(46800000);",
    );
    assert_ne!(long, LOGIN);
    passes_marked(&result_with_platform(&long, "BeforeLogin"));
}

#[test]
fn each_codeunit_of_a_run_sees_the_install_rows_before_its_own_login() {
    let today = run_clock_start(SystemClock::wall());
    for start in [today, today - 86_400_000] {
        let opts = RunOptions {
            run_clock: Some(RunClock::At(start)),
            ..Default::default()
        };
        let rt = CorpusRuntime::try_run_suites_with(
            platform_apps(LOGIN),
            vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
            &[Manifest::default(), Manifest::default()],
            &Default::default(),
            None,
            Default::default(),
            &[SuiteRun::everything()],
            &opts,
        )
        .expect("runs");
        for test in ["BeforeLogin", "BeforeLaterLogin"] {
            passes_marked(rt.results().iter().find(|t| t.test == test).expect("the test ran"));
        }
    }
}

/// The result of `test` of the app `src`, with the platform `System` app, which declares `Active Session`.
fn result_with_platform(src: &str, test: &str) -> TestResult {
    result_of(
        platform_apps(src),
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        test,
    )
}

fn platform_apps(src: &str) -> Vec<al_sema::workspace::AppSource> {
    let system = al_deps::package::read_package(&std::fs::read(al_testfiles::system_app()).expect("System.app"))
        .expect("System.app reads")
        .1;
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    vec![
        app("test", &[platform], src.into()),
        al_sema::workspace::AppSource {
            id: platform.into(),
            name: "System".into(),
            dependencies: vec![],
            files: system,
        },
    ]
}

#[test]
fn created_at_of_rows_two_routines_add_with_a_checked_insert_is_served_and_marked() {
    passes_marked(&with(CHECKED, CHECKED, "", "RunOrder"));
}

#[test]
fn a_test_that_does_not_read_the_stamp_is_a_clean_pass() {
    passes_clean(&with(CHECKED, CHECKED, "", "OtherField"));
}

/// FieldRef.Value and the other two fields of the same rows stay as on main: refused where two routines write the table.
#[test]
fn the_other_readers_and_fields_of_a_table_two_routines_write_stay_refused() {
    refused(&with(CHECKED, CHECKED, "", "ThroughRef"), "SystemCreatedAt");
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

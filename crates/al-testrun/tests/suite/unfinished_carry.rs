//! A codeunit whose rows stay (`RequiredTestIsolation = Disabled` on the TestRunnerHub, or a test runner codeunit's
//! `TestIsolation = Disabled`) and that stopped here before its end: BC ran the rest, so every table and store that the
//! rest can change is not known, and a later codeunit that reads one is not run. What the rest can change includes what
//! no test method of the codeunit names: the triggers of its test runner codeunit and the data sources of its data-driven tests.
//! Isolated storage and the number sequences count when the codeunit changed one of them here or its known reach changes one.
//! When neither is so and a part of the reach is not known, they stay as they were: main's answer, not measured.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestRunner};

fn run(src: &str, bc: Option<&str>, opts: &RunOptions) -> Vec<(String, Outcome)> {
    let target = bc.map(|v| al_version::Target::for_bc(al_version::BcVersion::parse(v).unwrap()));
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        target.as_ref(),
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    );
    let results = rt.results().iter();
    results.map(|r| (r.test.clone(), r.outcome.clone())).collect()
}

/// The TestRunnerHub route.
fn hub() -> RunOptions {
    RunOptions {
        required_isolation: true,
        strict_order: true,
        ..Default::default()
    }
}

fn outcome<'a>(o: &'a [(String, Outcome)], test: &str) -> &'a Outcome {
    let found = o.iter().find(|(name, _)| name.starts_with(test));
    &found.unwrap_or_else(|| panic!("no {test} in {o:?}")).1
}

/// `test` was not run because of what "Stops Early" left.
fn held_back(o: &[(String, Outcome)], test: &str) -> bool {
    matches!(outcome(o, test), Outcome::NotRun(why) if why.contains("Stops Early"))
}

/// What a runner that reads its test codeunit from a "Test Method Line" row needs of the Test Runner app.
const TEST_RUNNER_APP: &str = r#"
table 130450 "Test Method Line"
{
    fields
    {
        field(1; "Test Suite"; Code[10]) { }
        field(2; "Line No."; Integer) { AutoIncrement = true; }
        field(3; "Line Type"; Option) { OptionMembers = "Codeunit","Function"; }
        field(4; "Test Codeunit"; Integer) { }
        field(5; Name; Text[128]) { }
        field(6; "Function"; Text[128]) { }
        field(7; Run; Boolean) { }
        field(8; Result; Option) { OptionMembers = " ",Failure,Success,Skipped; }
        field(10; "Start Time"; DateTime) { }
        field(11; "Finish Time"; DateTime) { }
        field(12; Level; Integer) { }
    }
    keys { key(PK; "Test Suite", "Line No.") { } }
}
table 130451 "AL Test Suite"
{
    fields { field(1; Name; Code[10]) { } field(8; "Test Runner Id"; Integer) { } }
    keys { key(PK; Name) { } }
}
codeunit 130456 "Test Suite Mgt."
{
    procedure RunNextTest(var TestMethodLine: Record "Test Method Line"): Boolean
    var
        Suite: Record "AL Test Suite";
    begin
        Suite.Get(TestMethodLine."Test Suite");
        TestMethodLine.Reset();
        TestMethodLine.SetRange("Test Suite", Suite.Name);
        TestMethodLine.SetRange("Line Type", TestMethodLine."Line Type"::Codeunit);
        if not TestMethodLine.FindFirst() then
            exit(false);
        Codeunit.Run(Suite."Test Runner Id", TestMethodLine);
        exit(true);
    end;
}
"#;

// The writes of a runner's triggers are committed and survive its isolation (ADR-066 probe P4, corpus:"LT RP Reader").
// The second test of "Stops Early" stops here (a language id refused at run time). A table that the
// tests only read counts: no reach names all that a runner runs. A table that only the runner's trigger names keeps main's
// answer, its reader runs (runner issue 12194).
#[test]
fn a_table_that_only_the_trigger_of_a_disabled_runner_names_keeps_its_reader_after_a_stop() {
    let src = r#"
table 50900 "UC Log" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50901 "UC Only Read" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50902 "UC Quiet" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
codeunit 50900 "UC Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    TestIsolation = Disabled;
    trigger OnRun()
    begin
        Codeunit.Run(Rec."Test Codeunit");
    end;
    trigger OnAfterTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; Permissions: TestPermissions; Success: Boolean)
    var
        Log: Record "UC Log";
    begin
        if (FunctionName <> 'Stops') or not Success then exit;
        Log.K := 'AFTER';
        Log.Insert();
    end;
}
codeunit 50901 "Stops Early"
{
    Subtype = Test;
    [Test] procedure Reads() var R: Record "UC Only Read"; begin if not R.IsEmpty() then Error('rows'); end;
    [Test] procedure Stops() begin GlobalLanguage(-5); end;
}
codeunit 50902 "UC First Reader"
{
    Subtype = Test;
    [Test] procedure LogReader() var L: Record "UC Log"; begin if not L.IsEmpty() then Error('rows'); end;
}
codeunit 50903 "UC Only Read Reader"
{
    Subtype = Test;
    [Test] procedure OnlyReadReader() var R: Record "UC Only Read"; begin if not R.IsEmpty() then Error('rows'); end;
}
codeunit 50904 "UC Quiet Reader"
{
    Subtype = Test;
    [Test] procedure QuietReader() var Q: Record "UC Quiet"; begin if not Q.IsEmpty() then Error('rows'); end;
}
"#;
    let o = run(
        &format!("{TEST_RUNNER_APP}{src}"),
        None,
        &RunOptions {
            isolation: Some(TestIsolation::Disabled),
            test_runner: TestRunner::Codeunit(50900),
            strict_order: true,
            ..Default::default()
        },
    );
    assert_eq!(outcome(&o, "Reads"), &Outcome::Pass, "{o:?}");
    assert!(matches!(outcome(&o, "Stops"), Outcome::NotRun(_)), "{o:?}");
    // "Stops" leaves the log as it was, and no test names it.
    assert_eq!(outcome(&o, "LogReader"), &Outcome::Pass, "{o:?}");
    assert!(held_back(&o, "OnlyReadReader"), "{o:?}");
    assert_eq!(outcome(&o, "QuietReader"), &Outcome::Pass, "{o:?}");
}

// "First" of "Stops Early" ran to its end, but from a table that "Writes Before" left unknown: on BC it can have taken the
// other branch. So what it can change counts too, by a record and by a `RecordRef`.
#[test]
fn a_test_before_the_stop_that_read_something_unknown_counts() {
    for write in [
        "W.K := 'A'; W.Insert();",
        "Ref.GetTable(W); Ref.Field(1).Value := 'A'; Ref.Insert();",
    ] {
        let src = format!(
            r#"
table 50960 "UC Given" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
table 50961 "UC Written" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
table 50962 "UC Quiet" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50960 "Writes Before"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Gives() var T: Record "UC Given"; begin GlobalLanguage(-5); T.K := 'A'; T.Insert(); end;
}}
codeunit 50961 "Stops Early"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First()
    var T: Record "UC Given"; W: Record "UC Written"; Ref: RecordRef;
    begin
        if not T.IsEmpty() then begin {write} end;
    end;
    [Test] procedure Second() begin Error('stop'); end;
}}
codeunit 50962 "UC Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsWritten() var W: Record "UC Written"; begin if not W.IsEmpty() then Error('rows'); end;
}}
codeunit 50963 "UC Quiet Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsQuiet() var Q: Record "UC Quiet"; begin if not Q.IsEmpty() then Error('rows'); end;
}}"#
        );
        let o = run(&src, None, &hub());
        assert!(
            matches!(outcome(&o, "ReadsWritten"), Outcome::NotRun(_)),
            "{write}: {o:?}"
        );
        assert_eq!(outcome(&o, "ReadsQuiet"), &Outcome::Pass, "{write}: {o:?}");
    }
}

/// "First" of "Stops Early" ran to its end and writes when `read` holds. `given` is the test of the codeunit before it.
fn reads_a_single_instance_before_the_stop(given: &str, read: &str, strict_order: bool) -> Vec<(String, Outcome)> {
    let src = format!(
        r#"
table 50955 "UC Written" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
table 50956 "UC Quiet" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50954 "UC Held"
{{
    SingleInstance = true;
    var Given: Boolean;
    procedure Put() begin Given := true; end;
    procedure Has(): Boolean begin exit(Given); end;
}}
codeunit 50955 "Gives Before"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Gives() var H: Codeunit "UC Held"; begin {given} end;
}}
codeunit 50956 "Stops Early"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First()
    var H: Codeunit "UC Held"; W: Record "UC Written";
    begin
        if {read} then begin W.K := 'A'; W.Insert(); end;
    end;
    [Test] procedure Second() begin GlobalLanguage(-5); end;
}}
codeunit 50957 "UC Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsWritten() var W: Record "UC Written"; begin if not W.IsEmpty() then Error('rows'); end;
}}
codeunit 50958 "UC Quiet Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsQuiet() var Q: Record "UC Quiet"; begin if not Q.IsEmpty() then Error('rows'); end;
}}"#
    );
    let o = run(&src, None, &RunOptions { strict_order, ..hub() });
    assert_eq!(outcome(&o, "First"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "ReadsQuiet"), &Outcome::Pass, "{o:?}");
    o
}

// BC keeps a single instance for the whole session. In the strict order "First" finds the one that "Gives Before" left
// before it stopped, which is not BC's.
#[test]
fn a_test_before_the_stop_that_read_a_single_instance_after_a_stopped_codeunit_counts() {
    let o = reads_a_single_instance_before_the_stop("GlobalLanguage(-5); H.Put();", "H.Has()", true);
    assert!(held_back(&o, "ReadsWritten"), "{o:?}");
}

// The default order gives every codeunit fresh single instances (ADR-070), so "First" finds none that an earlier codeunit can
// have left, whether that one stopped or passed. A run that reads no single instance, or one that nothing before it can
// write, did what BC's did.
#[test]
fn a_test_before_the_stop_that_read_a_single_instance_an_earlier_codeunit_can_write_counts() {
    for given in ["GlobalLanguage(-5); H.Put();", "H.Put();"] {
        let o = reads_a_single_instance_before_the_stop(given, "H.Has()", false);
        assert!(held_back(&o, "ReadsWritten"), "{given}: {o:?}");
        let o = reads_a_single_instance_before_the_stop(given, "not W.IsEmpty()", false);
        assert_eq!(outcome(&o, "ReadsWritten"), &Outcome::Pass, "{given}: {o:?}");
    }
    let o = reads_a_single_instance_before_the_stop("if H.Has() then;", "H.Has()", false);
    assert_eq!(outcome(&o, "ReadsWritten"), &Outcome::Pass, "{o:?}");
}

// The same after a refused step: the OnRun trigger of "Writes Before" was refused, so "First" read a table that a refused
// run filled. It ran flagged, and "Stops Early" has what it can change left unknown.
#[test]
fn a_test_before_the_stop_that_read_what_a_refused_step_left_counts() {
    let src = r#"
table 50965 "UC Given" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50966 "UC Written" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50967 "UC Quiet" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
codeunit 50965 "Writes Before"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    trigger OnRun() begin GlobalLanguage(-5); end;
    [Test] procedure Gives() var T: Record "UC Given"; begin T.K := 'A'; T.Insert(); end;
}
codeunit 50966 "Stops Early"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First()
    var T: Record "UC Given"; W: Record "UC Written";
    begin
        if T.IsEmpty() then begin W.K := 'A'; W.Insert(); end;
    end;
    [Test] procedure Second() begin GlobalLanguage(-5); end;
}
codeunit 50967 "UC Reader"
{
    Subtype = Test;
    [Test] procedure ReadsWritten() var W: Record "UC Written"; begin if not W.IsEmpty() then Error('rows'); end;
}
codeunit 50968 "UC Quiet Reader"
{
    Subtype = Test;
    [Test] procedure ReadsQuiet() var Q: Record "UC Quiet"; begin if not Q.IsEmpty() then Error('rows'); end;
}"#;
    let o = run(src, None, &hub());
    assert_eq!(outcome(&o, "First"), &Outcome::Pass, "{o:?}");
    assert!(held_back(&o, "ReadsWritten"), "{o:?}");
    assert_eq!(outcome(&o, "ReadsQuiet"), &Outcome::Pass, "{o:?}");
}

// A Rename rewrites the related rows itself. That counts as well for a codeunit that stopped in its OnRun trigger, before its
// tests, with a known reach and with one that is not known.
#[test]
fn a_rename_of_a_codeunit_that_was_not_run_as_a_whole_counts_for_the_related_table() {
    for more in ["", "Codeunit.Run(Id);"] {
        let src = format!(
            r#"
table 50970 "UC Parent" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
table 50971 "UC Related" {{ fields {{ field(1; K; Code[20]) {{ }} field(2; P; Code[20]) {{ TableRelation = "UC Parent"; }} }} keys {{ key(PK; K) {{ }} }} }}
table 50972 "UC Quiet" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50970 "Stops Early"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;
    trigger OnRun() begin Error('stopped'); end;
    [Test] procedure Renames() var P: Record "UC Parent"; Id: Integer; begin {more} P.Get('A'); P.Rename('N'); end;
}}
codeunit 50971 "UC Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsRelated() var R: Record "UC Related"; begin if not R.IsEmpty() then Error('rows'); end;
}}
codeunit 50972 "UC Quiet Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsQuiet() var Q: Record "UC Quiet"; begin if not Q.IsEmpty() then Error('rows'); end;
}}"#
        );
        let o = run(&src, None, &hub());
        assert!(held_back(&o, "ReadsRelated"), "{more}: {o:?}");
        assert_eq!(outcome(&o, "ReadsQuiet"), &Outcome::Pass, "{more}: {o:?}");
    }
}

/// "Stops Early" (`properties`) stops before its first change of a store; the rest sets a key and starts a session whose
/// company open runs `opened`. `before`: a codeunit before it.
fn stops_before_a_session(before: &str, properties: &str, opened: &str) -> Vec<(String, Outcome)> {
    let src = format!(
        r#"
table 50980 "UC Plain" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50980 "UC Session" {{ trigger OnRun() begin end; }}
codeunit 50981 "UC Opened"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var N: BigInteger;
    begin
        if CurrentClientType() <> ClientType::Background then exit;
        {opened}
    end;
}}
{before}
codeunit 50983 "Stops Early"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    {properties}
    [Test] procedure Stops()
    var Id: Integer;
    begin
        GlobalLanguage(-5);
        IsolatedStorage.Set('UCKEY', 'v', DataScope::Module);
        StartSession(Id, Codeunit::"UC Session");
    end;
}}
codeunit 50984 "UC Isolated Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsIsolated() begin if IsolatedStorage.Contains('UCKEY', DataScope::Module) then Error('kept'); end;
}}
codeunit 50985 "UC Sequence Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsSequence() begin if NumberSequence.Exists('UCSEQ', false) then Error('kept'); end;
}}"#
    );
    let o = run(&src, None, &hub());
    assert!(matches!(outcome(&o, "Stops"), Outcome::NotRun(_)), "{o:?}");
    o
}

/// A codeunit that leaves a row and changes no store.
const LEAVES_A_ROW: &str = r#"
codeunit 50982 "UC Before"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;
    [Test] procedure Leaves() var P: Record "UC Plain"; begin P.K := 'A'; P.Insert(); end;
}"#;

// Runner 130450 takes back what a test sets in isolated storage, so a rest that only sets a key there holds no reader back,
// also when a company open it can have missed can set one: nothing here changed a store.
#[test]
fn a_key_the_rest_can_set_on_runner_130450_holds_no_reader_back() {
    let sets_one = "IsolatedStorage.Set('UCOPENED', 'v', DataScope::Module);";
    // Without an open that changes a store too.
    for (before, opened) in [("", sets_one), (LEAVES_A_ROW, sets_one), ("", "")] {
        let o = stops_before_a_session(before, "trigger OnRun() begin end;", opened);
        for t in ["ReadsIsolated", "ReadsSequence"] {
            assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
        }
    }
}

// The rest can set a key, which holds isolated storage back. That is no change made here, so the sequence that only a
// company open can draw from stays known.
#[test]
fn a_store_the_rest_only_can_change_does_not_hold_back_the_other_one() {
    for before in ["", LEAVES_A_ROW] {
        let opened = "if NumberSequence.Exists('UCSEQ', false) then N := NumberSequence.Next('UCSEQ', false);";
        let o = stops_before_a_session(before, "TestPermissions = Disabled;", opened);
        assert!(held_back(&o, "ReadsIsolated"), "{o:?}");
        assert_eq!(outcome(&o, "ReadsSequence"), &Outcome::Pass, "{o:?}");
    }
}

// BC calls the data source of a data-driven test (`ListTestCases`, then `GetTestCase` for each case) before its cases
// run. "Stops Early" only reads two tables that the source writes and does not name the third. A source that writes is not run here.
#[test]
fn what_a_data_source_can_write_after_a_stop_is_not_known() {
    let src = r#"
interface ITestContext { }
interface ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text];
    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext;
}
table 50910 "UC Listed" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50911 "UC Got" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50912 "UC Quiet" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50913 "UC Source Only" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
codeunit 50910 "UC Case" implements ITestContext { }
codeunit 50911 "UC Source" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var L: Record "UC Listed"; S: Record "UC Source Only"; Cases: List of [Text];
    begin
        L.K := 'LIST';
        L.Insert();
        S.K := 'LIST';
        S.Insert();
        IsolatedStorage.Set('UCLISTED', 'v', DataScope::Module);
        Cases.Add('one');
        exit(Cases);
    end;
    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var G: Record "UC Got"; TestCase: Codeunit "UC Case";
    begin
        G.K := 'GET';
        G.Insert();
        exit(TestCase);
    end;
}
codeunit 50912 "Stops Early"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Reads()
    var L: Record "UC Listed"; G: Record "UC Got"; Q: Record "UC Quiet";
    begin
        if not L.IsEmpty() or not G.IsEmpty() or not Q.IsEmpty() then Error('rows');
        NumberSequence.Insert('UCSEQ', 1, 1, false);
    end;
    [TestDataSource(50911, 'Set')] procedure Rows(Context: Interface ITestContext) begin end;
}
codeunit 50913 "UC First Reader"
{
    Subtype = Test;
    [Test] procedure ReadsListed() var L: Record "UC Listed"; begin if not L.IsEmpty() then Error('rows'); end;
}
codeunit 50914 "UC Got Reader"
{
    Subtype = Test;
    [Test] procedure ReadsGot() var G: Record "UC Got"; begin if not G.IsEmpty() then Error('rows'); end;
}
codeunit 50915 "UC Quiet Reader"
{
    Subtype = Test;
    [Test] procedure ReadsQuiet() var Q: Record "UC Quiet"; begin if not Q.IsEmpty() then Error('rows'); end;
}
codeunit 50917 "UC Source Only Reader"
{
    Subtype = Test;
    [Test] procedure ReadsSourceOnly() var S: Record "UC Source Only"; begin if not S.IsEmpty() then Error('rows'); end;
}
codeunit 50916 "UC Store Reader"
{
    Subtype = Test;
    [Test] procedure ReadsStore() begin if IsolatedStorage.Contains('UCLISTED', DataScope::Module) then Error('kept'); end;
}
"#;
    let o = run(src, Some("29.0"), &hub());
    assert_eq!(outcome(&o, "Reads"), &Outcome::Pass, "{o:?}");
    assert!(matches!(outcome(&o, "Rows"), Outcome::NotRun(_)), "{o:?}");
    for t in ["ReadsListed", "ReadsGot", "ReadsStore"] {
        assert!(held_back(&o, t), "{t}: {o:?}");
    }
    // No test names the table of "ReadsSourceOnly": main's answer. Not BC's, where the rest of the codeunit ran and its data
    // source wrote the row.
    for t in ["ReadsQuiet", "ReadsSourceOnly"] {
        assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
    }
}

/// The platform tables of the cases below, with the fields they use.
const PLATFORM_TABLES: &str = r#"
table 2000000006 Company { DataPerCompany = false; fields { field(1; Name; Text[30]) { } } keys { key(PK; Name) { } } }
table 2000000053 "Access Control" { DataPerCompany = false; fields { field(1; "User Security ID"; Guid) { } field(2; "Role ID"; Code[20]) { } } keys { key(PK; "User Security ID", "Role ID") { } } }
table 2000000068 "Record Link" { DataPerCompany = false; fields { field(1; "Link ID"; Integer) { } field(2; "Record ID"; RecordId) { } } keys { key(PK; "Link ID") { } } }
table 2000000083 "Tenant Profile Setting" { DataPerCompany = false; fields { field(1; "App ID"; Guid) { } field(2; "Profile ID"; Code[30]) { } } keys { key(PK; "App ID", "Profile ID") { } } }
table 2000000120 User { DataPerCompany = false; fields { field(1; "User Security ID"; Guid) { } } keys { key(PK; "User Security ID") { } } }
table 2000000121 "User Property" { DataPerCompany = false; fields { field(1; "User Security ID"; Guid) { } } keys { key(PK; "User Security ID") { } } }
table 2000000165 "Tenant Permission Set" { DataPerCompany = false; fields { field(1; "App ID"; Guid) { } field(2; "Role ID"; Code[20]) { } } keys { key(PK; "App ID", "Role ID") { } } }
table 2000000166 "Tenant Permission" { DataPerCompany = false; fields { field(1; "Role ID"; Code[20]) { } } keys { key(PK; "Role ID") { } } }
table 2000000178 "All Profile" { DataPerCompany = false; fields { field(1; Scope; Option) { OptionMembers = System,Tenant; } field(2; "App ID"; Guid) { } field(3; "Profile ID"; Code[30]) { } } keys { key(PK; Scope, "App ID", "Profile ID") { } } }
table 2000000187 "Tenant Profile Page Metadata" { DataPerCompany = false; fields { field(1; "Profile ID"; Code[30]) { } } keys { key(PK; "Profile ID") { } } }
table 2000000196 "Object Options" { DataPerCompany = false; fields { field(1; "Parameter Name"; Text[128]) { } } keys { key(PK; "Parameter Name") { } } }
table 2000000201 "NAV App Setting" { DataPerCompany = false; fields { field(1; "App ID"; Guid) { } } keys { key(PK; "App ID") { } } }
table 2000000184 "Tenant Media" { DataPerCompany = false; fields { field(1; ID; Guid) { } } keys { key(PK; ID) { } } }
table 50921 "UC Media" { fields { field(1; K; Code[20]) { } field(2; M; Media) { } } keys { key(PK; K) { } } }
table 50920 "UC Plain" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50922 "UC Child" { fields { field(1; K; Code[20]) { } field(2; P; Code[20]) { TableRelation = "UC Plain"; } } keys { key(PK; K) { } } }
report 50920 "UC Report" { ProcessingOnly = true; }
"#;

// The runtime writes rows of other tables itself along with some writes and calls of AL (al-vm `also_written.rs`, one case per
// line). The Disabled codeunit only reads such a table and stops before the write, so its later reader is not run. A write
// of the same table that takes no other table along leaves the reader running, and so does one of a temporary record.
// Where the stopped codeunit does not name the table, its reader runs: main's answer, which is not measured and is BC's
// only when BC stops there too.
#[test]
fn a_table_the_runtime_writes_itself_after_a_stop_is_not_known() {
    let cases = [
        ("User", "User Property", "W.Insert();", true),
        ("User", "User Property", "W.Modify();", true),
        ("User", "User Property", "W.Delete();", true),
        ("User", "Access Control", "W.DeleteAll();", true),
        ("User", "Access Control", "W.Insert();", false),
        ("User temporary", "User Property", "W.Insert();", false),
        ("Company", "UC Plain", "W.Delete();", true),
        ("Company", "UC Plain", "W.Rename('N');", true),
        ("Company", "UC Plain", "W.Insert();", false),
        ("Company", "User Property", "W.Delete();", false),
        ("UC Plain", "Record Link", "W.Rename('N');", true),
        ("UC Plain", "Record Link", "W.Modify();", false),
        ("UC Plain", "UC Child", "W.Rename('N');", true),
        ("UC Plain", "UC Child", "W.Modify();", false),
        (
            "All Profile",
            "Tenant Profile Page Metadata",
            "W.Rename(1, W.\"App ID\", 'N');",
            true,
        ),
        ("Tenant Profile Setting", "All Profile", "W.Insert();", true),
        ("Tenant Permission Set", "Tenant Permission", "W.Delete();", true),
        ("Tenant Permission Set", "Tenant Permission", "W.Insert();", false),
        ("UC Media", "Tenant Media", "W.Delete();", true),
        ("UC Media", "Tenant Media", "W.Insert();", false),
        (
            "UC Plain",
            "User Property",
            "Database.SetUserPassword(CreateGuid(), 'x');",
            true,
        ),
        ("User", "UC Plain", "CopyCompany('A', 'B');", true),
        (
            "UC Plain",
            "NAV App Setting",
            "C.Get('http://nowhere.invalid', Response);",
            true,
        ),
        ("UC Plain", "Object Options", "Report.RunModal(50920);", true),
    ];
    let mut wrong = Vec::new();
    for ((written, read, statement, not_known), named) in cases.iter().flat_map(|c| [(*c, true), (*c, false)]) {
        let names = if named { read } else { "UC Plain" };
        let (table, temporary) = match written.strip_suffix(" temporary") {
            Some(table) => (table, " temporary"),
            None => (written, ""),
        };
        let src = format!(
            r#"{PLATFORM_TABLES}
codeunit 50921 "Stops Early"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Stops()
    var
        R: Record "{names}"; P: Record "UC Plain"; W: Record "{table}"{temporary};
        C: HttpClient; Response: HttpResponseMessage;
    begin
        if R.IsEmpty() then;
        P.Get('NONE');
        {statement}
    end;
}}
codeunit 50922 "UC Reader"
{{
    Subtype = Test;
    [Test] procedure Reads() var R: Record "{read}"; begin if R.IsEmpty() then; end;
}}"#
        );
        let o = run(&src, Some("29.0"), &hub());
        assert!(matches!(outcome(&o, "Stops"), Outcome::Fail(_)), "{statement}: {o:?}");
        // A table that the stopped codeunit does not name keeps main's answer: its reader runs.
        let not_known = not_known && (named || read == "UC Plain");
        if held_back(&o, "Reads") != not_known || !not_known && outcome(&o, "Reads") != &Outcome::Pass {
            wrong.push((written, read, statement, named, outcome(&o, "Reads").clone()));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

// "Stops Early" stops before its first change of a store. BC ran the rest, so a store that the rest can change is not
// known, and a store that it can not change stays known.
#[test]
fn a_store_that_the_rest_can_change_first_after_a_stop_is_not_known() {
    let isolated = "IsolatedStorage.Set('UCKEY', 'v', DataScope::Module);";
    let sequence = "NumberSequence.Insert('UCSEQ', 1, 1, false);";
    let cases = [
        (isolated, ["ReadsIsolated"].as_slice(), ["ReadsSequence"].as_slice()),
        (sequence, &["ReadsSequence"], &["ReadsIsolated"]),
        ("P.Insert();", &[], &["ReadsIsolated", "ReadsSequence"]),
    ];
    for (statement, not_known, known) in cases {
        let src = format!(
            r#"
table 50930 "UC Plain" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50931 "Stops Early"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Stops() var P: Record "UC Plain"; begin P.Get('NONE'); {statement} end;
}}
codeunit 50932 "UC Isolated Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsIsolated() begin if IsolatedStorage.Contains('UCKEY', DataScope::Module) then Error('kept'); end;
}}
codeunit 50933 "UC Sequence Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsSequence() begin if NumberSequence.Exists('UCSEQ', false) then Error('kept'); end;
}}"#
        );
        let o = run(&src, None, &hub());
        assert!(matches!(outcome(&o, "Stops"), Outcome::Fail(_)), "{statement}: {o:?}");
        for t in not_known {
            assert!(held_back(&o, t), "{statement} {t}: {o:?}");
        }
        for t in known {
            assert_eq!(outcome(&o, t), &Outcome::Pass, "{statement} {t}: {o:?}");
        }
    }
}

// A test that ran to its end before the first one that did not did on BC what it did here. Only the routines from that
// one on can leave otherwise.
#[test]
fn what_ran_to_its_end_before_the_stop_is_known() {
    let store =
        "IsolatedStorage.Set('UCKEY', 'v', DataScope::Module); IsolatedStorage.Delete('UCKEY', DataScope::Module);";
    let row = "P.K := 'A'; P.Insert(); P.Delete();";
    let draws = "D.Insert();";
    let fails = "Error('no');";
    // Only the subscriber draws the number: main reads it as untouched, and so do we (runner issue 12194).
    let draws_by_event = "D.K := 'DRAW'; D.Insert();";
    let cases = [
        (store, fails, "ReadsStore", false),
        (fails, store, "ReadsStore", true),
        (row, fails, "ReadsRow", true),
        (fails, row, "ReadsRow", true),
        (draws, fails, "ReadsSequence", false),
        (fails, draws, "ReadsSequence", false),
        (fails, draws_by_event, "ReadsSequence", false),
    ];
    for (first, second, reader, not_known) in cases {
        let src = format!(
            r#"
table 50940 "UC Plain" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
table 50941 "UC Drawing" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50940 "UC Drawer"
{{
    [EventSubscriber(ObjectType::Table, Database::"UC Drawing", 'OnAfterInsertEvent', '', false, false)]
    local procedure Draw(var Rec: Record "UC Drawing")
    var N: BigInteger;
    begin
        if Rec.K = 'DRAW' then N := NumberSequence.Next('UCSEQ', false);
    end;
}}
codeunit 50941 "Stops Early"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First() var P: Record "UC Plain"; D: Record "UC Drawing"; begin {first} end;
    [Test] procedure Second() var P: Record "UC Plain"; D: Record "UC Drawing"; begin {second} end;
}}
codeunit 50942 "UC Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsStore() begin if IsolatedStorage.Contains('UCKEY', DataScope::Module) then Error('kept'); end;
}}
codeunit 50943 "UC Row Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsRow() var P: Record "UC Plain"; begin if not P.IsEmpty() then Error('rows'); end;
}}
codeunit 50944 "UC Number Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsSequence() begin if NumberSequence.Exists('UCSEQ', false) then Error('kept'); end;
}}"#
        );
        let o = run(&src, None, &hub());
        assert_eq!(held_back(&o, reader), not_known, "{first} / {second}: {o:?}");
    }
}

// A `RecordRef` write names no table, so a rest with one can write every table a test names, also one that only a test
// before the stop names. BC ran the rest and left the row.
#[test]
fn a_recordref_write_in_the_stopped_test_holds_every_named_table() {
    named_table_is_held_after("[Test] procedure Stops() var Ref: RecordRef; begin GlobalLanguage(-5); WRITE end;");
}

#[test]
fn a_recordref_write_in_a_test_after_the_stop_holds_every_named_table() {
    named_table_is_held_after(
        "[Test] procedure Stops() begin GlobalLanguage(-5); end;
    [Test] procedure Writes() var Ref: RecordRef; begin GlobalLanguage(-5); WRITE end;",
    );
}

/// A test reads "UC Named" and passes, `rest` follows it, and a later codeunit reads the table.
fn named_table_is_held_after(rest: &str) {
    let write = "Ref.Open(Database::\"UC Named\"); Ref.Field(1).Value := 'A'; Ref.Insert();";
    let rest = rest.replace("WRITE", write);
    let src = format!(
        r#"
table 50950 "UC Named" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50950 "Stops Early"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Reads() var R: Record "UC Named"; begin if not R.IsEmpty() then Error('rows'); end;
    {rest}
}}
codeunit 50951 "UC Reader"
{{
    Subtype = Test;
    [Test] procedure ReadsNamed() var R: Record "UC Named"; begin if not R.IsEmpty() then Error('rows'); end;
}}"#
    );
    let o = run(&src, None, &hub());
    assert!(held_back(&o, "ReadsNamed"), "{o:?}");
}

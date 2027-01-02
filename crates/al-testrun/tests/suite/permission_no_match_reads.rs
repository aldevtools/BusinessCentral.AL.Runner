//! al-runner issue 7854: a read whose filter matches no row of a table that has rows, when the session has no Read on the table.
//! Main answers the shape corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins, clean. A read one fact away from it, with the
//! value a cell of corpus PR 2294 or 2329 measures, answers as the cell, flagged; one test per fact value here. A
//! read two facts away, or outside the cells' context, keeps main's refusal. Another company needs `--companies`, so its cell is
//! in the neighbor app `7854-no-match-reads` of runner PR 10879 only.

use super::permission_writes::{BASE, app, run_apps_on_target, run_main_on_target};
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, TestResult};

const DEP: &str = r#"
table 52500 "NR Dep"
{
    fields { field(1; Id; Integer) { } field(2; Blocked; Boolean) { } field(3; "On Posting"; Boolean) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// The first read of Microsoft's "Update Analysis View".UpdateAll (corpus PR 2294, cells U and UK), on a table of its own app.
codeunit 52503 "NR Dep Update"
{
    Permissions = tabledata "NR Dep" = rm;

    procedure NothingToUpdate(OnPosting: Boolean; Level: IsolationLevel): Boolean
    var
        Row: Record "NR Dep";
    begin
        Row.ReadIsolation := Level;
        Row.SetRange(Blocked, false);
        Row.SetRange("On Posting", OnPosting);
        exit(Row.IsEmpty());
    end;
}

table 52501 "NR Dep Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

permissionset 52502 "NR Dep None" { Assignable = true; Permissions = tabledata "NR Dep Other" = R; }
"#;

/// The shape of the pinned read: table "NR Pin" (in `PINNED`), one Integer key, two rows, the filter Id = 100, the set "NR None",
/// read by a local procedure of the test codeunit.
const MAIN: &str = r#"
table 52512 "NR Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

// The table of corpus PR 2294's cells E, F and GI: a Code[10] key and two Booleans outside it.
table 52535 "NR Code"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Blocked; Boolean) { }
        field(3; "On Posting"; Boolean) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The property gives Insert, a right on the data, though not the Read that is asked for.
table 52511 "NR Inherent"
{
    InherentPermissions = I;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 52513 "NR None" { Assignable = true; Permissions = tabledata "NR Other" = R; }
// A second set without a level on "NR Pin" (corpus PR 2294, cell SA).
permissionset 52514 "NR None Two" { Assignable = true; Permissions = tabledata "NR Other" = RI; }
// A set whose only level on "NR Pin" is Insert: no cell.
permissionset 52534 "NR Insert Pin" { Assignable = true; Permissions = tabledata "NR Pin" = I; }

codeunit 52515 "NR Granted"
{
    Permissions = tabledata "NR Pin" = rm;

    procedure FindSetAt(RowId: Integer): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;

    procedure IsEmptyAt(RowId: Integer): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.IsEmpty());
    end;

    procedure FindSetUpdLockAt(RowId: Integer): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.ReadIsolation := IsolationLevel::UpdLock;
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;

    procedure FindSetDescendingAt(RowId: Integer): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.Ascending(false);
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;
}

// The grant r: corpus PR 2318 measures it only on a table with a Code key (cells LR, UR), not on this table.
codeunit 52517 "NR Granted Low R"
{
    Permissions = tabledata "NR Pin" = r;

    procedure FindSetAt(RowId: Integer): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;

    procedure CountAt(RowId: Integer): Integer
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.Count());
    end;
}

// A report has no cell.
report 52522 "NR Granted Report"
{
    ProcessingOnly = true;
    Permissions = tabledata "NR Pin" = rm;

    procedure FindSetAt(RowId: Integer): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;
}

codeunit 52516 "NR Steps"
{
    var
        Mock: Codeunit "Permissions Mock";

    procedure Lower(Role: Code[20])
    begin
        LowerWithRows(Role, 2);
    end;

    procedure LowerWithRows(Role: Code[20]; Rows: Integer)
    var
        Row: Record "NR Pin";
        Inherent: Record "NR Inherent";
        Dep: Record "NR Dep";
        CodeRow: Record "NR Code";
        i: Integer;
    begin
        Row.DeleteAll();
        Inherent.DeleteAll();
        Dep.DeleteAll();
        CodeRow.DeleteAll();
        Mock.Start();
        for i := 1 to Rows do begin
            Row.Id := i;
            Row.Insert();
            Inherent.Id := i;
            Inherent.Insert();
            Dep.Id := i;
            Dep.Insert();
            CodeRow."Code" := CopyStr('R' + Format(i), 1, MaxStrLen(CodeRow."Code"));
            CodeRow.Insert();
        end;
        Mock.Set(Role);
    end;

    procedure Assign(Role: Code[20])
    begin
        Mock.Assign(Role);
    end;

    procedure ExpectDenied(What: Text)
    begin
        Mock.Stop();
        if GetLastErrorText() <> 'Sorry, the current permissions prevented the action. (TableData ' + What + ': main)' then
            Error('text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'DB:ClientReadDenied' then
            Error('code: %1', GetLastErrorCode());
    end;

    procedure Stop()
    begin
        Mock.Stop();
    end;
}

// One fact of the pinned read each, with the value a cell measures.
codeunit 52520 "NR Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NR Steps";

    // Corpus PR 2329, cells RO and RG.
    [Test]
    procedure ThroughRecordRef()
    begin
        Steps.Lower('NR None');
        asserterror RecordRefReads();
        Steps.ExpectDenied('52531 NR Pin Read');
    end;

    // Corpus PR 2329, cell CM.
    [Test]
    procedure GrantedFindSet()
    var
        Granted: Codeunit "NR Granted";
    begin
        Steps.Lower('NR None');
        asserterror Granted.FindSetAt(100);
        Steps.ExpectDenied('52531 NR Pin IndirectRead');
    end;

    [Test]
    procedure GrantedIsEmpty()
    var
        Granted: Codeunit "NR Granted";
    begin
        Steps.Lower('NR None');
        if not Granted.IsEmptyAt(100) then
            Error('not empty');
        Steps.Stop();
    end;

    // Corpus PR 2294, cell E: a Code key, two rows, the filter Code = 'NONE' on the key.
    [Test]
    procedure CodeKeyFilter()
    begin
        Steps.Lower('NR None');
        asserterror CodeFindSet('NONE');
        Steps.ExpectDenied('52535 NR Code Read');
    end;

    // Corpus PR 2294, cell TA; corpus PR 2329, cell DF: the test method itself reads.
    [Test]
    procedure InTestMethod()
    var
        Row: Record "NR Pin";
    begin
        Steps.Lower('NR None');
        Row.SetRange(Id, 100);
        asserterror Row.FindSet();
        Steps.ExpectDenied('52531 NR Pin Read');
    end;

    local procedure FindSetNoMatch()
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, 100);
        Row.FindSet();
    end;

    local procedure CodeFindSet(RowCode: Code[10])
    var
        CodeRow: Record "NR Code";
    begin
        CodeRow.SetRange("Code", RowCode);
        CodeRow.FindSet();
    end;

    local procedure RecordRefReads()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NR Pin");
        Ref.Field(1).SetRange(100);
        if not Ref.IsEmpty() then
            Error('not empty');
        Ref.FindSet();
    end;

    // The read of the pinned cell on a table of a dependency app: main answers it clean.
    [Test]
    procedure DependencyTableInThePinnedShape()
    begin
        Steps.Lower('NR Dep None');
        DependencyIsEmpty();
        Steps.Stop();
    end;

    local procedure DependencyIsEmpty()
    var
        Dep: Record "NR Dep";
    begin
        Dep.SetRange(Id, 100);
        if not Dep.IsEmpty() then
            Error('not empty');
    end;
}

// Each read differs from the pinned one in two facts, in a fact value no cell has, or in a fact main does not ask for but every cell
// has: main's refusal.
codeunit 52521 "NR Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NR Steps";

    // A RecordRef (cells RO and RG) in the test method itself (cells TA and DF): two facts.
    [Test]
    procedure RecordRefInTestMethod()
    var
        Ref: RecordRef;
    begin
        Steps.Lower('NR None');
        Ref.Open(Database::"NR Pin");
        Ref.Field(1).SetRange(100);
        if Ref.FindSet() then;
    end;

    // A codeunit's grant (cell CM) on three rows (cell B): two facts.
    [Test]
    procedure GrantedThreeRows()
    var
        Granted: Codeunit "NR Granted";
    begin
        Steps.LowerWithRows('NR None', 3);
        if Granted.FindSetAt(100) then;
    end;

    // The grant r on this table's Integer key: corpus PR 2318 measures r only with a Code key (cell LR), two facts.
    [Test]
    procedure GrantedLowerROnPinnedTarget()
    var
        Granted: Codeunit "NR Granted Low R";
    begin
        Steps.Lower('NR None');
        if Granted.FindSetAt(100) then;
    end;

    [Test]
    procedure GrantedLowerRCount()
    var
        Granted: Codeunit "NR Granted Low R";
    begin
        Steps.Lower('NR None');
        if Granted.CountAt(100) = 0 then;
    end;

    [Test]
    procedure GrantedReport()
    var
        Reader: Report "NR Granted Report";
    begin
        Steps.Lower('NR None');
        if Reader.FindSetAt(100) then;
    end;

    // One row: no cell.
    [Test]
    procedure OneRow()
    begin
        Steps.LowerWithRows('NR None', 1);
        if FindSetNoMatch() then;
    end;

    // Four rows: no cell.
    [Test]
    procedure FourRows()
    begin
        Steps.LowerWithRows('NR None', 4);
        if FindSetNoMatch() then;
    end;

    // A Code key (cell E) with three rows (cell B): no cell has both.
    [Test]
    procedure CodeKeyThreeRows()
    begin
        Steps.LowerWithRows('NR None', 3);
        if CodeFindSet('NONE') then;
    end;

    // Two Boolean filters read by the test codeunit: only cell G has two filters, read by a codeunit with a grant.
    [Test]
    procedure TwoBooleanFiltersPlainReader()
    begin
        Steps.Lower('NR None');
        if FlagsFindSet(false) then;
    end;

    // No row has "On Posting" = true (cell U).
    [Test]
    procedure DependencyCodeIsEmptyReadUncommitted()
    var
        Update: Codeunit "NR Dep Update";
    begin
        Steps.Lower('NR Dep None');
        if not Update.NothingToUpdate(true, IsolationLevel::ReadUncommitted) then
            Error('a row matched');
    end;

    // Every row matches (cell UK).
    [Test]
    procedure DependencyCodeIsEmptyReadUncommittedMatch()
    var
        Update: Codeunit "NR Dep Update";
    begin
        Steps.Lower('NR Dep None');
        if Update.NothingToUpdate(false, IsolationLevel::ReadUncommitted) then;
    end;

    // No cell reads under UpdLock.
    [Test]
    procedure DependencyCodeIsEmptyUpdLock()
    var
        Update: Codeunit "NR Dep Update";
    begin
        Steps.Lower('NR Dep None');
        if Update.NothingToUpdate(true, IsolationLevel::UpdLock) then;
    end;

    // A Code key, three rows, two Boolean filters and ReadUncommitted: under ReadUncommitted the read answers as under Default.
    [Test]
    procedure CodeKeyBooleanFiltersReadUncommittedThreeRows()
    begin
        Steps.LowerWithRows('NR None', 3);
        if FlagsFindSet(true) then;
    end;

    // An Integer key with Id = 99 (cell C) under ReadUncommitted (cell GI, a Code key with a Boolean filter): as under Default.
    [Test]
    procedure IntegerKeyOtherValueReadUncommitted()
    begin
        Steps.Lower('NR None');
        if FindSetUncommittedAt(99) then;
    end;

    // FindLast through a RecordRef: cells RO and RG measure FindSet and IsEmpty only.
    [Test]
    procedure RecordRefFindLast()
    begin
        Steps.Lower('NR None');
        if RecordRefFindLastAt(100) then;
    end;

    // A RecordRef (cells RO and RG) under ReadIsolation UpdLock: every cell reads with Default (review of PR 10879, round 6, HIGH 2).
    [Test]
    procedure RecordRefUpdLock()
    begin
        Steps.Lower('NR None');
        if RecordRefFindSetAt(100, true, true) then;
    end;

    // A RecordRef in descending order: every cell reads ascending.
    [Test]
    procedure RecordRefDescending()
    begin
        Steps.Lower('NR None');
        if RecordRefFindSetAt(100, false, false) then;
    end;

    // A codeunit's grant (cell CM) under ReadIsolation UpdLock.
    [Test]
    procedure GrantedUpdLock()
    var
        Granted: Codeunit "NR Granted";
    begin
        Steps.Lower('NR None');
        if Granted.FindSetUpdLockAt(100) then;
    end;

    // A codeunit's grant in descending order.
    [Test]
    procedure GrantedDescending()
    var
        Granted: Codeunit "NR Granted";
    begin
        Steps.Lower('NR None');
        if Granted.FindSetDescendingAt(100) then;
    end;

    // The test method reads (cells TA and DF) under ReadIsolation UpdLock.
    [Test]
    procedure InTestMethodUpdLock()
    var
        Row: Record "NR Pin";
    begin
        Steps.Lower('NR None');
        Row.ReadIsolation := IsolationLevel::UpdLock;
        Row.SetRange(Id, 100);
        if Row.FindSet() then;
    end;

    // The test method reads in descending order.
    [Test]
    procedure InTestMethodDescending()
    var
        Row: Record "NR Pin";
    begin
        Steps.Lower('NR None');
        Row.Ascending(false);
        Row.SetRange(Id, 100);
        if Row.FindSet() then;
    end;

    // Corpus PR 2294, cell B: three rows. Measured, not served: a row count of the cells is no limit (round 6, HIGH 1), main's
    // answer. Corpus PR 2376 reads 1, 4 and 20 rows.
    [Test]
    procedure ThreeRows()
    begin
        Steps.LowerWithRows('NR None', 3);
        if FindSetNoMatch() then;
    end;

    // Corpus PR 2294, cell SA: two sets, neither with a level on the table. Measured, not served: a count of sets is no limit until
    // corpus PR 2376 measures three to five sets (round 6, HIGH 1), main's answer.
    [Test]
    procedure TwoSets()
    begin
        Steps.Lower('NR None');
        Steps.Assign('NR None Two');
        if FindSetNoMatch() then;
    end;

    // A set whose level on the table is Insert: no cell.
    [Test]
    procedure SetGrantsInsert()
    begin
        Steps.Lower('NR Insert Pin');
        if FindSetNoMatch() then;
    end;

    // The test method reads (cells TA and DF), on a table outside the cells' context.
    [Test]
    procedure InTestMethodInherentInsert()
    var
        Row: Record "NR Inherent";
    begin
        Steps.Lower('NR None');
        Row.SetRange(Id, 100);
        if Row.FindSet() then;
    end;

    [Test]
    procedure InTestMethodDependencyTable()
    var
        Dep: Record "NR Dep";
    begin
        Steps.Lower('NR Dep None');
        Dep.SetRange(Id, 100);
        if Dep.FindSet() then;
    end;

    [Test]
    procedure InTestMethodSecurityFilteringIgnored()
    var
        Row: Record "NR Pin";
    begin
        Steps.Lower('NR None');
        Row.SecurityFiltering(SecurityFilter::Ignored);
        Row.SetRange(Id, 100);
        if Row.FindSet() then;
    end;

    [Test]
    procedure FindSetWithArgument()
    begin
        Steps.Lower('NR None');
        if FindSetUpdate() then;
    end;

    local procedure FindSetNoMatch(): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, 100);
        exit(Row.FindSet());
    end;

    local procedure CodeFindSet(RowCode: Code[10]): Boolean
    var
        CodeRow: Record "NR Code";
    begin
        CodeRow.SetRange("Code", RowCode);
        exit(CodeRow.FindSet());
    end;

    local procedure FlagsFindSet(Uncommitted: Boolean): Boolean
    var
        CodeRow: Record "NR Code";
    begin
        if Uncommitted then
            CodeRow.ReadIsolation := IsolationLevel::ReadUncommitted;
        CodeRow.SetRange(Blocked, false);
        CodeRow.SetRange("On Posting", true);
        exit(CodeRow.FindSet());
    end;

    local procedure FindSetUncommittedAt(RowId: Integer): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.ReadIsolation := IsolationLevel::ReadUncommitted;
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;

    local procedure RecordRefFindSetAt(RowId: Integer; UpdLock: Boolean; Ascend: Boolean): Boolean
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NR Pin");
        if UpdLock then
            Ref.ReadIsolation := IsolationLevel::UpdLock;
        Ref.Ascending(Ascend);
        Ref.Field(1).SetRange(RowId);
        exit(Ref.FindSet());
    end;

    local procedure RecordRefFindLastAt(RowId: Integer): Boolean
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NR Pin");
        Ref.Field(1).SetRange(RowId);
        exit(Ref.FindLast());
    end;

    local procedure FindSetUpdate(): Boolean
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, 100);
        exit(Row.FindSet(true));
    end;
}
"#;

fn result(test: &str) -> &'static TestResult {
    static RT: std::sync::OnceLock<CorpusRuntime> = std::sync::OnceLock::new();
    RT.get_or_init(|| {
        let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
        run_main_on_target(
            &format!("{MAIN}{PINNED}"),
            &format!("{BASE}{DEP}"),
            &RunOptions::default(),
            Some(&target),
        )
    })
    .results()
    .iter()
    .find(|r| r.test == test)
    .unwrap_or_else(|| panic!("{test} did not run"))
}

/// Main's reason for a no-match read outside its shape.
const MAINS_REASON: &str = "a read other than FindFirst that finds no row on a table that has rows";

#[test]
fn one_measured_fact_away_answers_as_the_cell_flagged() {
    let mut wrong = Vec::new();
    for test in [
        "ThroughRecordRef",
        "GrantedFindSet",
        "GrantedIsEmpty",
        "CodeKeyFilter",
        "InTestMethod",
    ] {
        let r = result(test);
        let ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        if r.outcome != Outcome::Pass || ids != ["read-no-match-without-grant"] {
            wrong.push(format!("{test}: {:?} {ids:?}", r.outcome));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

#[test]
fn two_facts_away_or_outside_the_cells_keeps_mains_refusal() {
    let mut wrong = Vec::new();
    for test in [
        "RecordRefInTestMethod",
        "DependencyCodeIsEmptyUpdLock",
        "RecordRefFindLast",
        "FindSetWithArgument",
        // ReadIsolation and the order in the arms other than the target (round 6, HIGH 2).
        "RecordRefUpdLock",
        "RecordRefDescending",
        "GrantedUpdLock",
        "GrantedDescending",
        "InTestMethodUpdLock",
        "InTestMethodDescending",
    ] {
        match &result(test).outcome {
            Outcome::NotRun(why) if why.contains(MAINS_REASON) => {}
            other => wrong.push(format!("{test}: {other:?}")),
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
    // BC 28.5 denies these (the fixture run as a standalone app); corpus PR 2487 measures the axes. Assumption
    // inherent-permissions-lower-case-letters.
    for test in [
        "GrantedThreeRows",
        "GrantedLowerROnPinnedTarget",
        "GrantedLowerRCount",
        "GrantedReport",
        "OneRow",
        "FourRows",
        "CodeKeyThreeRows",
        "TwoBooleanFiltersPlainReader",
        "SetGrantsInsert",
        "InTestMethodInherentInsert",
        "InTestMethodDependencyTable",
        "InTestMethodSecurityFilteringIgnored",
        "ThreeRows",
        "TwoSets",
    ] {
        let outcome = &result(test).outcome;
        assert!(
            matches!(outcome, Outcome::Fail(why) if why.starts_with("Sorry, ")),
            "{test}: {outcome:?}"
        );
    }
}

/// Under ReadUncommitted a Record variable's no-match read answers as under Default (corpus PR 2294, cells G, GI and U; UK is the
/// control with a matching row).
#[test]
fn read_uncommitted_changes_nothing_for_a_read_without_a_match() {
    let entry = "read-no-match-without-grant";
    let flagged = |r: &TestResult| r.assumptions.iter().any(|a| a.info().id == entry);
    let empty = result("DependencyCodeIsEmptyReadUncommitted");
    assert!(empty.outcome == Outcome::Pass && flagged(empty), "{:?}", empty.outcome);
    for test in [
        "CodeKeyBooleanFiltersReadUncommittedThreeRows",
        "IntegerKeyOtherValueReadUncommitted",
    ] {
        let r = result(test);
        assert!(
            matches!(&r.outcome, Outcome::Fail(why) if why.starts_with("Sorry, ") && why.contains(" Read: "))
                && flagged(r),
            "{test}: {:?}",
            r.outcome
        );
    }
    let matching = &result("DependencyCodeIsEmptyReadUncommittedMatch").outcome;
    assert!(
        matches!(matching, Outcome::Fail(why) if why.contains("(TableData 52500 NR Dep IndirectRead: ")),
        "{matching:?}"
    );
}

/// Two apps under test: "app" holds a table, a set and a codeunit whose Permissions property grants rm on that table; "tests"
/// holds the same three of its own, a codeunit with rm on the table of "app", and the test codeunit.
const APP_X: &str = r#"
table 52550 "NRX Pin" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

table 52551 "NRX Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

permissionset 52552 "NRX None" { Assignable = true; Permissions = tabledata "NRX Other" = R; }

codeunit 52553 "NRX Granted"
{
    Permissions = tabledata "NRX Pin" = rm;

    procedure FindSetAt(RowId: Integer): Boolean
    var
        Row: Record "NRX Pin";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;
}
"#;

const TESTS_X: &str = r#"
table 52540 "NRT Pin" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

table 52541 "NRT Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

permissionset 52542 "NRT None" { Assignable = true; Permissions = tabledata "NRT Other" = R; }

codeunit 52543 "NRT Granted"
{
    Permissions = tabledata "NRT Pin" = rm;

    procedure FindSetAt(RowId: Integer): Boolean
    var
        Row: Record "NRT Pin";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;
}

codeunit 52544 "NRT Granted On X"
{
    Permissions = tabledata "NRX Pin" = rm;

    procedure FindSetAt(RowId: Integer): Boolean
    var
        Row: Record "NRX Pin";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.FindSet());
    end;
}

codeunit 52545 "NRT Apps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    // The granting codeunit, the test codeunit and the table in one app, as in corpus PR 2329, cell CM.
    [Test]
    procedure GrantedCodeunitOfTheTestApp()
    var
        Granted: Codeunit "NRT Granted";
    begin
        Lower('NRT None');
        asserterror Granted.FindSetAt(100);
        Mock.Stop();
        if GetLastErrorText() <> 'Sorry, the current permissions prevented the action. (TableData 52540 NRT Pin IndirectRead: tests)' then
            Error('text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'DB:ClientReadDenied' then
            Error('code: %1', GetLastErrorCode());
    end;

    // The granting codeunit and the table in "app", the test codeunit in "tests": no cell.
    [Test]
    procedure GrantedCodeunitOfAnotherApp()
    var
        Granted: Codeunit "NRX Granted";
    begin
        Lower('NRX None');
        if Granted.FindSetAt(100) then;
    end;

    // The granting codeunit and the test codeunit in "tests", the table in "app": no cell.
    [Test]
    procedure GrantedCodeunitOfTestAppOnOtherAppTable()
    var
        Granted: Codeunit "NRT Granted On X";
    begin
        Lower('NRX None');
        if Granted.FindSetAt(100) then;
    end;

    local procedure Lower(Role: Code[20])
    var
        Row: Record "NRT Pin";
        RowX: Record "NRX Pin";
        i: Integer;
    begin
        Row.DeleteAll();
        RowX.DeleteAll();
        Mock.Start();
        for i := 1 to 2 do begin
            Row.Id := i;
            Row.Insert();
            RowX.Id := i;
            RowX.Insert();
        end;
        Mock.Set(Role);
    end;
}
"#;

/// A granted codeunit reads one fact away from the pinned read (corpus PR 2329, cells CM, CU and CA): in every cell it, the test
/// codeunit and the table are of one app. With two apps under test, another app relation keeps main's refusal.
#[test]
fn a_granted_codeunit_is_served_only_with_the_test_codeunit_and_the_table_of_its_app() {
    let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
    let rt = run_apps_on_target(
        vec![
            (app("tests", &["app", "base"], TESTS_X), al_sema::AppKind::Workspace),
            (app("app", &["base"], APP_X), al_sema::AppKind::Workspace),
            (app("base", &[], BASE), al_sema::AppKind::Dependency),
        ],
        &RunOptions::default(),
        Some(&target),
    );
    let result = |test: &str| {
        rt.results()
            .iter()
            .find(|r| r.test == test)
            .unwrap_or_else(|| panic!("{test} did not run"))
    };
    let same = result("GrantedCodeunitOfTheTestApp");
    let ids: Vec<&str> = same.assumptions.iter().map(|a| a.info().id).collect();
    assert_eq!(
        (&same.outcome, ids),
        (&Outcome::Pass, vec!["read-no-match-without-grant"])
    );
    // BC 28.5 denies these (the fixture run as a standalone app); corpus PR 2487 measures the axes. Assumption
    // inherent-permissions-lower-case-letters.
    for test in ["GrantedCodeunitOfAnotherApp", "GrantedCodeunitOfTestAppOnOtherAppTable"] {
        let outcome = &result(test).outcome;
        assert!(
            matches!(outcome, Outcome::Fail(why) if why.starts_with("Sorry, ")),
            "{test}: {outcome:?}"
        );
    }
}

/// The read of the shape corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins, as `main` answers it: through a parameter, a
/// global, a record a FindFirst positioned, on a table with an inherent Modify, on a table of a dependency app and under a license
/// that limits Read, `main` answers clean, and so does this branch (review of PR 10879, round 4). The read in the test method itself
/// is one fact away from the pinned one: flagged.
#[test]
fn mains_clean_reads_stay_clean() {
    let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
    let run = |license| {
        let opts = RunOptions {
            license,
            ..Default::default()
        };
        run_main_on_target(
            &format!("{MAIN}{PINNED}"),
            &format!("{BASE}{DEP}"),
            &opts,
            Some(&target),
        )
    };
    let outcomes = |rt: &CorpusRuntime, test: &str| {
        let r = rt
            .results()
            .iter()
            .find(|r| r.test == test)
            .unwrap_or_else(|| panic!("{test} did not run"));
        let ids: Vec<&'static str> = r.assumptions.iter().map(|a| a.info().id).collect();
        (r.outcome.clone(), ids)
    };
    let rt = run(None);
    let mut wrong = Vec::new();
    for test in [
        "PinnedIsEmpty",
        "PinnedParameterIsEmpty",
        "PinnedGlobalIsEmpty",
        "PinnedPositionedIsEmpty",
        "PinnedInherentMIsEmpty",
        "DependencyTableInThePinnedShape",
    ] {
        let got = outcomes(&rt, test);
        if got != (Outcome::Pass, vec![]) {
            wrong.push(format!("{test}: {got:?}"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
    assert_eq!(
        outcomes(&rt, "PinnedDirectIsEmpty"),
        (Outcome::Pass, vec!["read-no-match-without-grant"])
    );
    // Masks: 387 is direct Read and Insert, indirect Modify and Delete; 62 is an indirect Read with direct Insert, Modify, Delete
    // and Execute. `main` does not ask the license once the sets deny the read.
    let limits = |table: i64, mask: u32| {
        let bytes = al_host::license::synthetic::file(
            "Synthetic Licensee",
            "1/2/2040",
            &[
                (
                    "TableData",
                    &[(1, table - 1, 31), (table, table, mask), (table + 1, 999999, 31)],
                ),
                ("Codeunit", &[(1, 999999, 31)]),
                ("TableDescription", &[(1, 999999, 31)]),
            ],
        );
        Some(std::sync::Arc::new(
            al_host::license::parse(&bytes).expect("the synthetic license parses"),
        ))
    };
    for (table, mask) in [(52512, 387), (52531, 387), (52531, 62)] {
        let got = outcomes(&run(limits(table, mask)), "PinnedIsEmpty");
        assert_eq!(got, (Outcome::Pass, vec![]), "{table} {mask}");
    }
    // One fact away, the license is part of the cells' context: one that gives Read keeps the flagged answer, one that limits
    // Read keeps main's refusal. 139 is direct Read, Insert and Delete with an indirect Modify: the tests of the codeunit share
    // their rows, so `Seed`'s DeleteAll finds the rows of the test before it and needs a direct Delete.
    let direct = |mask| outcomes(&run(limits(52531, mask)), "PinnedDirectIsEmpty");
    assert_eq!(direct(139), (Outcome::Pass, vec!["read-no-match-without-grant"]));
    match direct(62).0 {
        Outcome::NotRun(why) if why.contains(MAINS_REASON) => {}
        other => panic!("{other:?}"),
    }
}

const PINNED: &str = r#"
codeunit 52530 "NR Pinned"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PinnedIsEmpty()
    var
        Mock: Codeunit "Permissions Mock";
        Row: Record "NR Pin";
    begin
        Row.DeleteAll();
        Mock.Start();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Mock.Set('NR None');
        Op();
        Mock.Stop();
    end;

    // The same read in the test method itself: corpus PR 2329's direct cell, one fact away from the pinned read, so it is flagged.
    [Test]
    procedure PinnedDirectIsEmpty()
    var
        Mock: Codeunit "Permissions Mock";
        Row: Record "NR Pin";
    begin
        Seed(Mock);
        Row.SetRange(Id, 100);
        if not Row.IsEmpty() then
            Error('not empty');
        Mock.Stop();
    end;

    // The same read through a parameter: main answers it clean.
    [Test]
    procedure PinnedParameterIsEmpty()
    var
        Mock: Codeunit "Permissions Mock";
        Row: Record "NR Pin";
    begin
        Seed(Mock);
        OpOn(Row);
        Mock.Stop();
    end;

    // A record that a FindFirst positioned before the set was assigned (corpus PR 2329, cell HP).
    [Test]
    procedure PinnedPositionedIsEmpty()
    var
        Mock: Codeunit "Permissions Mock";
        Row: Record "NR Pin";
    begin
        Row.DeleteAll();
        Mock.Start();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        OpPositioned(Mock);
        Mock.Stop();
    end;

    // The pinned read of a table whose InherentPermissions give Modify.
    [Test]
    procedure PinnedInherentMIsEmpty()
    var
        Mock: Codeunit "Permissions Mock";
        Row: Record "NR Pin M";
    begin
        Row.DeleteAll();
        Mock.Start();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Mock.Set('NR None');
        OpInherentM();
        Mock.Stop();
    end;

    local procedure Op()
    var
        Row: Record "NR Pin";
    begin
        Row.SetRange(Id, 100);
        if not Row.IsEmpty() then
            Error('not empty');
    end;

    local procedure OpPositioned(var Mock: Codeunit "Permissions Mock")
    var
        Row: Record "NR Pin";
    begin
        Row.FindFirst();
        Mock.Set('NR None');
        Row.SetRange(Id, 100);
        if not Row.IsEmpty() then
            Error('not empty');
    end;

    local procedure OpInherentM()
    var
        Row: Record "NR Pin M";
    begin
        Row.SetRange(Id, 100);
        if not Row.IsEmpty() then
            Error('not empty');
    end;

    local procedure OpOn(var Row: Record "NR Pin")
    begin
        Row.SetRange(Id, 100);
        if not Row.IsEmpty() then
            Error('not empty');
    end;

    local procedure Seed(var Mock: Codeunit "Permissions Mock")
    var
        Row: Record "NR Pin";
    begin
        Row.DeleteAll();
        Mock.Start();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Mock.Set('NR None');
    end;
}

// The same read through a global record of the test codeunit: main answers it clean.
codeunit 52532 "NR Pinned Global"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "NR Pin";

    [Test]
    procedure PinnedGlobalIsEmpty()
    var
        Mock: Codeunit "Permissions Mock";
        Seeded: Record "NR Pin";
    begin
        Seeded.DeleteAll();
        Mock.Start();
        Seeded.Id := 1;
        Seeded.Insert();
        Seeded.Id := 2;
        Seeded.Insert();
        Mock.Set('NR None');
        Op();
        Mock.Stop();
    end;

    local procedure Op()
    begin
        Row.SetRange(Id, 100);
        if not Row.IsEmpty() then
            Error('not empty');
    end;
}

table 52531 "NR Pin" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

table 52533 "NR Pin M"
{
    InherentPermissions = M;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;

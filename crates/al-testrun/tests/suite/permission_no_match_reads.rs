//! al-runner issue 7854: a read whose filter matches no row of a table that has rows, when the session has no Read on the table.
//! IsEmpty answers true, FindSet, FindLast, Find('-') and Count are denied (corpus PR 2294, open, `"LT NMR No Match Reads"`; corpus PR 2329, open, for the shapes of the record and of the table).
//! Another company needs `--companies`, so its cells are in the neighbor app `7854-no-match-reads` only.
//! The corpus has the measured cells; here are the shapes without a cell, which refuse, next to one served read of each kind.

use super::permission_writes::{BASE, run_main_on_target};
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, TestResult};

const DEP: &str = r#"
table 52500 "NR Dep"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52501 "NR Dep Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

permissionset 52502 "NR Dep None" { Assignable = true; Permissions = tabledata "NR Dep Other" = R; }
"#;

const MAIN: &str = r#"
table 52510 "NR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Active; Boolean) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// The property gives Insert, so it is an inherent permission on the table, though not the Read that is asked for.
table 52511 "NR Inherent"
{
    InherentPermissions = I;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52512 "NR Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

permissionset 52513 "NR None" { Assignable = true; Permissions = tabledata "NR Other" = R; }
permissionset 52514 "NR Indirect" { Assignable = true; Permissions = tabledata "NR Row" = r; }

codeunit 52515 "NR Granted"
{
    Permissions = tabledata "NR Row" = rm, tabledata "NR Dep" = rm;

    procedure DepCountAt(RowId: Integer): Integer
    var
        Dep: Record "NR Dep";
    begin
        Dep.SetRange(Id, RowId);
        exit(Dep.Count());
    end;

    procedure IsEmptyAt(RowId: Integer): Boolean
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.IsEmpty());
    end;

    procedure CountAt(RowId: Integer): Integer
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.Count());
    end;
}

// The same reads with another grant, and in a procedure of a page (corpus PR 2318).
codeunit 52517 "NR Granted Low R"
{
    Permissions = tabledata "NR Row" = r;

    procedure IsEmptyAt(RowId: Integer): Boolean
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.IsEmpty());
    end;

    procedure CountAt(RowId: Integer): Integer
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.Count());
    end;
}

codeunit 52518 "NR Granted Up R"
{
    Permissions = tabledata "NR Row" = R;

    procedure IsEmptyAt(RowId: Integer): Boolean
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.IsEmpty());
    end;

    procedure CountAt(RowId: Integer): Integer
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.Count());
    end;
}

page 52519 "NR Granted Page"
{
    PageType = Card;
    Permissions = tabledata "NR Row" = rm;
    actions { area(Processing) { action(ReadRows) { trigger OnAction() begin CountAt(100); end; } } }

    procedure IsEmptyAt(RowId: Integer): Boolean
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.IsEmpty());
    end;

    procedure CountAt(RowId: Integer): Integer
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.Count());
    end;
}

// A report has no cell.
report 52522 "NR Granted Report"
{
    ProcessingOnly = true;
    Permissions = tabledata "NR Row" = rm;

    procedure IsEmptyAt(RowId: Integer): Boolean
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.IsEmpty());
    end;

    procedure CountAt(RowId: Integer): Integer
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, RowId);
        exit(Row.Count());
    end;
}

codeunit 52516 "NR Steps"
{
    var
        Mock: Codeunit "Permissions Mock";

    procedure Lower(Role: Code[20])
    var
        Row: Record "NR Row";
        Inherent: Record "NR Inherent";
        Dep: Record "NR Dep";
    begin
        Row.DeleteAll();
        Inherent.DeleteAll();
        Dep.DeleteAll();
        Mock.Start();
        Row.Id := 1;
        Row.Insert();
        Inherent.Id := 1;
        Inherent.Insert();
        Dep.Id := 1;
        Dep.Insert();
        Dep.Id := 2;
        Dep.Insert();
        Mock.Set(Role);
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

codeunit 52520 "NR Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NR Steps";
        Granted: Codeunit "NR Granted";

    [Test]
    procedure FilterOutsideTheKey()
    var
        Row: Record "NR Row";
    begin
        Steps.Lower('NR None');
        Row.SetRange(Active, true);
        if not Row.IsEmpty() then
            Error('not empty');
        asserterror Row.Count();
        Steps.ExpectDenied('52510 NR Row Read');
    end;

    [Test]
    procedure GrantedIsEmptyNoMatch()
    begin
        Steps.Lower('NR None');
        if not Granted.IsEmptyAt(100) then
            Error('not empty');
        Steps.Stop();
    end;

    [Test]
    procedure GrantedCountNoMatch()
    begin
        Steps.Lower('NR None');
        asserterror Granted.CountAt(100);
        Steps.ExpectDenied('52510 NR Row IndirectRead');
    end;

    [Test]
    procedure GrantedIsEmptyMatch()
    begin
        Steps.Lower('NR None');
        asserterror Granted.IsEmptyAt(1);
        Steps.ExpectDenied('52510 NR Row IndirectRead');
    end;

    [Test]
    procedure GrantedUpperRMatch()
    var
        Reader: Codeunit "NR Granted Up R";
    begin
        Steps.Lower('NR None');
        asserterror Reader.IsEmptyAt(1);
        Steps.ExpectDenied('52510 NR Row IndirectRead');
    end;

    [Test]
    procedure GrantedPage()
    var
        Reader: Page "NR Granted Page";
    begin
        Steps.Lower('NR None');
        asserterror Reader.IsEmptyAt(1);
        Steps.ExpectDenied('52510 NR Row IndirectRead');
    end;

    [Test]
    procedure DependencyTableFindSet()
    var
        Dep: Record "NR Dep";
    begin
        Steps.Lower('NR None');
        Dep.SetRange(Id, 100);
        asserterror Dep.FindSet();
        Steps.ExpectDenied('52500 NR Dep Read');
    end;

    // Corpus PR 2329: the value of SecurityFiltering does not matter.
    [Test]
    procedure SecurityFilteringSet()
    var
        Row: Record "NR Row";
    begin
        Steps.Lower('NR None');
        Row.SecurityFiltering(SecurityFilter::Ignored);
        Row.SetRange(Id, 100);
        if not Row.IsEmpty() then
            Error('not empty');
        asserterror Row.FindSet();
        Steps.ExpectDenied('52510 NR Row Read');
    end;

    [Test]
    procedure SecurityFilteringDeclared()
    var
        [SecurityFiltering(SecurityFilter::Filtered)]
        Row: Record "NR Row";
    begin
        Steps.Lower('NR None');
        Row.SetRange(Id, 100);
        asserterror Row.FindSet();
        Steps.ExpectDenied('52510 NR Row Read');
    end;

    [Test]
    procedure ThroughRecordRef()
    var
        Ref: RecordRef;
    begin
        Steps.Lower('NR None');
        Ref.Open(Database::"NR Row");
        Ref.Field(1).SetRange(100);
        if not Ref.IsEmpty() then
            Error('not empty');
        asserterror Ref.FindSet();
        Steps.ExpectDenied('52510 NR Row Read');
    end;

    // An inherent right that is not Read, of the table and of a procedure.
    [Test]
    procedure TableWithInherentPermissions()
    var
        Row: Record "NR Inherent";
    begin
        Steps.Lower('NR None');
        Row.SetRange(Id, 100);
        if not Row.IsEmpty() then
            Error('not empty');
        asserterror Row.FindSet();
        Steps.ExpectDenied('52511 NR Inherent Read');
    end;

    [Test]
    procedure AttributeOnTheStack()
    begin
        Steps.Lower('NR None');
        asserterror FindSetUnderAttribute();
        Steps.ExpectDenied('52510 NR Row Read');
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NR Row", 'I')]
    local procedure FindSetUnderAttribute()
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 100);
        Row.FindSet();
    end;

    // An action of an open page: the code says that a permission error came out of it.
    [Test]
    procedure PageAction()
    var
        Card: TestPage "NR Granted Page";
    begin
        Card.OpenView();
        Steps.Lower('NR None');
        asserterror Card.ReadRows.Invoke();
        Steps.Stop();
        if GetLastErrorText() <> 'Sorry, the current permissions prevented the action. (TableData 52510 NR Row IndirectRead: main)' then
            Error('text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'TestWrapped:Permission' then
            Error('code: %1', GetLastErrorCode());
    end;
}

codeunit 52521 "NR Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NR Steps";
        Granted: Codeunit "NR Granted";

    // BC's database may hold a matching demo row.
    [Test]
    procedure DependencyTableIsEmpty()
    var
        Dep: Record "NR Dep";
    begin
        Steps.Lower('NR None');
        Dep.SetRange(Id, 100);
        if Dep.IsEmpty() then;
    end;

    // With such a row a Count in an object that grants the read has no cell.
    [Test]
    procedure GrantedDependencyTableCount()
    begin
        Steps.Lower('NR None');
        if Granted.DepCountAt(100) = 0 then;
    end;

    [Test]
    procedure IndirectLevelInTheSets()
    var
        Row: Record "NR Row";
    begin
        Steps.Lower('NR Indirect');
        Row.SetRange(Id, 100);
        if Row.IsEmpty() then;
    end;

    [Test]
    procedure FindSetWithArgument()
    var
        Row: Record "NR Row";
    begin
        Steps.Lower('NR None');
        Row.SetRange(Id, 100);
        if Row.FindSet(true) then;
    end;

    [Test]
    procedure FindLastText()
    var
        Row: Record "NR Row";
    begin
        Steps.Lower('NR None');
        Row.SetRange(Id, 100);
        if Row.Find('+') then;
    end;

    // With a matching row only IsEmpty has a cell.
    [Test]
    procedure GrantedCountMatch()
    begin
        Steps.Lower('NR None');
        if Granted.CountAt(1) = 0 then;
    end;

    [Test]
    procedure GrantedReport()
    var
        Reader: Report "NR Granted Report";
    begin
        Steps.Lower('NR None');
        if Reader.IsEmptyAt(1) then;
    end;

    // The read of the pinned cell on a table of a dependency app: without a whole database BC's may hold a demo row that matches.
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

    // Count in a codeunit whose grant is r or R: corpus PR 2318 measures those for FindSet and IsEmpty only.
    [Test]
    procedure GrantedLowerR()
    var
        Reader: Codeunit "NR Granted Low R";
    begin
        Steps.Lower('NR None');
        if Reader.CountAt(100) = 0 then;
    end;

    [Test]
    procedure GrantedUpperR()
    var
        Reader: Codeunit "NR Granted Up R";
    begin
        Steps.Lower('NR None');
        if Reader.CountAt(100) = 0 then;
    end;
}
"#;

fn result(test: &str) -> &'static TestResult {
    static RT: std::sync::OnceLock<CorpusRuntime> = std::sync::OnceLock::new();
    RT.get_or_init(|| {
        let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
        run_main_on_target(MAIN, &format!("{BASE}{DEP}"), &RunOptions::default(), Some(&target))
    })
    .results()
    .iter()
    .find(|r| r.test == test)
    .unwrap_or_else(|| panic!("{test} did not run"))
}

#[test]
fn reads_that_match_no_row_answer_as_the_cells() {
    let mut wrong = Vec::new();
    for test in [
        "FilterOutsideTheKey",
        "GrantedIsEmptyNoMatch",
        "GrantedCountNoMatch",
        "GrantedIsEmptyMatch",
        "GrantedUpperRMatch",
        "GrantedPage",
        "DependencyTableFindSet",
        "SecurityFilteringSet",
        "SecurityFilteringDeclared",
        "ThroughRecordRef",
        "TableWithInherentPermissions",
        "AttributeOnTheStack",
        "PageAction",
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
fn shapes_without_a_cell_refuse_with_their_reason() {
    for (test, reason) in [
        ("DependencyTableIsEmpty", "may hold a demo row that matches"),
        // The pinned layout skips no coverage check: a dependency table is not known without a whole database (review
        // of PR 10879, round 3).
        ("DependencyTableInThePinnedShape", "may hold a demo row that matches"),
        ("GrantedDependencyTableCount", "may hold a demo row that matches"),
        ("IndirectLevelInTheSets", "an indirect Read in the assigned sets"),
        (
            "FindSetWithArgument",
            "a read that finds no row on a table that has rows",
        ),
        ("FindLastText", "a read that finds no row on a table that has rows"),
        (
            "GrantedReport",
            "a read granted by an object, letters or a way to the read that no cell has",
        ),
        // A codeunit's r and R are measured for FindSet and IsEmpty only (corpus PR 2318).
        (
            "GrantedLowerR",
            "a read granted by an object, letters or a way to the read that no cell has",
        ),
        (
            "GrantedUpperR",
            "a read granted by an object, letters or a way to the read that no cell has",
        ),
        ("GrantedCountMatch", "by code whose Permissions property grants it"),
    ] {
        match &result(test).outcome {
            Outcome::NotRun(why) if why.contains(reason) => {}
            other => panic!("{test}: {other:?}"),
        }
    }
}

/// The shape corpus:"LT PC Probes"/PC_C_NoMatchReadsAndDelete pins, under a license: a limit on another table changes nothing,
/// nor does one on the read table that leaves Read whole, as on `main` (review of PR 10879, round 3). A license that limits the
/// Read has no cell, so that read refuses.
#[test]
fn only_a_license_that_limits_the_read_refuses_the_pinned_read() {
    let run = |license| {
        let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
        let main = format!("{MAIN}{PINNED}");
        let opts = RunOptions {
            license,
            ..Default::default()
        };
        let rt = run_main_on_target(&main, &format!("{BASE}{DEP}"), &opts, Some(&target));
        let r = rt.results().iter().find(|r| r.test == "PinnedIsEmpty").expect("ran");
        (r.outcome.clone(), r.assumptions.len())
    };
    assert_eq!(run(None), (Outcome::Pass, 0));
    // Masks: 31 gives every right directly; 387 is direct Read and Insert, indirect Modify and Delete; 62 is an indirect
    // Read with direct Insert, Modify, Delete and Execute.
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
    assert_eq!(run(limits(52512, 387)), (Outcome::Pass, 0));
    assert_eq!(run(limits(52531, 387)), (Outcome::Pass, 0));
    match run(limits(52531, 62)).0 {
        Outcome::NotRun(why) if why.contains("whose Read a license limits") => {}
        other => panic!("{other:?}"),
    }
}

/// The pinned read is clean only where corpus:"LT PC Probes"/Op makes it: in a procedure the test method calls, through a local
/// record of it. The test method itself and a parameter are corpus PR 2329's cells, and a global has none: they keep main's
/// answer, flagged (review of PR 10879, round 3).
#[test]
fn only_the_pinned_route_reads_clean() {
    let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
    let rt = run_main_on_target(
        &format!("{MAIN}{PINNED}"),
        &format!("{BASE}{DEP}"),
        &RunOptions::default(),
        Some(&target),
    );
    let get = |test: &str| {
        let r = rt
            .results()
            .iter()
            .find(|r| r.test == test)
            .unwrap_or_else(|| panic!("{test} did not run"));
        let ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        (r.outcome.clone(), ids)
    };
    assert_eq!(get("PinnedIsEmpty"), (Outcome::Pass, vec![]));
    for test in ["PinnedDirectIsEmpty", "PinnedParameterIsEmpty", "PinnedGlobalIsEmpty"] {
        assert_eq!(
            get(test),
            (Outcome::Pass, vec!["read-no-match-without-grant"]),
            "{test}"
        );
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

    // The same read in the test method itself: corpus PR 2329's direct cell, so it is flagged.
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

    // The same read through a parameter: corpus PR 2329's forwarding cell, so it is flagged.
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

    local procedure Op()
    var
        Row: Record "NR Pin";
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

// The same read through a global record of the test codeunit: no cell has one, so it is flagged.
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
"#;

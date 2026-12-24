//! The run time of a Record that binds a Moved stub: an app that BC lets see only the stub's app names the stub by its
//! namespace-qualified name (al-sema `Workspace::binds_moved_stub`). BC reads and writes the live table's rows with it and
//! fails the assignment of a field only the stub declares (corpus PR 1939, MvMovedStubShapes.al StubOnlyAppNsRecord_*,
//! with MvXvStubRuntime.al codeunits 95860 to 95862; assumption `moved-table-stub-of-dependency`). The four apps are
//! workspace apps whose manifests are read, so the runner knows that the stub's app does not propagate the live app.

use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.to_string())],
    }
}

fn manifest() -> Manifest {
    Manifest {
        implied_dependencies: Vec::new(),
        propagate_dependencies: Some(false),
        listed_dependencies: None,
        publisher: "Me".into(),
        version: "1.0.0.0".into(),
        resources: Vec::new(),
        include_source: false,
        target: String::new(),
        logo: None,
        description: None,
        layout_files: Vec::new(),
        id_ranges: Vec::new(),
        translations: false,
        package_data: false,
        package_data_files: Vec::new(),
        web_services: Default::default(),
        translation_files: Vec::new(),
        translation_source: None,
        runtime: None,
        app_json_keys: Vec::new(),
        internals_visible_to: Vec::new(),
        symbols: vec![],
    }
}

const LIVE: &str = r#"
namespace NB.StubRuntime;
table 50390 "NB Ns Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;

const STUB: &str = r#"
namespace NB.StubRuntime;
table 50390 "NB Ns Row"
{
    DataClassification = SystemMetadata;
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to live';
    ObsoleteTag = '1.0';
    MovedTo = 'live';
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } field(3; "Stub Note"; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;

/// The shapes of MvXvStubRuntime.al (95860 to 95862), then the shapes the cells do not measure (refused).
const CONS: &str = r#"
namespace NB.StubRuntime;
codeunit 50391 "NB Stub Insert"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.Init();
        Row.Id := 1;
        Row.Name := 'from V';
        Row.Insert();
        Row.Reset();
        Row.Init();
        Row.Id := 2;
        Row.Name := CopyStr('count=' + Format(Row.Count()), 1, 30);
        Row.Insert();
    end;
}
codeunit 50392 "NB Stub Get"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
        Found: Boolean;
        Seen: Text;
    begin
        Found := Row.Get(10);
        Seen := Row.Name;
        Row.Init();
        Row.Id := 11;
        Row.Name := CopyStr('get=' + Format(Found) + ':' + Seen, 1, 30);
        Row.Insert();
    end;
}
codeunit 50393 "NB Stub Field"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.Init();
        Row.Id := 20;
        Row."Stub Note" := 'note';
        Row.Insert();
    end;
}
codeunit 50395 "NB Stub Field Read"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.Name := CopyStr(Row."Stub Note", 1, 30);
    end;
}
codeunit 50396 "NB Stub Modify"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.Get(10);
        Row.Modify();
    end;
}
codeunit 50397 "NB Stub Insert True"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.Id := 30;
        Row.Insert(true);
    end;
}
"#;

const MAIN: &str = r#"
namespace NB.StubRuntime;
codeunit 50394 "NB Stub Runtime Tests"
{
    Subtype = Test;

    [Test]
    procedure InsertThenCount()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.DeleteAll();
        Codeunit.Run(50391);
        if Row.Count() <> 2 then
            Error('count %1', Row.Count());
        Row.Get(1);
        if Row.Name <> 'from V' then
            Error('row1 %1', Row.Name);
        Row.Get(2);
        if Row.Name <> 'count=1' then
            Error('row2 %1', Row.Name);
    end;

    [Test]
    procedure GetLiveRow()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.DeleteAll();
        Row.Id := 10;
        Row.Name := 'from A';
        Row.Insert();
        Codeunit.Run(50392);
        Row.Get(11);
        if Row.Name <> 'get=Yes:from A' then
            Error('row11 %1', Row.Name);
    end;

    [Test]
    procedure StubOnlyFieldAssign()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.DeleteAll();
        asserterror Codeunit.Run(50393);
        if GetLastErrorText() <> 'The supplied field number ''3'' cannot be found in the ''NB Ns Row'' table.' then
            Error('text %1', GetLastErrorText());
        if Row.Get(20) then
            Error('row20');
    end;

    [Test]
    procedure StubOnlyFieldRead() begin Codeunit.Run(50395); end;

    [Test]
    procedure Modify() begin Codeunit.Run(50396); end;

    [Test]
    procedure InsertTrue() begin Codeunit.Run(50397); end;
}
"#;

fn run() -> CorpusRuntime {
    CorpusRuntime::try_run_suites_with(
        vec![
            app("live", &[], LIVE),
            app("stub", &["live"], STUB),
            app("cons", &["stub"], CONS),
            app("main", &["live", "cons"], MAIN),
        ],
        vec![al_sema::AppKind::Workspace; 4],
        &[manifest(), manifest(), manifest(), manifest()],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .expect("the run starts")
}

fn outcome(rt: &CorpusRuntime, name: &str) -> Outcome {
    rt.first_outcome(&CaseId {
        codeunit: 50394,
        name: name.into(),
    })
}

/// MvMovedStubShapes.al StubOnlyAppNsRecord_InsertThenCount_LiveTableHoldsRows, _GetRowOfLiveTable_Found and
/// _StubOnlyField_RunTimeError.
#[test]
fn a_record_bound_to_a_moved_stub_reads_and_writes_the_live_table() {
    let rt = run();
    for name in ["InsertThenCount", "GetLiveRow", "StubOnlyFieldAssign"] {
        assert_eq!(outcome(&rt, name), Outcome::Pass, "{name}");
    }
}

/// What the cells do not measure is refused: a read of a field only the stub declares, a method other than Init, Insert,
/// Reset, Count and Get, and Insert with a trigger argument.
#[test]
fn a_record_bound_to_a_moved_stub_refuses_what_the_cells_do_not_measure() {
    let rt = run();
    for name in ["StubOnlyFieldRead", "Modify", "InsertTrue"] {
        let o = outcome(&rt, name);
        assert!(matches!(o, Outcome::NotRun(_)), "{name}: {o:?}");
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// The marks: a test carries the assumption of a Moved table when it uses that table, and no other test of the program
// does.

/// A stub whose live table declares other fields: a pair the pinned corpus does not measure.
const MARK_LIVE: &str = r#"
table 50600 "NB Mark Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } field(3; Extra; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;

const MARK_STUB: &str = r#"
table 50600 "NB Mark Row"
{
    DataClassification = SystemMetadata;
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to live';
    ObsoleteTag = '1.0';
    MovedTo = 'live';
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;

const MARK_OBJECTS: &str = r#"
table 50601 "NB Mark Reader"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Row Id"; Integer) { TableRelation = "NB Mark Row".Id; }
        field(3; Rows; Integer) { FieldClass = FlowField; CalcFormula = count("NB Mark Row"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50602 "NB Mark Plain"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 50603 "NB Mark Page"
{
    SourceTable = "NB Mark Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
}
query 50604 "NB Mark Query"
{
    elements { dataitem(Row; "NB Mark Row") { column(Id; Id) { } } }
}
codeunit 50605 "NB Mark Single"
{
    SingleInstance = true;
    var Row: Record "NB Mark Row";
    procedure Fill() begin Row.Name := 'held'; end;
    procedure Held(): Text begin exit(Row.Name); end;
}
codeunit 50606 "NB Mark Before"
{
    Subtype = Test;
    [Test]
    procedure CleanBefore()
    var Plain: Record "NB Mark Plain";
    begin
        Plain.Id := 1;
        Plain.Insert();
        if Plain.Count() <> 1 then Error('count');
    end;
}
codeunit 50610 "NB Mark Var"
{
    Subtype = Test;
    [Test]
    procedure RecordVariable()
    var Row: Record "NB Mark Row";
    begin
        if not Row.IsEmpty() then Error('rows');
    end;
}
codeunit 50611 "NB Mark Assign"
{
    Subtype = Test;
    [Test]
    procedure FieldAssignment()
    var Row: Record "NB Mark Row";
    begin
        Row.Name := 'x';
        if Row.Name <> 'x' then Error('name');
    end;
}
codeunit 50612 "NB Mark Ref"
{
    Subtype = Test;
    [Test]
    procedure RecordRefOpen()
    var Ref: RecordRef;
    begin
        Ref.Open(50600);
        if Ref.Count() <> 0 then Error('rows');
    end;
}
codeunit 50613 "NB Mark Page Test"
{
    Subtype = Test;
    [Test]
    procedure PageOnIt()
    var P: TestPage "NB Mark Page";
    begin
        P.OpenView();
        P.Close();
    end;
}
codeunit 50614 "NB Mark Query Test"
{
    Subtype = Test;
    [Test]
    procedure QueryOnIt()
    var Q: Query "NB Mark Query";
    begin
        Q.Open();
        if Q.Read() then Error('rows');
        Q.Close();
    end;
}
codeunit 50615 "NB Mark Relation"
{
    Subtype = Test;
    [Test]
    procedure RelationToIt()
    var Reader: Record "NB Mark Reader";
    begin
        asserterror Reader.Validate("Row Id", 7);
    end;
}
codeunit 50616 "NB Mark Flow"
{
    Subtype = Test;
    [Test]
    procedure FlowFieldOverIt()
    var Reader: Record "NB Mark Reader";
    begin
        Reader.CalcFields(Rows);
        if Reader.Rows <> 0 then Error('rows');
    end;
}
codeunit 50617 "NB Mark Field Rows"
{
    Subtype = Test;
    [Test]
    procedure FieldRows()
    var F: Record "Field";
    begin
        F.SetRange(TableNo, 50600);
        if not F.FindFirst() then Error('no field');
    end;
}
codeunit 50618 "NB Mark Object Rows"
{
    Subtype = Test;
    [Test]
    procedure ObjectRows()
    var Obj: Record AllObj;
    begin
        if not Obj.Get(Obj."Object Type"::Table, 50600) then Error('no object');
    end;
}
codeunit 50619 "NB Mark Held"
{
    Subtype = Test;
    var Row: Record "NB Mark Row";
    [Test]
    procedure HeldFill() begin Row.Name := 'held'; end;
    [Test]
    procedure HeldRead() begin if Row.Name <> 'held' then Error('held'); end;
}
codeunit 50620 "NB Mark Single Fill"
{
    Subtype = Test;
    [Test]
    procedure SingleFill() var S: Codeunit "NB Mark Single"; begin S.Fill(); end;
    [Test]
    procedure SingleRead() var S: Codeunit "NB Mark Single"; begin if S.Held() <> 'held' then Error('held'); end;
}
codeunit 50630 "NB Mark After"
{
    Subtype = Test;
    [Test]
    procedure CleanAfter()
    var Plain: Record "NB Mark Plain";
    begin
        if Plain.Count() <> 0 then Error('count');
    end;
}
"#;

const STUB_ID: &str = "moved-table-stub-of-dependency";

fn run_marks() -> CorpusRuntime {
    let system = al_deps::package::read_package(&std::fs::read(al_testfiles::system_app()).unwrap())
        .expect("System.app reads")
        .1;
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    CorpusRuntime::try_run_suites_with(
        vec![
            app("live", &[], MARK_LIVE),
            app("stub", &["live"], MARK_STUB),
            app("main", &["live", "stub", platform], MARK_OBJECTS),
            AppSource {
                id: platform.into(),
                name: "System".into(),
                dependencies: Vec::new(),
                files: system,
            },
        ],
        vec![
            al_sema::AppKind::Workspace,
            al_sema::AppKind::Workspace,
            al_sema::AppKind::Workspace,
            al_sema::AppKind::Dependency,
        ],
        &[manifest(), manifest(), manifest(), manifest()],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .expect("the run starts")
}

/// Every way to use a Moved table's pair marks the test that does it; a test that never touches it stays clean.
#[test]
fn only_a_test_that_uses_a_moved_table_carries_its_assumption() {
    let rt = run_marks();
    let mut wrong = Vec::new();
    let mut seen = 0;
    for r in rt.results() {
        seen += 1;
        let flagged = r.assumptions.iter().any(|a| a.info().id == STUB_ID);
        if !matches!(r.outcome, Outcome::Pass) || flagged == r.test.starts_with("Clean") {
            wrong.push(format!("{}: {:?} flagged={flagged}", r.test, r.outcome));
        }
    }
    assert_eq!(seen, 15);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

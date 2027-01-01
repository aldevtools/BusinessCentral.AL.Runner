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
        links: Default::default(),
        unsourced: Default::default(),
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
codeunit 50621 "NB Mark Global"
{
    Subtype = Test;
    var Row: Record "NB Mark Row"; Rows: array[2] of Record "NB Mark Row"; TempRow: Record "NB Mark Row" temporary;
    [Test]
    procedure GlobalReadFirst() begin if Row.Name + Rows[2].Name + TempRow.Name <> '' then Error('name'); end;
}
codeunit 50622 "NB Mark Global OnRun"
{
    Subtype = Test;
    var Row: Record "NB Mark Row";
    trigger OnRun() begin end;
    [Test]
    procedure GlobalReadAfterOnRun() begin if Row.Name <> '' then Error('name'); end;
}
codeunit 50623 "NB Mark Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Mark Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnInsert() begin end;
}
permissionset 50624 "NB Mark Set" { Assignable = true; Permissions = tabledata "NB Mark Row" = R; }
codeunit 50625 "NB Mark Subscriptions"
{
    Subtype = Test;
    [Test]
    procedure SubscriptionRows()
    var Sub: Record "Event Subscription";
    begin
        Sub.SetRange("Publisher Object ID", 50600);
        if not Sub.FindFirst() then Error('no subscription');
    end;
}
codeunit 50626 "NB Mark Metadata Permissions"
{
    Subtype = Test;
    [Test]
    procedure MetadataPermissionRows()
    var Perm: Record "Metadata Permission";
    begin
        Perm.SetRange("Role ID", 'NB MARK SET');
        if not Perm.FindFirst() then Error('no permission');
    end;
}
codeunit 50627 "NB Mark Expanded Permissions"
{
    Subtype = Test;
    [Test]
    procedure ExpandedPermissionRows()
    var Perm: Record "Expanded Permission";
    begin
        Perm.SetRange("Role ID", 'NB MARK SET');
        if not Perm.FindFirst() then Error('no permission');
    end;
}
codeunit 50631 "NB Mark Value Single"
{
    SingleInstance = true;
    var Kept: Text;
    procedure Keep(Value: Text) begin Kept := Value; end;
    procedure Get(): Text begin exit(Kept); end;
}
codeunit 50632 "NB Mark Value Global"
{
    Subtype = Test;
    var Kept: Text;
    [Test]
    procedure CleanBeforeTheRead() begin if Kept <> '' then Error('kept'); end;
    [Test]
    procedure ReadsTheNameIntoAGlobal()
    var Obj: Record AllObj;
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        Kept := Obj."Object Name";
    end;
    [Test]
    procedure UsesTheGlobal() begin if Kept <> 'NB Mark Row' then Error(Kept); end;
}
codeunit 50633 "NB Mark Value In Single"
{
    Subtype = Test;
    [Test]
    procedure KeepsTheNameInTheSingle()
    var Obj: Record AllObj; Single: Codeunit "NB Mark Value Single";
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        Single.Keep(Obj."Object Name");
    end;
    [Test]
    procedure UsesTheSingle()
    var Single: Codeunit "NB Mark Value Single";
    begin
        if Single.Get() <> 'NB Mark Row' then Error(Single.Get());
    end;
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

/// Runs every test of `apps` (all of them workspace apps) with the platform's symbols.
fn run_marks(apps: Vec<AppSource>) -> CorpusRuntime {
    run_marks_with(apps, None, &RunOptions::default())
}

fn run_marks_with(apps: Vec<AppSource>, target: Option<&al_version::Target>, opts: &RunOptions) -> CorpusRuntime {
    run_marks_of(apps, &[], target, opts)
}

/// As [`run_marks_with`], with the apps of `dependencies` (by id) as dependency apps: their install code runs for the
/// captured install baseline, and their tests do not run.
fn run_marks_of(
    mut apps: Vec<AppSource>,
    dependencies: &[&str],
    target: Option<&al_version::Target>,
    opts: &RunOptions,
) -> CorpusRuntime {
    let system = al_deps::package::read_package(&std::fs::read(al_testfiles::system_app()).unwrap())
        .expect("System.app reads")
        .1;
    let mut kinds: Vec<_> = apps
        .iter()
        .map(|a| match dependencies.contains(&a.id.as_str()) {
            true => al_sema::AppKind::Dependency,
            false => al_sema::AppKind::Workspace,
        })
        .collect();
    kinds.push(al_sema::AppKind::Dependency);
    apps.push(AppSource {
        id: al_sema::workspace::PLATFORM_APP_ID.into(),
        name: "System".into(),
        dependencies: Vec::new(),
        files: system,
    });
    let manifests: Vec<Manifest> = apps.iter().map(|_| manifest()).collect();
    CorpusRuntime::try_run_suites_with(
        apps,
        kinds,
        &manifests,
        &Default::default(),
        target,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the run starts")
}

/// Every test passes, and carries assumption `id` unless its name starts with `Clean`.
fn assert_marks(rt: &CorpusRuntime, id: &str, tests: usize) {
    let mut wrong = Vec::new();
    let mut seen = 0;
    for r in rt.results() {
        seen += 1;
        let flagged = r.assumptions.iter().any(|a| a.info().id == id);
        if !matches!(r.outcome, Outcome::Pass) || flagged == r.test.starts_with("Clean") {
            wrong.push(format!("{}: {:?} flagged={flagged}", r.test, r.outcome));
        }
    }
    assert_eq!(seen, tests);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// Every way to use a Moved table's pair marks the test that does it; a test that never touches it stays clean.
#[test]
fn only_a_test_that_uses_a_moved_table_carries_its_assumption() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let rt = run_marks(vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("main", &["live", "stub", platform], MARK_OBJECTS),
    ]);
    assert_marks(&rt, "moved-table-stub-of-dependency", 25);
}

/// Plain tables; the test that reads the row the writer left in one of them, and the test of a table it did not write.
const LEFT_PLAIN: &str = r#"
table 50602 "NB Mark Plain"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50603 "NB Mark Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50641 "NB Left Reader"
{
    Subtype = Test;
    [Test]
    procedure ReadsWhatWasLeft()
    var Plain: Record "NB Mark Plain";
    begin
        if not Plain.Get(1) then Error('no row');
    end;
    [Test]
    procedure LaterTestOfTheReader()
    var Other: Record "NB Mark Other";
    begin
        if not Other.IsEmpty() then Error('a row');
    end;
}
codeunit 50642 "NB Left Other"
{
    Subtype = Test;
    [Test]
    procedure CleanTableItDidNotWrite()
    var Other: Record "NB Mark Other";
    begin
        if not Other.IsEmpty() then Error('a row');
    end;
}
"#;

const LEFT_BY_INSTALL: &str = r#"
codeunit 50640 "NB Left Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Row: Record "NB Mark Row"; Plain: Record "NB Mark Plain";
    begin
        Row.Insert();
        Plain.Id := Row.Count();
        Plain.Insert();
    end;
}
"#;

const LEFT_BY_DISABLED: &str = r#"
codeunit 50640 "NB Left Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test]
    procedure Leaves()
    var Row: Record "NB Mark Row"; Plain: Record "NB Mark Plain";
    begin
        Plain.Id := Row.Count() + 1;
        Plain.Insert();
    end;
}
"#;

fn assert_left_marks(writer: &str, tests: usize) {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("main", &["live", "stub", platform], &format!("{writer}{LEFT_PLAIN}")),
    ];
    let opts = RunOptions {
        required_isolation: true,
        ..Default::default()
    };
    let rt = run_marks_with(apps, None, &opts);
    assert_marks(&rt, "moved-table-stub-of-dependency", tests);
}

/// What install code worked out from a moved table and left in a plain table marks the test that reads the plain one.
#[test]
fn rows_install_code_left_carry_the_assumption_of_the_moved_table_it_read() {
    assert_left_marks(LEFT_BY_INSTALL, 3);
}

/// The codeunit whose thread ran the install code: what that code used is on the rows it wrote, and nowhere else.
#[test]
fn install_code_of_the_workspace_marks_no_codeunit_and_no_table_of_another_routine() {
    let tables = &LEFT_PLAIN[..LEFT_PLAIN.find("codeunit").expect("a test codeunit")];
    let alone = r#"
codeunit 50639 "NB Left By Another"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Other: Record "NB Mark Other";
    begin
        Other.Id := 1;
        Other.Insert();
    end;
}
codeunit 50641 "NB Left Alone"
{
    Subtype = Test;
    [Test]
    procedure CleanRowOfAnotherRoutine()
    var Other: Record "NB Mark Other";
    begin
        if not Other.Get(1) then Error('no row');
    end;
}
"#;
    let rt = run_marks(vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("main", &["live", "stub"], &format!("{LEFT_BY_INSTALL}{tables}{alone}")),
    ]);
    assert_marks(&rt, "moved-table-stub-of-dependency", 1);
}

/// Runs `installer` as the install code of a dependency app, and then `second` as that of an app that depends on it: their
/// rows reach the tests of [`LEFT_PLAIN`] through the captured install baseline.
fn assert_dependency_install_marks(installer: &str, second: &str, tests: usize) {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let (tables, readers) = LEFT_PLAIN.split_at(LEFT_PLAIN.find("codeunit").expect("a test codeunit"));
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("installer", &["live", platform], &format!("{installer}{tables}")),
        app("second", &["installer", platform], second),
        app("main", &["installer", "second", platform], readers),
    ];
    // The stub is the workspace's (only such a stub makes the pair an assumed one); the install code is a dependency's.
    let dependencies = ["live", "installer", "second"];
    let rt = run_marks_of(apps, &dependencies, None, &RunOptions::default());
    assert_marks(&rt, "moved-table-stub-of-dependency", tests);
}

/// The same when a dependency app's install code did it.
#[test]
fn rows_a_dependency_install_left_carry_the_assumption_of_the_moved_table_it_read() {
    assert_dependency_install_marks(LEFT_BY_INSTALL, "", 3);
}

/// Install code that counts the objects counts the moved table's row: only what it wrote rests on that.
#[test]
fn install_code_that_counts_the_objects_marks_only_the_tables_it_wrote() {
    let installer = r#"
codeunit 50640 "NB Left Count"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Obj: Record AllObj; Plain: Record "NB Mark Plain";
    begin
        Obj.SetRange("Object Type", Obj."Object Type"::Table);
        if Obj.Count() = 0 then exit;
        Plain.Id := 1;
        Plain.Insert();
    end;
}
"#;
    assert_dependency_install_marks(installer, "", 3);
}

/// A later install routine that copies marked rows hands their marks on; one that reads none has none of its own.
#[test]
fn an_install_routine_marks_what_it_worked_out_from_marked_rows() {
    let installer = r#"
table 50604 "NB Mark First"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50638 "NB Left First"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Obj: Record AllObj; First: Record "NB Mark First";
    begin
        Obj.SetRange("Object Type", Obj."Object Type"::Table);
        if Obj.IsEmpty() then exit;
        First.Id := 1;
        First.Insert();
    end;
}
"#;
    let second = r#"
codeunit 50640 "NB Left Copy"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var First: Record "NB Mark First"; Plain: Record "NB Mark Plain";
    begin
        First.FindFirst();
        Plain.Id := First.Id;
        Plain.Insert();
    end;
}
"#;
    assert_dependency_install_marks(installer, second, 3);
}

/// A number that names an object of another kind is no table's: the codeunit has the number of the moved table.
#[test]
fn a_list_row_of_another_kind_with_the_number_of_the_moved_table_marks_nothing() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let objects = r#"
codeunit 50600 "NB Same Number" { }
codeunit 50643 "NB Other Kinds"
{
    Subtype = Test;
    [Test]
    procedure CleanCodeunitMetadata()
    var Meta: Record "CodeUnit Metadata";
    begin
        if not Meta.Get(50600) then Error('no codeunit');
    end;
    [Test]
    procedure CleanAllObjCodeunit()
    var Obj: Record AllObj;
    begin
        if not Obj.Get(Obj."Object Type"::Codeunit, 50600) then Error('no codeunit');
    end;
}
"#;
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("main", &["live", "stub", platform], objects),
    ];
    assert_marks(&run_marks(apps), "moved-table-stub-of-dependency", 2);
}

#[test]
fn rows_a_disabled_codeunit_left_carry_the_assumption_of_the_moved_table_it_read() {
    assert_left_marks(LEFT_BY_DISABLED, 4);
}

/// The source of the data rows reads the moved table before the first test starts.
const DATA_DRIVEN: &str = r#"
interface ITestContext { }
interface ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text];
    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext;
}
codeunit 50650 "NB Data Case" implements ITestContext { }
codeunit 50651 "NB Data Source" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var Row: Record "NB Mark Row"; Cases: List of [Text];
    begin
        Cases.Add(Format(Row.Count()));
        exit(Cases);
    end;
    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var TestCase: Codeunit "NB Data Case";
    begin
        exit(TestCase);
    end;
}
codeunit 50652 "NB Data Driven"
{
    Subtype = Test;
    [TestDataSource(50651, 'Set')]
    procedure DataRow(Context: Interface ITestContext) begin end;
}
"#;

/// The names of the data rows come from `ListTestCases`: what it read marks the rows.
#[test]
fn a_data_row_carries_the_assumption_of_the_moved_table_its_source_read() {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.0").unwrap());
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("main", &["live", "stub", platform], DATA_DRIVEN),
    ];
    let rt = run_marks_with(apps, Some(&target), &RunOptions::default());
    assert_marks(&rt, "moved-table-stub-of-dependency", 1);
}

/// A table of the name in an app that `main` does not see: `mid` does not propagate it.
const FAR_LIVE: &str = r#"
namespace NB.Far;
table 50700 "NB Far Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;

const FAR_MOVED: &str = r#"
namespace NB.Far;
table 50701 "NB Far Row"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved away';
    ObsoleteTag = '1.0';
    MovedTo = 'elsewhere';
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;

/// The names of the Moved table that compile: with its namespace, or held by a Moved table or field.
const FAR_OBJECTS: &str = r#"
namespace NB.Far;
table 50710 "NB Far Holder"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved away';
    ObsoleteTag = '1.0';
    MovedTo = 'elsewhere';
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
    procedure Number(): Integer begin exit(Database::"NB Far Row"); end;
}
table 50711 "NB Far Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Old; Integer)
        {
            ObsoleteState = Moved;
            ObsoleteReason = 'Moved away';
            ObsoleteTag = '1.0';
            MovedTo = 'elsewhere';
            trigger OnValidate() begin Id := Database::"NB Far Row"; end;
        }
        field(3; Rows; Integer)
        {
            ObsoleteState = Moved;
            ObsoleteReason = 'Moved away';
            ObsoleteTag = '1.0';
            MovedTo = 'elsewhere';
            FieldClass = FlowField;
            CalcFormula = count("NB Far Plain" where(Id = const(Database::"NB Far Row")));
        }
        field(4; "By Const"; Integer)
        {
            ObsoleteState = Moved;
            ObsoleteReason = 'Moved away';
            ObsoleteTag = '1.0';
            MovedTo = 'elsewhere';
            TableRelation = if (Id = const(Database::"NB Far Row")) "NB Far Plain"."By Const";
        }
        field(5; "By Filter"; Integer)
        {
            ObsoleteState = Moved;
            ObsoleteReason = 'Moved away';
            ObsoleteTag = '1.0';
            MovedTo = 'elsewhere';
            TableRelation = if (Id = filter(Database::"NB Far Row" | Database::"NB Far Plain")) "NB Far Plain"."By Const";
        }
        field(6; "Where Const"; Integer)
        {
            ObsoleteState = Moved;
            ObsoleteReason = 'Moved away';
            ObsoleteTag = '1.0';
            MovedTo = 'elsewhere';
            TableRelation = "NB Far Plain"."By Const" where(Id = const(Database::"NB Far Row"));
        }
        field(7; "Where Filter"; Integer)
        {
            ObsoleteState = Moved;
            ObsoleteReason = 'Moved away';
            ObsoleteTag = '1.0';
            MovedTo = 'elsewhere';
            TableRelation = "NB Far Plain"."By Const" where(Id = filter(Database::"NB Far Row" | Database::"NB Far Plain"));
        }
        field(8; "To Moved"; Integer)
        {
            ObsoleteState = Moved;
            ObsoleteReason = 'Moved away';
            ObsoleteTag = '1.0';
            MovedTo = 'elsewhere';
            TableRelation = NB.Far."NB Far Row";
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
    procedure ToMoved(): Integer begin exit(Rec.Relation("To Moved")); end;
}
table 50712 "NB Far Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50720 "NB Far Before"
{
    Subtype = Test;
    [Test]
    procedure CleanBefore()
    var Plain: Record "NB Far Other";
    begin
        if Plain.Count() <> 0 then Error('count');
    end;
}
codeunit 50721 "NB Far Record"
{
    Subtype = Test;
    [Test]
    procedure QualifiedRecord()
    var Row: Record NB.Far."NB Far Row"; Ref: RecordRef;
    begin
        Ref.GetTable(Row);
        if Ref.Number <> 50701 then Error('number %1', Ref.Number);
    end;
}
codeunit 50723 "NB Far Table Number"
{
    Subtype = Test;
    [Test]
    procedure NumberInMovedTable()
    var Holder: Record NB.Far."NB Far Holder";
    begin
        if Holder.Number() <> 50701 then Error('number %1', Holder.Number());
    end;
}
codeunit 50724 "NB Far Field Number"
{
    Subtype = Test;
    [Test]
    procedure NumberInMovedField()
    var Ref: RecordRef;
    begin
        Ref.Open(50711);
        Ref.Field(2).Validate(1);
        if Format(Ref.Field(1).Value) <> '50701' then Error('number %1', Ref.Field(1).Value);
    end;
}
codeunit 50726 "NB Far Formula"
{
    Subtype = Test;
    [Test]
    procedure NumberInFormula()
    var Plain: Record "NB Far Plain"; Ref: RecordRef; Rows: FieldRef;
    begin
        Plain.Id := 50701;
        Plain.Insert();
        Ref.Open(50711);
        Rows := Ref.Field(3);
        Rows.CalcField();
        if Format(Rows.Value) <> '1' then Error('rows %1', Rows.Value);
    end;
}
codeunit 50727 "NB Far Relation"
{
    Subtype = Test;
    [Test]
    procedure NumberInRelationConst() begin Refused(4); end;
    [Test]
    procedure NumberInRelationFilter() begin Refused(5); end;
    local procedure Refused(FieldNo: Integer)
    var Ref: RecordRef;
    begin
        Ref.Open(50711);
        Ref.Field(1).Value := 50701;
        asserterror Ref.Field(FieldNo).Validate(7);
    end;
}
codeunit 50728 "NB Far Alone 1"
{
    Subtype = Test;
    [Test]
    procedure NumberInWhereConst() begin Refused(6); end;
    local procedure Refused(FieldNo: Integer)
    var Ref: RecordRef;
    begin
        Ref.Open(50711);
        Ref.Field(1).Value := 50701;
        asserterror Ref.Field(FieldNo).Validate(7);
    end;
}
codeunit 50729 "NB Far Alone 2"
{
    Subtype = Test;
    [Test]
    procedure NumberInWhereFilter() begin Refused(7); end;
    local procedure Refused(FieldNo: Integer)
    var Ref: RecordRef;
    begin
        Ref.Open(50711);
        Ref.Field(1).Value := 50701;
        asserterror Ref.Field(FieldNo).Validate(7);
    end;
}
codeunit 50730 "NB Far Alone 3"
{
    Subtype = Test;
    [Test]
    procedure FieldRefRelation()
    var Ref: RecordRef;
    begin
        Ref.Open(50711);
        if Ref.Field(8).Relation <> 50701 then Error('number');
    end;
}
codeunit 50731 "NB Far Alone 4"
{
    Subtype = Test;
    [Test]
    procedure RecordRelation()
    var Plain: Record "NB Far Plain";
    begin
        if Plain.ToMoved() <> 50701 then Error('number');
    end;
}
codeunit 50725 "NB Far Unseen"
{
    Subtype = Test;
    [Test]
    procedure CleanTableOfTheUnseenApp()
    var Ref: RecordRef;
    begin
        Ref.Open(50700);
        if Ref.Count() <> 0 then Error('rows');
    end;
    [Test]
    procedure CleanNumberOfAnotherTable()
    begin
        if Database::"NB Far Other" <> 50712 then Error('number');
    end;
}
"#;

/// A Moved table a name binds over a table of an app that is not seen marks the tests that use it or read its number.
#[test]
fn only_a_test_that_uses_a_moved_table_without_its_live_app_carries_its_assumption() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let rt = run_marks(vec![
        app("live", &[], FAR_LIVE),
        app("lib", &[], FAR_MOVED),
        app("mid", &["live"], "codeunit 50199 \"NB Far Mid\" { }"),
        app("main", &["lib", "mid", platform], FAR_OBJECTS),
    ]);
    assert_marks(&rt, "moved-table-without-live-app", 13);
}

/// A query and a TableRelation check read the rows install code left without a record of their table.
const LEFT_INDIRECT_READERS: &str = r#"
query 50644 "NB Left Query" { elements { dataitem(P; "NB Mark Plain") { column(Id; Id) { } } } }
table 50645 "NB Left Holder"
{
    fields { field(1; Id; Integer) { } field(2; PlainId; Integer) { TableRelation = "NB Mark Plain"; } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 50649 "NB Left Card"
{
    PageType = Card;
    SourceTable = "NB Left Holder";
    layout { area(Content) { field(PlainId; Rec.PlainId) { ApplicationArea = All; } } }
}
codeunit 50646 "NB Left By Query"
{
    Subtype = Test;
    [Test]
    procedure ReadsAQuery()
    var Q: Query "NB Left Query";
    begin
        Q.Open();
        if not Q.Read() then Error('no row');
    end;
}
codeunit 50647 "NB Left By Relation"
{
    Subtype = Test;
    [Test]
    procedure RelationCheckFindsTheRow()
    var Holder: Record "NB Left Holder";
    begin
        Holder.Validate(PlainId, 1);
    end;
}
codeunit 50648 "NB Left By Page"
{
    Subtype = Test;
    [Test]
    procedure PageEntryFindsTheRow()
    var Card: TestPage "NB Left Card";
    begin
        Card.OpenNew();
        Card.PlainId.SetValue(1);
    end;
}
"#;

#[test]
fn a_query_and_a_relation_check_of_rows_install_code_left_carry_the_assumption() {
    assert_left_marks(&format!("{LEFT_BY_INSTALL}{LEFT_INDIRECT_READERS}"), 6);
}

/// The source of the data rows reads what the moved table marks, and makes no record of it.
#[test]
fn a_data_row_carries_what_its_source_read_without_a_record_of_the_moved_table() {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.0").unwrap());
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let data_rows = |var: &str, read: &str, rest: &str| {
        let main = DATA_DRIVEN
            .replace("Row: Record \"NB Mark Row\"", var)
            .replace("Cases.Add(Format(Row.Count()));", read);
        let apps = vec![
            app("live", &[], MARK_LIVE),
            app("stub", &["live"], MARK_STUB),
            app("main", &["live", "stub", platform], &format!("{main}{rest}")),
        ];
        let opts = RunOptions {
            required_isolation: true,
            ..Default::default()
        };
        run_marks_with(apps, Some(&target), &opts)
    };
    let list_row = "O.SetRange(\"Object Type\", O.\"Object Type\"::Table); O.SetRange(\"Object ID\", 50600); O.FindFirst(); Cases.Add(O.\"Object Name\");";
    let id = "moved-table-stub-of-dependency";
    assert_marks(&data_rows("O: Record AllObj", list_row, ""), id, 1);
    let installed = format!("{LEFT_BY_INSTALL}{LEFT_PLAIN}");
    let plain = data_rows(
        "P: Record \"NB Mark Plain\"",
        "Cases.Add(Format(P.Count()));",
        &installed,
    );
    assert_marks(&plain, id, 4);
}

/// The source of the data rows runs `Database::` of a Moved table over a live table that `main` does not see.
#[test]
fn a_data_row_carries_the_number_of_the_moved_table_its_source_read() {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.0").unwrap());
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let main = DATA_DRIVEN
        .replace("Row: Record \"NB Mark Row\"", "Id: Integer")
        .replace("Row.Count()", "Database::\"NB Far Row\"");
    let apps = vec![
        app("live", &[], FAR_LIVE),
        app("lib", &[], FAR_MOVED),
        app("mid", &["live"], "codeunit 50199 \"NB Far Mid\" { }"),
        app(
            "main",
            &["lib", "mid", platform],
            &format!("namespace NB.Main;\n{main}"),
        ),
    ];
    let rt = run_marks_with(apps, Some(&target), &RunOptions::default());
    assert_marks(&rt, "moved-table-without-live-app", 1);
}

const FAR_LINKS: &str = r#"
namespace NB.Main;
table 50730 "NB Far Line"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 50731 "NB Far List" { PageType = ListPart; SourceTable = "NB Far Line"; layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } } }
page 50732 "NB Far Lines" { PageType = List; SourceTable = "NB Far Line"; layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } } }
page 50733 "NB Far Sub Const" { layout { area(Content) { part(Lines; "NB Far List") { ApplicationArea = All; SubPageLink = Id = const(Database::"NB Far Row"); } } } }
page 50734 "NB Far Sub Filter" { layout { area(Content) { part(Lines; "NB Far List") { ApplicationArea = All; SubPageLink = Id = filter(Database::"NB Far Row"); } } } }
page 50735 "NB Far Run Const" { actions { area(Processing) { action(Go) { ApplicationArea = All; RunObject = page "NB Far Lines"; RunPageLink = Id = const(Database::"NB Far Row"); } } } }
page 50736 "NB Far Run Filter" { actions { area(Processing) { action(Go) { ApplicationArea = All; RunObject = page "NB Far Lines"; RunPageLink = Id = filter(Database::"NB Far Row"); } } } }
pageextension 50739 "NB Far Ext" extends "NB Far Base" { actions { addlast(Processing) { action(Go) { ApplicationArea = All; RunObject = page "NB Far Lines"; RunPageLink = Id = const(Database::"NB Far Row"); } } } }
query 50752 "NB Far Query" { elements { dataitem(L; "NB Far Line") { DataItemTableFilter = Id = const(Database::"NB Far Row"); column(Id; Id) { } } } }
page 50737 "NB Far No Number" { layout { area(Content) { part(Lines; "NB Far List") { ApplicationArea = All; SubPageLink = Id = const(Database::"NB Far Line"); } } } }
"#;

/// A property holds the number of the Moved table: the page or query that opens carries it. A report and an XmlPort with
/// such a view are refused (`SetView`), so no case here.
#[test]
fn an_object_whose_property_holds_the_number_of_a_moved_table_carries_its_assumption() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let page = |id: u32, test: &str, page: &str| {
        (
            id,
            test.to_string(),
            format!("P: TestPage \"{page}\""),
            "P.OpenView(); P.Close();",
        )
    };
    let run = |id: u32, test: &str, var: &str, body: &'static str| (id, test.to_string(), var.to_string(), body);
    let cases = [
        page(50741, "SubPageLinkConst", "NB Far Sub Const"),
        page(50742, "SubPageLinkFilter", "NB Far Sub Filter"),
        page(50743, "RunPageLinkConst", "NB Far Run Const"),
        page(50744, "RunPageLinkFilter", "NB Far Run Filter"),
        page(50745, "CleanLinkOfAnotherTable", "NB Far No Number"),
        page(50747, "PageExtensionLink", "NB Far Base"),
        run(
            50762,
            "QueryFilter",
            "Q: Query \"NB Far Query\"",
            "Q.Open(); Q.Close();",
        ),
    ];
    let tests: String = (cases.iter())
        .map(|(id, test, var, body)| {
            format!(
                "codeunit {id} \"NB Far T{id}\" {{ Subtype = Test; [Test] procedure {test}() var {var}; begin {body} end; }}\n"
            )
        })
        .collect();
    let base = "page 50190 \"NB Far Base\" { layout { area(Content) { } } actions { area(Processing) { } } }";
    let rt = run_marks(vec![
        app("live", &[], FAR_LIVE),
        app("lib", &[], &format!("{FAR_MOVED}{base}")),
        app("mid", &["live"], "codeunit 50199 \"NB Far Mid\" { }"),
        app("main", &["lib", "mid", platform], &format!("{FAR_LINKS}{tests}")),
    ]);
    assert_marks(&rt, "moved-table-without-live-app", cases.len());
}

const KEPT_IN_SINGLE: &str = r#"
codeunit 50660 "NB Kept Single" { SingleInstance = true; var Kept: Text; procedure Set(V: Text) begin Kept := V; end; procedure Get(): Text begin exit(Kept); end; }
codeunit 50661 "NB Kept Writer"
{
    Subtype = Test;
    [Test]
    procedure KeepsTheName()
    var O: Record AllObj; Single: Codeunit "NB Kept Single";
    begin
        O.SetRange("Object Type", O."Object Type"::Table);
        O.SetRange("Object ID", 50600);
        O.FindFirst();
        Single.Set(O."Object Name");
    end;
}
codeunit 50662 "NB Kept Not Read" { Subtype = Test; [Test] procedure CleanReadsNoSingle() begin end; }
codeunit 50663 "NB Kept Reader"
{
    Subtype = Test;
    [Test]
    procedure CleanBeforeTheRead() begin end;
    [Test]
    procedure ReadsTheName()
    var Single: Codeunit "NB Kept Single";
    begin
        if Single.Get() <> 'NB Mark Row' then Error('name');
    end;
}
"#;

/// A later codeunit carries the marks from its first use of the single instance, not before it and not without one.
#[test]
fn a_later_codeunit_that_reads_a_single_instance_carries_the_marks_of_the_one_that_used_it() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("main", &["live", "stub", platform], KEPT_IN_SINGLE),
    ];
    // One session for all codeunits, as BC runs a suite: single instances last.
    let opts = RunOptions {
        strict_order: true,
        ..Default::default()
    };
    assert_marks(&run_marks_with(apps, None, &opts), "moved-table-stub-of-dependency", 4);
}

/// A codeunit that keeps the moved table's name in isolated storage or its number in a number sequence, and one that
/// reads it in a later codeunit.
const KEEPS_IN_STATE: &str = r#"
codeunit 50664 "NB State Writer"
{
    WRITER
}
codeunit 50665 "NB State Not Read" { Subtype = Test; [Test] procedure CleanReadsNoState() begin end; }
codeunit 50666 "NB State Reader"
{
    Subtype = Test;
    [Test]
    procedure CleanBeforeTheRead() begin end;
    [Test]
    procedure ReadsTheState()
    var Kept: Text;
    begin
        READ;
    end;
}
"#;

const FIND_NAME: &str =
    r#"O.SetRange("Object Type", O."Object Type"::Table); O.SetRange("Object ID", 50600); O.FindFirst();"#;

fn assert_kept_state_marks(writer: &str, read: &str, tests: usize) {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let writer = writer.replace("FIND;", FIND_NAME);
    let main = KEEPS_IN_STATE.replace("WRITER", &writer).replace("READ;", read);
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("main", &["live", "stub", platform], &main),
    ];
    let opts = RunOptions {
        required_isolation: true,
        ..Default::default()
    };
    assert_marks(
        &run_marks_with(apps, None, &opts),
        "moved-table-stub-of-dependency",
        tests,
    );
}

const READ_STORAGE: &str =
    "if not IsolatedStorage.Get('name', Kept) then Error('no value'); if Kept <> 'NB Mark Row' then Error('name')";
const READ_SEQUENCE: &str = "if NumberSequence.Current('NBS') <> 50600 then Error('number')";

#[test]
fn a_later_codeunit_that_reads_isolated_storage_install_code_wrote_carries_the_marks() {
    let writer = "Subtype = Install; trigger OnInstallAppPerCompany() var O: Record AllObj; begin FIND; \
                  IsolatedStorage.Set('name', O.\"Object Name\"); end;";
    assert_kept_state_marks(writer, READ_STORAGE, 3);
}

#[test]
fn a_later_codeunit_that_reads_a_number_sequence_install_code_wrote_carries_the_marks() {
    let writer = "Subtype = Install; trigger OnInstallAppPerCompany() var O: Record AllObj; begin FIND; \
                  NumberSequence.Insert('NBS', O.\"Object ID\"); end;";
    assert_kept_state_marks(writer, READ_SEQUENCE, 3);
}

#[test]
fn a_later_codeunit_that_reads_a_number_sequence_a_disabled_codeunit_committed_carries_the_marks() {
    let writer = "Subtype = Test; RequiredTestIsolation = Disabled; [Test] procedure KeepsTheNumber() var O: Record \
                  AllObj; begin FIND; NumberSequence.Insert('NBS', O.\"Object ID\"); Commit(); end;";
    assert_kept_state_marks(writer, READ_SEQUENCE, 4);
}

/// One install routine keeps the name in a single instance, a later one writes it to a table.
#[test]
fn a_table_install_code_wrote_from_a_single_instance_carries_the_marks_of_the_routine_that_filled_it() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let tables = &LEFT_PLAIN[..LEFT_PLAIN.find("codeunit").expect("a test codeunit")];
    let installer = r#"
codeunit 50660 "NB Kept Single" { SingleInstance = true; var Kept: Text; procedure Set(V: Text) begin Kept := V; end; procedure Get(): Text begin exit(Kept); end; }
codeunit 50637 "NB Fill Single"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var O: Record AllObj; Single: Codeunit "NB Kept Single";
    begin
        O.SetRange("Object Type", O."Object Type"::Table);
        O.SetRange("Object ID", 50600);
        O.FindFirst();
        Single.Set(O."Object Name");
    end;
}
"#;
    let second = r#"
codeunit 50638 "NB Not Single"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Other: Record "NB Mark Other";
    begin
        Other.Id := 1;
        Other.Insert();
    end;
}
codeunit 50640 "NB Write Single"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Plain: Record "NB Mark Plain"; Single: Codeunit "NB Kept Single";
    begin
        Plain.Id := 1;
        if Single.Get() = '' then exit;
        Plain.Insert();
    end;
}
"#;
    let readers = r#"
codeunit 50669 "NB Single Table Reader"
{
    Subtype = Test;
    [Test]
    procedure CleanRowOfTheRoutineWithoutTheSingle()
    var Other: Record "NB Mark Other";
    begin
        if not Other.Get(1) then Error('no row');
    end;
    [Test]
    procedure ReadsTheRow()
    var Plain: Record "NB Mark Plain";
    begin
        if not Plain.Get(1) then Error('no row');
    end;
}
"#;
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app(
            "main",
            &["live", "stub", platform],
            &format!("{installer}{second}{tables}{readers}"),
        ),
    ];
    assert_marks(&run_marks(apps), "moved-table-stub-of-dependency", 2);
}

/// A manual binding an earlier install routine left runs in a later one with no other use of the instance that keeps it:
/// a bound single instance, a bound instance a single instance holds, and a value an event argument handed that one.
#[test]
fn a_table_install_code_wrote_from_a_bound_subscriber_carries_the_marks_of_the_earlier_routines() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let tables = &LEFT_PLAIN[..LEFT_PLAIN.find("codeunit").expect("a test codeunit")];
    let installer = r#"
table 50635 "NB Mark From Held" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50636 "NB Mark Unused" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50642 "NB Publisher"
{
    procedure Fill() begin OnFill(); end;
    [IntegrationEvent(false, false)] local procedure OnFill() begin end;
}
codeunit 50643 "NB Bound Single"
{
    SingleInstance = true;
    EventSubscriberInstance = Manual;
    var Kept: Integer;
    procedure Keep(V: Integer) begin Kept := V; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Publisher", 'OnFill', '', false, false)]
    local procedure Fill()
    var Plain: Record "NB Mark Plain";
    begin
        if Kept = 0 then exit;
        Plain.Id := 1;
        Plain.Insert();
    end;
}
codeunit 50644 "NB Bound Held"
{
    EventSubscriberInstance = Manual;
    var Kept: Integer;
    procedure Keep(V: Integer) begin Kept := V; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Publisher", 'OnFill', '', false, false)]
    local procedure Fill()
    var FromHeld: Record "NB Mark From Held";
    begin
        if Kept = 0 then exit;
        FromHeld.Id := Kept;
        FromHeld.Insert();
    end;
}
codeunit 50645 "NB Holder"
{
    SingleInstance = true;
    var Held: Codeunit "NB Bound Held";
    procedure Bind(V: Integer) begin Held.Keep(V); BindSubscription(Held); end;
}
codeunit 50646 "NB Bind Them"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var O: Record AllObj; Single: Codeunit "NB Bound Single"; Holder: Codeunit "NB Holder";
    begin
        O.SetRange("Object Type", O."Object Type"::Table);
        O.SetRange("Object ID", 50600);
        O.FindFirst();
        Single.Keep(O."Object ID");
        BindSubscription(Single);
        Holder.Bind(1);
    end;
}
codeunit 50647 "NB Raise Fill"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Publisher: Codeunit "NB Publisher";
    begin
        Publisher.Fill();
    end;
}
"#;
    let readers = r#"
codeunit 50669 "NB Bound Table Reader"
{
    Subtype = Test;
    [Test]
    procedure CleanTableNoRoutineWrote()
    var Unused: Record "NB Mark Unused";
    begin
        if not Unused.IsEmpty() then Error('rows');
    end;
    [Test]
    procedure ReadsTheRowOfTheBoundSingle()
    var Plain: Record "NB Mark Plain";
    begin
        if not Plain.Get(1) then Error('no row');
    end;
    [Test]
    procedure ReadsTheRowOfTheHeldInstance()
    var FromHeld: Record "NB Mark From Held";
    begin
        if not FromHeld.Get(1) then Error('no row');
    end;
}
"#;
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app(
            "main",
            &["live", "stub", platform],
            &format!("{installer}{tables}{readers}"),
        ),
    ];
    assert_marks(&run_marks(apps), "moved-table-stub-of-dependency", 3);
}

/// A later routine hands a bound instance a value through an event; the routine after it reads the value through the
/// single instance that holds the instance, which the handing routine did not use.
#[test]
fn a_value_an_event_handed_a_bound_subscriber_carries_the_marks_through_the_instance_that_holds_it() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let tables = &LEFT_PLAIN[..LEFT_PLAIN.find("codeunit").expect("a test codeunit")];
    let installer = r#"
codeunit 50642 "NB Publisher"
{
    procedure Hand(V: Integer) begin OnHand(V); end;
    [IntegrationEvent(false, false)] local procedure OnHand(V: Integer) begin end;
}
codeunit 50644 "NB Bound Held"
{
    EventSubscriberInstance = Manual;
    var Kept: Integer;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Publisher", 'OnHand', '', false, false)]
    local procedure Keep(V: Integer) begin Kept := V; end;
    procedure Get(): Integer begin exit(Kept); end;
}
codeunit 50645 "NB Holder"
{
    SingleInstance = true;
    var Held: Codeunit "NB Bound Held";
    procedure Bind() begin BindSubscription(Held); end;
    procedure Get(): Integer begin exit(Held.Get()); end;
}
codeunit 50646 "NB Bind It"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Holder: Codeunit "NB Holder";
    begin
        Holder.Bind();
    end;
}
codeunit 50647 "NB Hand Over"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var O: Record AllObj; Publisher: Codeunit "NB Publisher";
    begin
        O.SetRange("Object Type", O."Object Type"::Table);
        O.SetRange("Object ID", 50600);
        O.FindFirst();
        Publisher.Hand(O."Object ID");
    end;
}
codeunit 50648 "NB Write Held"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var Plain: Record "NB Mark Plain"; Holder: Codeunit "NB Holder";
    begin
        Plain.Id := Holder.Get();
        Plain.Insert();
    end;
}
"#;
    let readers = r#"
codeunit 50669 "NB Held Value Reader"
{
    Subtype = Test;
    [Test]
    procedure CleanTableNoRoutineWrote()
    var Other: Record "NB Mark Other";
    begin
        if not Other.IsEmpty() then Error('rows');
    end;
    [Test]
    procedure ReadsTheRow()
    var Plain: Record "NB Mark Plain";
    begin
        if not Plain.Get(50600) then Error('no row');
    end;
}
"#;
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app(
            "main",
            &["live", "stub", platform],
            &format!("{installer}{tables}{readers}"),
        ),
    ];
    assert_marks(&run_marks(apps), "moved-table-stub-of-dependency", 2);
}

/// Runner 130450 gives a codeunit's numbers to the later ones and drops its isolated storage writes: only the mark of the
/// numbers goes with them, not the one of the dropped writes.
#[test]
fn numbers_a_rolled_back_codeunit_took_carry_no_mark_of_its_isolated_storage_writes() {
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let main = r#"
codeunit 50664 "NB Numbers Setup"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        IsolatedStorage.Set('plain', 'kept');
        NumberSequence.Insert('NBS', 1);
    end;
}
codeunit 50665 "NB Numbers Writer"
{
    Subtype = Test;
    [Test]
    procedure WritesBoth()
    var O: Record AllObj; N: BigInteger;
    begin
        O.SetRange("Object Type", O."Object Type"::Table);
        O.SetRange("Object ID", 50600);
        O.FindFirst();
        IsolatedStorage.Set('dropped', O."Object Name");
        N := NumberSequence.Next('NBS');
        N := NumberSequence.Next('NBS');
    end;
}
codeunit 50666 "NB Numbers Reader"
{
    Subtype = Test;
    [Test]
    procedure CleanReadsWhatInstallStored()
    var Kept: Text;
    begin
        if not IsolatedStorage.Get('plain', Kept) then Error('no value');
    end;
    [Test]
    procedure ReadsTheNumber()
    begin
        if NumberSequence.Current('NBS') <> 2 then Error('number %1', NumberSequence.Current('NBS'));
    end;
}
"#;
    let apps = vec![
        app("live", &[], MARK_LIVE),
        app("stub", &["live"], MARK_STUB),
        app("main", &["live", "stub", platform], main),
    ];
    let opts = RunOptions {
        required_isolation: true,
        strict_order: true,
        ..Default::default()
    };
    // `WritesBoth` itself carries it.
    let rt = run_marks_with(apps, None, &opts);
    let flagged: Vec<_> = (rt.results().iter())
        .map(|r| {
            (
                r.test.clone(),
                matches!(r.outcome, Outcome::Pass),
                !r.assumptions.is_empty(),
            )
        })
        .collect();
    let want = [
        ("WritesBoth", true, true),
        ("CleanReadsWhatInstallStored", true, false),
        ("ReadsTheNumber", true, true),
    ];
    assert_eq!(flagged, want.map(|(t, p, f)| (t.into(), p, f)));
}

//! Under the runner's shadow permissions (ADR-062 stage 4) a report declaring `InherentPermissions` keeps main's answer: its session
//! holds permissions but is not lowered, so neither the lowered arm nor the twin cells apply. (1) A static SaveAs that a SubstituteReport
//! redirects is refused for the original with the reason of its schema on main, with the switch off and on. (2) `Report.Run(Id)`
//! of the report of corpus PR 2075 keeps main's refusal with the switch on, as with it off: the shadow set is not a lowering. The switch is
//! process-wide and cannot be turned off again, hence a binary of its own: the run without it comes first.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};
use std::sync::Arc;

const BASE: &str = r#"
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper")
        {
        }
    }
}

codeunit 131006 "Permissions Mock"
{
    SingleInstance = true;
    var
        PermissionTestHelper: DotNet PermissionTestHelper;
        Started: Boolean;
    procedure Start()
    begin
        PermissionTestHelper := PermissionTestHelper.PermissionTestHelper();
        Started := true;
    end;
    procedure Stop()
    begin
        if not Started then
            exit;
        Started := false;
        PermissionTestHelper.Dispose();
    end;
    procedure Assign(RoleID: Code[20])
    begin
        if not Started then
            exit;
        PermissionTestHelper.AddEffectivePermissionSet(RoleID);
    end;
    procedure Set(RoleID: Code[20])
    begin
        if not Started then
            exit;
        PermissionTestHelper.Clear();
        Assign('All Objects');
        Assign(RoleID);
    end;
    procedure SetExactPermissionSet(RoleID: Code[20])
    begin
        if not Started then
            exit;
        PermissionTestHelper.Clear();
        Assign(RoleID);
    end;
    procedure ClearAssignments()
    begin
        if not Started then
            exit;
        PermissionTestHelper.Clear();
    end;
}


permissionset 131006 "All Objects"
{
    Assignable = true;
    Permissions = table * = X, report * = X, codeunit * = X, page * = X, xmlport * = X, query * = X;
}

permissionset 131007 "D365 Full Access"
{
    Assignable = true;
    Permissions = tabledata * = RIMD, codeunit * = X;
}

codeunit 130302 "Set State Test Run"
{
    SingleInstance = true;
    trigger OnRun()
    var
        PermissionsMock: Codeunit "Permissions Mock";
    begin
        PermissionsMock.Start();
        PermissionsMock.Set('D365 Full Access');
    end;
}
"#;

const MAIN: &str = r#"
table 51600 "SH Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 51601 "SH Log"
{
    SingleInstance = true;
    var Text: Text;
    procedure Add(T: Text) begin Text += T + ';'; end;
    procedure Get(): Text begin exit(Text); end;
}
report 51602 "SH Original"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "SH Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() var Log: Codeunit "SH Log"; begin Log.Add('original init'); end;
}
report 51603 "SH Plain"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset { dataitem(Row; "SH Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnInitReport() var Log: Codeunit "SH Log"; begin Log.Add('plain init'); end;
}
codeunit 51604 "SH Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    begin
        if ReportId = 51602 then
            NewReportId := 51603;
    end;
}
codeunit 51605 "SH Tests"
{
    Subtype = Test;
    [Test]
    procedure SaveAs_OriginalReplacedByPlain()
    var
        Row: Record "SH Row" temporary;
        Log: Codeunit "SH Log";
        OutS: OutStream;
        Result: Boolean;
    begin
        Row.Data.CreateOutStream(OutS);
        Result := Report.SaveAs(Report::"SH Original", '', ReportFormat::Xml, OutS);
        Error('log=%1', Log.Get());
    end;
}
"#;

/// The twin cells' shape with no subscriber bound (a bound SubstituteReport that changes nothing is refused for a declaring report).
const MEASURED: &str = r#"
table 51600 "SH Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
report 51606 "SH Measured"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "SH Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Entry: Record "SH Entry"; begin Entry.Name := 'a'; if Entry.Insert() then; end;
}
table 51608 "SH Entry" { fields { field(1; Name; Text[50]) { } } keys { key(PK; Name) { Clustered = true; } } }
codeunit 51609 "SH Disabled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test]
    procedure RunIdFalse_Disabled()
    var
        Entry: Record "SH Entry";
    begin
        Report.Run(Report::"SH Measured", false);
        Error('entries=%1', Entry.Count());
    end;
}
codeunit 51610 "SH Method Restrictive"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test]
    [TestPermissions(TestPermissions::Restrictive)]
    procedure RunIdFalse_MethodRestrictive()
    var
        Entry: Record "SH Entry";
    begin
        Report.Run(Report::"SH Measured", false);
        Error('entries=%1', Entry.Count());
    end;
}
codeunit 51611 "SH Method Disabled"
{
    Subtype = Test;
    [Test]
    [TestPermissions(TestPermissions::Disabled)]
    procedure RunIdFalse_MethodDisabled()
    var
        Entry: Record "SH Entry";
    begin
        Report.Run(Report::"SH Measured", false);
        Error('entries=%1', Entry.Count());
    end;
}
codeunit 51607 "SH Measured Tests"
{
    Subtype = Test;
    [Test]
    procedure RunIdFalse_Plain()
    var
        Entry: Record "SH Entry";
    begin
        Report.Run(Report::"SH Measured", false);
        Error('entries=%1', Entry.Count());
    end;

    [Test]
    procedure RunId_Measured()
    var
        Entry: Record "SH Entry";
    begin
        Report.Run(Report::"SH Measured");
        Error('entries=%1', Entry.Count());
    end;
}
"#;

/// A usable .NET host that nothing calls (PermissionTestHelper is a registry type).
struct HasDotNet;

impl al_host::dotnet::DotNetHost for HasDotNet {
    fn availability(&self) -> Result<(), al_host::dotnet::DotNetUnavailable> {
        Ok(())
    }
    fn open_session(&self, cfg: &al_host::dotnet::DotNetSessionConfig) -> Box<dyn al_host::dotnet::DotNetSession> {
        al_host::dotnet::NoDotNet.open_session(cfg)
    }
}

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    }
}

/// The outcome of the test `name`, which (by the final `Error`) carries the log of the triggers that ran.
fn run(main: &str, name: &str) -> Outcome {
    let manifest = |p: &str| Manifest {
        unsourced: Default::default(),
        implied_dependencies: Vec::new(),
        links: Default::default(),
        propagate_dependencies: None,
        listed_dependencies: None,
        publisher: p.into(),
        version: "1.0.0.0".into(),
        resources: vec![],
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
    };
    let rt = CorpusRuntime::try_run_suites_with(
        vec![app("main", &["base"], main), app("base", &[], BASE)],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        &[manifest("Me"), manifest("Microsoft")],
        &Default::default(),
        None,
        al_vm::dotnet::DotNetConfig {
            host: Arc::new(HasDotNet),
            ..Default::default()
        },
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .expect("the run starts");
    rt.results()
        .iter()
        .find(|r| r.test == name)
        .expect("ran")
        .outcome
        .clone()
}

#[test]
fn a_declaring_report_answers_the_same_under_the_shadow_run() {
    let (saveas, measured, disabled) = (
        "SaveAs_OriginalReplacedByPlain",
        "RunId_Measured",
        "RunIdFalse_Disabled",
    );
    // A served run ends in the test's own error, which names the log rows.
    let served = |o: &Outcome| matches!(o, Outcome::Fail(m) if m.contains("entries=1"));
    let (saveas_off, measured_off) = (run(MAIN, saveas), run(MEASURED, measured));
    assert!(al_builtins::permission_shadow::take_all().is_empty());
    assert!(!matches!(saveas_off, Outcome::NotRun(_)), "{saveas_off:?}");
    // No permission is lowered without a `[TestPermissions]` of the method, or with `Disabled`.
    assert!(served(&measured_off), "{measured_off:?}");
    for name in ["RunIdFalse_MethodDisabled", disabled] {
        let off = run(MEASURED, name);
        assert!(served(&off), "{name}: {off:?}");
    }
    // A method that says `Restrictive` in a `Disabled` codeunit ends as the `Disabled` method does. Measured on a real BC 28.5
    // container with this source (standalone probe q1224-sh, result standalone-q1224-sh-e0bc56a13da5: both tests ended the
    // same way; BC raised its empty-report error there for every case of this source, which the runner does not).
    let method_off = run(MEASURED, "RunIdFalse_MethodRestrictive");
    assert!(served(&method_off), "{method_off:?}");
    al_builtins::permission_shadow::enable();
    assert_eq!(saveas_off, run(MAIN, saveas), "{saveas}");
    assert_eq!(measured_off, run(MEASURED, measured), "{measured}");
    // The shadow set is not a lowering.
    for name in [disabled, "RunIdFalse_Plain"] {
        let on = run(MEASURED, name);
        assert!(served(&on), "{name}: {on:?}");
    }
    let method_on = run(MEASURED, "RunIdFalse_MethodRestrictive");
    assert!(served(&method_on), "{method_on:?}");
}

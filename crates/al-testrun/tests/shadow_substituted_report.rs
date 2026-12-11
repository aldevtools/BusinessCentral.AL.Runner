//! The shadow run (ADR-062 stage 4) of a static SaveAs that a SubstituteReport redirects from a report declaring
//! `InherentPermissions` to a plain one: the substitution decision (`substituted_start_admitted`) goes through the shadow diagnostic
//! handling, so with the switch on the runner-assigned set records an `unknown` line and the run continues as with the switch off.
//! The switch is process-wide and cannot be turned off again, hence a binary of its own: the run without it comes first.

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

/// The test's result: its outcome, which (by the final `Error`) carries the log of the triggers that ran.
fn run() -> Outcome {
    let manifest = |p: &str| Manifest {
        implied_dependencies: Vec::new(),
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
        platform_internals_visible_to: Vec::new(),
        symbols: vec![],
    };
    let rt = CorpusRuntime::try_run_suites_with(
        vec![app("main", &["base"], MAIN), app("base", &[], BASE)],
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
        .find(|r| r.test == "SaveAs_OriginalReplacedByPlain")
        .expect("ran")
        .outcome
        .clone()
}

#[test]
fn a_substituted_saveas_continues_under_the_shadow_run_as_without_it() {
    let off = run();
    assert!(al_builtins::permission_shadow::take_all().is_empty());
    al_builtins::permission_shadow::enable();
    let on = run();
    assert_eq!(off, on, "the shadow run changes no outcome");
    let Outcome::Fail(msg) = &on else { panic!("{on:?}") };
    assert!(
        msg.contains("log=plain init;"),
        "the replacement's OnInitReport ran: {msg}"
    );
    let notes = al_builtins::permission_shadow::take_all();
    assert!(
        notes.iter().any(|l| l.contains("unknown\tsubstituted start\t")),
        "{notes:?}"
    );
}

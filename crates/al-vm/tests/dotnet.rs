//! ADR-014 in the VM, with a fake host that records every request: call order (registry, host,
//! refusal), release queue, marshalling, errors, policy. The real sidecar is exercised by
//! `al-test-cli/tests/dotnet_sidecar.rs`.

use al_builtins::native::Signal;
use al_builtins::value::{DotNetObject, Value};
use al_host::dotnet::*;
use al_sema::workspace::AppSource;
use al_vm::dotnet::policy::Policy;
use al_vm::dotnet::registry::{MemberKind, Pin, Registry, RegistryMember, RegistryType};
use al_vm::dotnet::{DotNetConfig, UNAVAILABLE};
use al_vm::{Engine, Session};
use std::rc::Rc;
use std::sync::{Arc, Mutex};

#[derive(Clone, Debug, PartialEq)]
enum Req {
    Open,
    Construct(String, Vec<DotNetArg>),
    Invoke(DotNetTarget, String, Vec<DotNetArg>),
    InvokeGeneric(DotNetTarget, String, String, Vec<DotNetArg>),
    Get(DotNetTarget, String),
    Set(DotNetTarget, String, DotNetValue),
    Release(Vec<u64>),
    StreamWrite(u64, Vec<u8>),
    StreamRead(u64),
    Close,
}

type Script = Arc<dyn Fn(&Req) -> Result<DotNetReply, DotNetFailure> + Send + Sync>;

#[derive(Clone)]
struct Fake {
    log: Arc<Mutex<Vec<Req>>>,
    script: Script,
    avail: Result<(), DotNetUnavailable>,
}

impl Fake {
    fn new(script: impl Fn(&Req) -> Result<DotNetReply, DotNetFailure> + Send + Sync + 'static) -> Fake {
        Fake {
            log: Default::default(),
            script: Arc::new(script),
            avail: Ok(()),
        }
    }
    fn log(&self) -> Vec<Req> {
        self.log.lock().unwrap().clone()
    }
    /// The requests that are not `Open`/`Release`/`Close` bookkeeping.
    fn calls(&self) -> Vec<Req> {
        self.log()
            .into_iter()
            .filter(|r| !matches!(r, Req::Open | Req::Release(_) | Req::Close))
            .collect()
    }
}

struct FakeSession(Fake);

impl FakeSession {
    fn go(&mut self, r: Req) -> Result<DotNetReply, DotNetFailure> {
        self.0.log.lock().unwrap().push(r.clone());
        (self.0.script)(&r)
    }
}

impl DotNetSession for FakeSession {
    fn set_region_culture(&mut self, _: Option<&str>) -> Result<(), DotNetFailure> {
        Ok(())
    }
    fn construct(&mut self, ty: &DotNetType, args: Vec<DotNetArg>) -> Result<DotNetReply, DotNetFailure> {
        self.go(Req::Construct(ty.name.clone(), args))
    }
    fn invoke(&mut self, t: DotNetTarget, m: &str, a: Vec<DotNetArg>) -> Result<DotNetReply, DotNetFailure> {
        self.go(Req::Invoke(t, m.into(), a))
    }
    fn invoke_generic(
        &mut self,
        t: DotNetTarget,
        m: &str,
        g: &DotNetType,
        a: Vec<DotNetArg>,
    ) -> Result<DotNetReply, DotNetFailure> {
        self.go(Req::InvokeGeneric(t, m.into(), g.name.clone(), a))
    }
    fn get_property(&mut self, t: DotNetTarget, n: &str) -> Result<DotNetReply, DotNetFailure> {
        self.go(Req::Get(t, n.into()))
    }
    fn set_property(&mut self, t: DotNetTarget, n: &str, v: DotNetValue) -> Result<DotNetReply, DotNetFailure> {
        self.go(Req::Set(t, n.into(), v))
    }
    fn stream_write(&mut self, handle: DotNetHandle, bytes: &[u8]) -> Result<(), DotNetFailure> {
        self.0
            .log
            .lock()
            .unwrap()
            .push(Req::StreamWrite(handle, bytes.to_vec()));
        Ok(())
    }
    fn stream_read(&mut self, handle: DotNetHandle, _max: Option<usize>) -> Result<Vec<u8>, DotNetFailure> {
        self.0.log.lock().unwrap().push(Req::StreamRead(handle));
        Ok(b"hello".to_vec())
    }
    /// Handle 8 is the zone of the id `UTC` as the in-process stand-in makes it (`linux_zone_host`).
    fn is_in_process_utc_zone(&self, handle: DotNetHandle) -> bool {
        handle == 8
    }
    /// The id the last zone lookup asked for (`linux_zone_host`: handle 8 is `UTC`, handle 7 every other id).
    fn zone_id(&self, handle: DotNetHandle) -> Option<String> {
        self.0.log().iter().rev().find_map(|r| match r {
            Req::Invoke(DotNetTarget::Static(_), m, a) if m == "FindSystemTimeZoneById" => {
                match a.first().map(|a| &a.value) {
                    Some(DotNetValue::Str(s)) if (s == "UTC") == (handle == 8) => Some(s.clone()),
                    _ => None,
                }
            }
            _ => None,
        })
    }
    fn release(&mut self, handles: &[DotNetHandle]) {
        self.0.log.lock().unwrap().push(Req::Release(handles.to_vec()));
    }
    fn close(self: Box<Self>) {
        self.0.log.lock().unwrap().push(Req::Close);
    }
}

impl DotNetHost for Fake {
    fn availability(&self) -> Result<(), DotNetUnavailable> {
        self.avail.clone()
    }
    fn open_session(&self, _: &DotNetSessionConfig) -> Box<dyn DotNetSession> {
        self.log.lock().unwrap().push(Req::Open);
        Box::new(FakeSession(self.clone()))
    }
}

fn reply(v: DotNetValue) -> Result<DotNetReply, DotNetFailure> {
    Ok(DotNetReply::value(v))
}

fn handle(h: u64, ty: &str) -> DotNetValue {
    DotNetValue::Handle {
        handle: h,
        ty: ty.into(),
    }
}

const DOTNET: &str = "dotnet { assembly(\"netstandard\") {
    type(\"System.Convert\"; \"Convert\") { }
    type(\"System.Text.RegularExpressions.Regex\"; \"Regex\") { }
    type(\"System.Security.Cryptography.X509Certificates.X509Certificate2\"; \"X509Certificate2\") { }
    type(\"System.Uri\"; \"Uri\") { }
    type(\"System.Timers.Timer\"; \"Timer\") { }
    type(\"System.IO.Compression.ZipArchive\"; \"ZipArchive\") { }
    type(\"System.IO.Compression.ZipArchiveEntry\"; \"ZipArchiveEntry\") { }
    type(\"System.IO.MemoryStream\"; \"MemoryStream\") { }
    type(\"System.Text.Encoding\"; \"Encoding\") { }
    type(\"System.DateTime\"; \"ClrDateTime\") { }
    type(\"System.DateTimeOffset\"; \"ClrDateTimeOffset\") { }
    type(\"System.Byte\"; \"ClrByte\") { }
    type(\"System.Int32\"; \"ClrInt32\") { }
    type(\"System.Boolean\"; \"ClrBoolean\") { }
    type(\"System.TimeSpan\"; \"ClrTimeSpan\") { }
    type(\"System.Int64\"; \"ClrInt64\") { }
    type(\"System.IO.File\"; \"File\") { }
    type(\"System.IO.Directory\"; \"Directory\") { }
    type(\"System.IO.DirectoryInfo\"; \"DirectoryInfo\") { }
    type(\"System.IO.FileInfo\"; \"FileInfo\") { }
    type(\"System.Collections.IEnumerator\"; \"IEnumerator\") { }
    type(\"System.Array\"; \"Array\") { }
    type(\"System.Xml.XmlDocument\"; \"XmlDocument\") { }
    type(\"Microsoft.Dynamics.Nav.NavUserAccount.NavTenantSettingsHelper\"; \"NavTenantSettingsHelper\") { }
    type(\"System.Base64FormattingOptions\"; \"Base64FormattingOptions\") { }
    type(\"System.TimeZoneInfo\"; \"TimeZoneInfo\") { }
    type(\"Microsoft.Dynamics.Nav.Types.Base64UrlHelper\"; \"Base64UrlHelper\") { }
    type(\"Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookWriter\"; \"WorkbookWriter\") { }
    type(\"Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookReader\"; \"WorkbookReader\") { }
    type(\"Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorksheetWriter\"; \"WorksheetWriter\") { }
    type(\"Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorksheetReader\"; \"WorksheetReader\") { }
    type(\"Microsoft.Dynamics.Nav.AzureKeyVaultClient.AzureKeyVaultAppSecretProvider\"; \"AkvProvider\") { }
    type(\"Microsoft.Dynamics.Nav.Types.ALConfigSettings\"; \"ALConfigSettings\") { }
    type(\"Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper\"; \"NavUserAccountHelper\") { }
    type(\"Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper\"; \"PermissionTestHelper\") { }
    type(\"Microsoft.Dynamics.Nav.Runtime.NavTestExecution\"; \"NavTestExecution\") { }
    type(\"Microsoft.Dynamics.Nav.Service.CopilotApi.AL.ALCopilotFunctions\"; \"ALCopilotFunctions\") { }
    type(\"Microsoft.Dynamics.Nav.AzureADGraphClient.GraphQuery\"; \"GraphQuery\") { }
    type(\"Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo\"; \"UserInfo\") { }
    type(\"Microsoft.Dynamics.Nav.LicensingService.Model.ServicePlanInfo\"; \"ServicePlanInfo\") { }
    type(\"Microsoft.Dynamics.Nav.LicensingService.Model.TenantInfo\"; \"TenantInfo\") { }
    type(\"Microsoft.Dynamics.Nav.LicensingService.Model.LicenseInfo\"; \"LicenseInfo\") { }
  }
  assembly(\"mscorlib\") {
    type(\"System.IO.Stream\"; \"Stream\") { }
    type(\"System.IO.StreamReader\"; \"StreamReader\") { }
    type(\"System.Object\"; \"ClrObject\") { }
    type(\"System.Byte[]\"; \"ClrBytes\") { }
    type(\"System.IO.MemoryStream\"; \"MsMemoryStream\") { }
    type(\"System.Environment\"; \"Environment\") { }
    type(\"System.EnvironmentVariableTarget\"; \"EnvironmentVariableTarget\") { }
    type(\"System.Text.StringBuilder\"; \"StringBuilder\") { }
    type(\"System.String\"; \"ClrString\") { }
    type(\"System.Collections.Generic.Dictionary`2\"; \"GenDict\") { }
    type(\"System.Collections.Generic.List`1\"; \"GenList\") { }
    type(\"System.Collections.Generic.KeyValuePair`2\"; \"GenKvp\") { }
    type(\"System.Collections.Generic.Queue`1\"; \"GenQueue\") { }
    type(\"System.Type\"; \"ClrType\") { }
  }
  assembly(\"Microsoft.Exchange.WebServices\") { type(\"Microsoft.Exchange.WebServices.Data.ExchangeService\"; \"ExchangeService\") { } }
  assembly(\"Microsoft.Dynamics.Nav.ImageProcessing\") { type(\"Microsoft.Dynamics.Nav.ImageProcessing.ImageHandler\"; \"ImageHandler\") { } }
}\n";

const TABLE: &str = r#"
table 60008 "ALT Blob"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(3; Data; Blob) { }
    }
    keys { key(PK; "Code") { } }
}
"#;

struct Ran {
    result: Result<Value, Signal>,
    /// Kept so the session (and its host session) lives until the `Ran` is dropped.
    #[allow(dead_code)]
    session: Option<Session>,
}

fn compile(
    vars: &str,
    body: &str,
    ret: &str,
) -> (std::sync::Arc<al_ir::Program>, Vec<Vec<Option<String>>>, usize, usize) {
    compile_extra(vars, body, ret, "")
}

/// `compile` with `extra`, more procedures of the codeunit (text after `F`).
fn compile_extra(
    vars: &str,
    body: &str,
    ret: &str,
    extra: &str,
) -> (std::sync::Arc<al_ir::Program>, Vec<Vec<Option<String>>>, usize, usize) {
    compile_in("", vars, body, ret, extra)
}

/// As `compile_extra`, with `head` before `procedure F()` (for example a `Subtype` and an attribute of `F`).
fn compile_in(
    head: &str,
    vars: &str,
    body: &str,
    ret: &str,
    extra: &str,
) -> (std::sync::Arc<al_ir::Program>, Vec<Vec<Option<String>>>, usize, usize) {
    let src = format!(
        "{DOTNET}{TABLE}\ncodeunit 50100 C {{ {head}procedure F(){ret} var {vars} begin {body} end; {extra} }}"
    );
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), src)],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "F")
        .unwrap();
    (l.program, blocked, oi, ri)
}

fn run_with(cfg: DotNetConfig, vars: &str, body: &str, ret: &str) -> Ran {
    run_setup(cfg, vars, body, ret, |_| {})
}

/// As `run_with`, after `setup` has changed the session (for example `in_test_codeunit`).
fn run_setup(cfg: DotNetConfig, vars: &str, body: &str, ret: &str, setup: impl FnOnce(&mut Session)) -> Ran {
    run_extra(cfg, vars, body, ret, "", setup)
}

/// `run_setup` with `extra`, more procedures of the codeunit.
fn run_extra(
    cfg: DotNetConfig,
    vars: &str,
    body: &str,
    ret: &str,
    extra: &str,
    setup: impl FnOnce(&mut Session),
) -> Ran {
    run_on_host(cfg, al_host::Host::default(), vars, body, ret, extra, setup)
}

/// `run_extra` on `host` (for example another clock).
fn run_on_host(
    cfg: DotNetConfig,
    host: al_host::Host,
    vars: &str,
    body: &str,
    ret: &str,
    extra: &str,
    setup: impl FnOnce(&mut Session),
) -> Ran {
    let (program, blocked, oi, ri) = compile_extra(vars, body, ret, extra);
    if let Some(Some(r)) = blocked.get(oi).and_then(|o| o.get(ri)) {
        return Ran {
            result: Err(Signal::unsupported(r.clone())),
            session: None,
        };
    }
    let engine = Engine::with_dotnet(program, blocked, cfg);
    let mut s = Session::with_host(engine, host);
    setup(&mut s);
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    Ran {
        result,
        session: Some(s),
    }
}

/// `run` on an engine that runs as `bc` (a BC version such as "28.5"; `None` is the newest).
fn run_as(bc: Option<&str>, vars: &str, body: &str, ret: &str) -> Ran {
    let (program, blocked, oi, ri) = compile(vars, body, ret);
    let target = bc.map(|v| al_version::Target::for_bc(al_version::BcVersion::parse(v).unwrap()));
    let engine = Engine::with_config(program, blocked, target, cfg(&no_host()));
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    Ran {
        result,
        session: Some(s),
    }
}

fn cfg(host: &Fake) -> DotNetConfig {
    DotNetConfig {
        host: Arc::new(host.clone()),
        registry: Arc::new(Registry::builtin()),
        policy: Arc::new(Policy::builtin()),
        ..DotNetConfig::default()
    }
}

fn run(host: &Fake, vars: &str, body: &str, ret: &str) -> Ran {
    run_with(cfg(host), vars, body, ret)
}

fn unsupported(r: &Ran) -> String {
    match &r.result {
        Err(Signal::Unsupported(s)) => s.to_string(),
        other => panic!("expected Unsupported, got {other:?}"),
    }
}

fn text(r: Ran) -> String {
    match r.result {
        Ok(Value::Text(s)) | Ok(Value::Code(s)) => s.to_string(),
        other => panic!("{other:?}"),
    }
}

// ---- call order -------------------------------------------------------------------------

fn convert_script() -> Fake {
    Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a) if t.name == "System.Convert" && m == "ToBase64String" => {
            let DotNetValue::Str(s) = &a[0].value else {
                panic!("{a:?}")
            };
            reply(DotNetValue::Str(format!("b64({s})")))
        }
        other => panic!("unexpected request {other:?}"),
    })
}

#[test]
fn a_call_on_the_declared_type_reaches_the_host_with_the_clr_type_and_member() {
    let host = convert_script();
    let r = run(&host, "C: DotNet Convert;", "exit(C.ToBase64String('hi'));", ": Text");
    assert_eq!(text(r), "b64(hi)");
    let log = host.log();
    assert_eq!(log[0], Req::Open, "the session starts at the first call");
    assert!(
        matches!(&log[1], Req::Invoke(DotNetTarget::Static(t), m, _) if t.name == "System.Convert" && t.assembly == "netstandard" && m == "ToBase64String")
    );
    assert_eq!(
        log.last(),
        Some(&Req::Close),
        "the host session closes with the VM session"
    );
}

#[test]
fn a_run_that_never_calls_dotnet_starts_nothing() {
    let host = convert_script();
    let r = run(
        &host,
        "C: DotNet Convert; I: Integer;",
        "I := 1; exit(Format(I));",
        ": Text",
    );
    assert_eq!(text(r), "1");
    assert_eq!(host.log(), vec![], "no Open, no Close");
}

#[test]
fn without_a_host_the_call_is_refused_naming_the_type() {
    let r = run_with(
        DotNetConfig::default(),
        "C: DotNet Convert;",
        "exit(C.ToBase64String('hi'));",
        ": Text",
    );
    let why = unsupported(&r);
    assert!(why.starts_with(UNAVAILABLE), "{why}");
    assert!(
        why.contains("DotNet 'System.Convert' needs a .NET host; none is configured"),
        "{why}"
    );
}

#[test]
fn an_unavailable_host_refuses_with_its_reason_and_opens_no_session() {
    let mut host = convert_script();
    host.avail = Err(DotNetUnavailable(
        "needs the .NET 8 runtime; found 9.0.15; the sidecar needs Microsoft.NETCore.App 8.x".into(),
    ));
    let r = run(&host, "C: DotNet Convert;", "exit(C.ToBase64String('hi'));", ": Text");
    let why = unsupported(&r);
    assert!(why.starts_with(UNAVAILABLE) && why.contains("found 9.0.15"), "{why}");
    assert_eq!(host.log(), vec![]);
}

fn tenant_registry(hits: &'static std::sync::atomic::AtomicUsize) -> Registry {
    fn is_sandbox(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
        Ok(Value::Boolean(false))
    }
    let _ = hits;
    Registry::new(vec![RegistryType {
        clr_name: "Microsoft.Dynamics.Nav.NavUserAccount.NavTenantSettingsHelper".into(),
        members: vec![RegistryMember {
            name: "IsSandbox".into(),
            kind: MemberKind::Call,
            pin: Pin::Probe("test".into()),
            call: is_sandbox,
            call_ref: None,
        }],
    }])
    .unwrap()
}

#[test]
fn a_registered_type_is_served_by_the_registry_and_never_reaches_the_host() {
    static HITS: std::sync::atomic::AtomicUsize = std::sync::atomic::AtomicUsize::new(0);
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let mut c = cfg(&host);
    c.registry = Arc::new(tenant_registry(&HITS));
    let r = run_with(
        c,
        "H: DotNet NavTenantSettingsHelper; B: Boolean;",
        "B := H.IsSandbox(); exit(Format(B));",
        ": Text",
    );
    assert_eq!(text(r), "No");
    assert_eq!(host.log(), vec![], "not even a session was opened");
}

#[test]
fn an_unregistered_member_of_a_registered_type_is_refused_by_name_not_forwarded() {
    static HITS: std::sync::atomic::AtomicUsize = std::sync::atomic::AtomicUsize::new(0);
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let mut c = cfg(&host);
    c.registry = Arc::new(tenant_registry(&HITS));
    let r = run_with(
        c,
        "H: DotNet NavTenantSettingsHelper; B: Boolean;",
        "B := H.IsProduction(); exit(Format(B));",
        ": Text",
    );
    let why = unsupported(&r);
    assert!(why.contains("NavTenantSettingsHelper.IsProduction"), "{why}");
    assert!(why.contains("never forwarded"), "{why}");
    assert_eq!(host.log(), vec![]);
}

/// The test library's setter reaches `SetTestTenantEnvironmentType`; it changes nothing a test can see
/// (corpus:"PV Environment Testability", staging 8217373).
#[test]
fn set_test_tenant_environment_type_is_accepted_and_changes_nothing() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let mut c = cfg(&host);
    c.registry = Arc::new(Registry::builtin());
    let r = run_with(
        c,
        "H: DotNet NavTenantSettingsHelper; Before: Boolean; After: Boolean;",
        "Before := H.IsSandbox(); H.SetTestTenantEnvironmentType(not Before); After := H.IsSandbox(); exit(Format(Before = After));",
        ": Text",
    );
    assert_eq!(text(r), "Yes");
    assert_eq!(host.log(), vec![]);
}

/// `--environment` (owner decision 2026-10-15): the tenant helper answers what the chosen server
/// answers. SaaS is the probed oracle tier (IsSandbox Yes, IsProduction No, name ''); on-prem is
/// IsSandbox No and IsProduction Yes (an unprobed assumption required by Microsoft's codeunit
/// 134614, which expects IsSaaS false until the test library sets it).
#[test]
fn the_tenant_helper_follows_the_environment_of_the_host() {
    let answers = |env: Option<al_host::Environment>| {
        let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
        let (program, blocked, oi, ri) = compile(
            "H: DotNet NavTenantSettingsHelper;",
            "exit(Format(H.IsSandbox()) + Format(H.IsProduction()));",
            ": Text",
        );
        let engine = Engine::with_dotnet(program, blocked, cfg(&host));
        let mut s = match env {
            None => Session::new(engine),
            Some(e) => Session::with_host(engine, al_host::Host::default().in_environment(e)),
        };
        let inst = s.instance(oi);
        match s.call(oi, ri, inst, vec![]).map(|(v, _)| v) {
            Ok(Value::Text(t)) => t,
            other => panic!("{other:?}"),
        }
    };
    assert_eq!(answers(None), "YesNo", "the default is the probed SaaS-like sandbox");
    assert_eq!(answers(Some(al_host::Environment::Saas)), "YesNo");
    assert_eq!(answers(Some(al_host::Environment::OnPrem)), "NoYes");
}

#[test]
fn a_registry_member_without_a_pin_does_not_build() {
    fn nothing(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
        Ok(Value::Null)
    }
    let err = Registry::new(vec![RegistryType {
        clr_name: "X".into(),
        members: vec![RegistryMember {
            name: "M".into(),
            kind: MemberKind::Call,
            pin: Pin::Corpus("  ".into()),
            call: nothing,
            call_ref: None,
        }],
    }])
    .err()
    .expect("refused");
    assert!(
        err.contains("X.M") && err.contains("neither a corpus pin nor a probe"),
        "{err}"
    );
}

// ---- ADR-024: the clock and settled operands ---------------------------------------------

#[test]
fn datetime_now_is_the_host_clock_and_needs_no_dotnet_host() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(
        &host,
        "D: DotNet ClrDateTime; V: DateTime;",
        "V := D.Now; exit(CurrentDateTime() - V = 1);",
        ": Boolean",
    );
    assert!(matches!(r.result, Ok(Value::Boolean(true))), "{:?}", r.result);
}

#[test]
fn a_settled_integer_takes_part_in_arithmetic_and_a_settled_object_is_refused_with_its_type() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, _) if m == "Size" => reply(DotNetValue::Int32(7)),
        Req::Invoke(_, m, _) if m == "Thing" => reply(handle(5, "Some.Clr.Type")),
        other => panic!("{other:?}"),
    });
    let r = run(&host, "C: DotNet Convert;", "exit(C.Size() - 1);", ": Integer");
    assert!(matches!(r.result, Ok(Value::Integer(6))), "{:?}", r.result);
    let r = run(&host, "C: DotNet Convert;", "exit(C.Thing() + 1);", ": Integer");
    let why = unsupported(&r);
    assert!(why.contains("Some.Clr.Type") && why.contains("operand"), "{why}");
}

#[test]
fn a_null_string_is_empty_a_null_object_is_refused_and_ordering_a_string_is_refused() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, _) if m == "NullText" => reply(DotNetValue::NullString),
        Req::Invoke(_, m, _) if m == "NullThing" => reply(DotNetValue::Null),
        Req::Invoke(_, m, _) if m == "Name" => reply(DotNetValue::Str("Abc".into())),
        other => panic!("{other:?}"),
    });
    let r = run(&host, "C: DotNet Convert;", "exit(C.NullText() + 'x');", ": Text");
    assert!(matches!(&r.result, Ok(Value::Text(t)) if t == "x"), "{:?}", r.result);
    let r = run(&host, "C: DotNet Convert;", "exit(C.NullText() = '');", ": Boolean");
    assert!(matches!(r.result, Ok(Value::Boolean(true))), "{:?}", r.result);
    let r = run(&host, "C: DotNet Convert;", "exit(C.NullThing() + 'x');", ": Text");
    assert!(unsupported(&r).contains("null .NET object"));
    let r = run(&host, "C: DotNet Convert;", "exit(C.Name() = 'abc');", ": Boolean");
    assert!(
        matches!(r.result, Ok(Value::Boolean(false))),
        "case sensitive: {:?}",
        r.result
    );
    let r = run(&host, "C: DotNet Convert;", "exit(C.Name() < 'abc');", ": Boolean");
    assert!(unsupported(&r).contains("not pinned"));
    let r = run(&host, "C: DotNet Convert;", "exit(C.Name() < 'b');", ": Boolean");
    assert!(matches!(r.result, Ok(Value::Boolean(true))), "{:?}", r.result);
}

#[test]
fn copystream_into_a_dotnet_stream_hands_the_unread_bytes_to_the_host_and_ends_the_source() {
    let host = Fake::new(|r| match r {
        Req::Construct(..) => reply(handle(9, "System.IO.MemoryStream")),
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "M: DotNet MemoryStream; B: Record \"ALT Blob\" temporary; O: OutStream; I: InStream;",
        "B.Data.CreateOutStream(O); O.WriteText('abc'); B.Data.CreateInStream(I); M := M.MemoryStream(); CopyStream(M, I); exit(I.EOS());",
        ": Boolean",
    );
    assert!(matches!(r.result, Ok(Value::Boolean(true))), "{:?}", r.result);
    assert!(
        host.log().contains(&Req::StreamWrite(9, b"abc".to_vec())),
        "{:?}",
        host.log()
    );
}

/// assumption `instream-live-view`: CopyStream into a DotNet stream reads like ReadText, so a reader that read to the end of an
/// old content that was replaced by a shorter one refuses (BC returns freed memory there), and nothing reaches the host.
#[test]
fn copystream_into_a_dotnet_stream_refuses_a_reader_past_the_end_of_replaced_content() {
    let host = Fake::new(|r| match r {
        Req::Construct(..) => reply(handle(9, "System.IO.MemoryStream")),
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "M: DotNet MemoryStream; B: Record \"ALT Blob\" temporary; C: Record \"ALT Blob\" temporary; O: OutStream; I: InStream; T: Text;",
        "B.Code := 'a'; B.Insert(); B.Data.CreateOutStream(O); O.WriteText('abcdefghijkl'); B.Modify(); \
         C.Code := 'b'; C.Insert(); C.Data.CreateOutStream(O); O.WriteText('hello'); C.Modify(); C.CalcFields(Data); B.CalcFields(Data); \
         B.Data.CreateInStream(I); I.ReadText(T); B.Data := C.Data; M := M.MemoryStream(); CopyStream(M, I);",
        "",
    );
    let why = unsupported(&r);
    assert!(why.contains("stands past the end"), "{why}");
    assert!(
        !host.log().iter().any(|q| matches!(q, Req::StreamWrite(..))),
        "{:?}",
        host.log()
    );
}

#[test]
fn foreach_over_a_dotnet_value_uses_get_enumerator_move_next_and_current() {
    use std::sync::atomic::{AtomicI32, Ordering};
    let moves = Arc::new(AtomicI32::new(0));
    let m = moves.clone();
    let host = Fake::new(move |r| match r {
        Req::Invoke(DotNetTarget::Instance(1), g, _) if g == "GetEnumerator" => reply(handle(2, "Some.Enumerator")),
        Req::Invoke(DotNetTarget::Instance(2), g, _) if g == "MoveNext" => {
            reply(DotNetValue::Bool(m.fetch_add(1, Ordering::SeqCst) < 2))
        }
        Req::Get(DotNetTarget::Instance(2), g) if g == "Current" => {
            reply(DotNetValue::Int32(m.load(Ordering::SeqCst) * 10))
        }
        Req::Invoke(_, g, _) if g == "List" => reply(handle(1, "Some.Collection")),
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; N: Integer; T: Integer;",
        "foreach N in C.List() do T += N; exit(T);",
        ": Integer",
    );
    assert!(matches!(r.result, Ok(Value::Integer(30))), "{:?}", r.result);
}

// ---- Clear of a DotNet variable ----------------------------------------------------------

#[test]
fn clear_of_an_unassigned_dotnet_variable_changes_nothing_and_of_an_object_is_refused() {
    let host = Fake::new(|r| match r {
        Req::Construct(..) => reply(handle(4, "System.IO.MemoryStream")),
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "M: DotNet MemoryStream;",
        "Clear(M); exit(IsNull(M));",
        ": Boolean",
    );
    assert!(matches!(r.result, Ok(Value::Boolean(true))), "{:?}", r.result);
    let r = run(
        &host,
        "M: DotNet MemoryStream;",
        "M := M.MemoryStream(); Clear(M); exit(IsNull(M));",
        ": Boolean",
    );
    let why = unsupported(&r);
    assert!(
        why.contains("Clear") && why.contains("System.IO.MemoryStream") && why.contains("not pinned"),
        "{why}"
    );
}

// ---- a primitive held in a DotNet variable -----------------------------------------------

#[test]
fn a_dotnet_variable_can_hold_a_primitive_and_a_member_of_it_is_called_on_the_boxed_value() {
    // NPR BloomFilterTests: `ConversionOfByte255ToDotNet`: an AL Byte stored in a `DotNet Byte` variable.
    let host = Fake::new(|r| match r {
        Req::Get(DotNetTarget::Value(DotNetValue::DateTime(t)), n) if n == "Year" => {
            assert!(*t > 600_000_000_000_000_000, "{t}");
            reply(DotNetValue::Int32(2022))
        }
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "B: DotNet ClrByte; I: Integer;",
        "B := 255; I := B; exit(I);",
        ": Integer",
    );
    assert!(matches!(r.result, Ok(Value::Integer(255))), "{:?}", r.result);
    let r = run(&host, "B: DotNet ClrByte;", "B := 7; exit(Format(B));", ": Text");
    assert_eq!(text(r), "7");
    let r = run(
        &host,
        "D: DotNet ClrDateTime; V: DateTime; Y: Integer;",
        "V := CreateDateTime(DMY2Date(1, 1, 2022), 0T); D := V; Y := D.Year; exit(Y);",
        ": Integer",
    );
    assert!(matches!(r.result, Ok(Value::Integer(2022))), "{:?}", r.result);
}

// ---- policy ------------------------------------------------------------------------------

#[test]
fn policy_refusals_name_the_rule_and_never_reach_the_host() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(&host, "F: DotNet FileInfo;", "F := F.FileInfo('x');", "");
    let why = unsupported(&r);
    assert!(
        why.contains("System.IO.FileInfo") && why.contains("refused by policy"),
        "{why}"
    );
    let r = run(&host, "E: DotNet ExchangeService;", "E.Foo();", "");
    let why = unsupported(&r);
    assert!(
        why.contains("Microsoft.Exchange.WebServices") && why.contains("network"),
        "{why}"
    );
    assert_eq!(host.log(), vec![]);
}

#[test]
fn an_unregistered_server_class_is_refused_before_the_host() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(&host, "H: DotNet LicenseInfo;", "H.ToString();", "");
    let why = unsupported(&r);
    assert!(
        why.contains("server class") && why.contains("neither registered nor classified pure"),
        "{why}"
    );
    assert_eq!(host.log(), vec![]);
}

#[test]
fn a_server_class_on_the_pure_list_reaches_the_host() {
    let host = Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, _)
            if t.name == "Microsoft.Dynamics.Nav.Types.Base64UrlHelper" && m == "EncodeBase64UrlString" =>
        {
            reply(DotNetValue::Str("aGk".into()))
        }
        other => panic!("unexpected {other:?}"),
    });
    let r = run(
        &host,
        "H: DotNet Base64UrlHelper;",
        "exit(H.EncodeBase64UrlString('hi'));",
        ": Text",
    );
    assert_eq!(text(r), "aGk");
}

/// Owner decision 2026-10-29: the OpenXml spreadsheet classes are pure; the file name form of Create writes a file, in the
/// in-memory file system only (ADR-056): a name with no folder is refused before the host.
#[test]
fn a_workbook_is_created_in_memory_but_never_from_a_file_name_outside_a_folder() {
    let host = Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, _)
            if t.name == "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookWriter" && m == "Create" =>
        {
            reply(DotNetValue::Int32(1))
        }
        other => panic!("unexpected {other:?}"),
    });
    let r = run(&host, "W: DotNet WorkbookWriter;", "W.Create('x.xlsx');", "");
    let why = unsupported(&r);
    assert!(
        why.contains("WorkbookWriter.Create") && why.contains("folder of the file does not exist"),
        "{why}"
    );
    assert_eq!(host.log(), vec![]);
    // A call with no text argument reaches the host.
    let r = run(&host, "W: DotNet WorkbookWriter; N: Integer;", "N := W.Create(1);", "");
    assert!(r.result.is_ok(), "{:?}", r.result);
    assert!(!host.log().is_empty());
}

/// The App Key Vault provider without a key vault (corpus onprem-dotnet/lt-ty-dotnet/TyAkvProvider.al:84-152).
#[test]
fn the_key_vault_provider_without_a_key_vault_raises_the_pinned_errors() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(
        &host,
        "P: DotNet AkvProvider; S: Text;",
        "P := P.AzureKeyVaultAppSecretProvider(); asserterror P.InitializeFromCallingAppExceptSystemApplication(); \
         S := GetLastErrorText() + '#' + GetLastErrorCode(); \
         asserterror if P.TryGetAzureKeyVaultSecret('x', S) then; \
         exit(S + '|' + GetLastErrorText() + '#' + GetLastErrorCode());",
        ": Text",
    );
    let t = text(r);
    assert!(
        t.starts_with("No key vaults specified for extension '") && t.contains("'.#AzureKeyVaultAppSecretProvider|"),
        "{t}"
    );
    assert!(t.ends_with("|Not initialized.#AzureKeyVaultAppSecretProvider"), "{t}");
    assert_eq!(host.log(), vec![]);
}

#[test]
fn a_key_vault_provider_variable_never_constructed_is_not_instantiated() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(
        &host,
        "P: DotNet AkvProvider; S: Text;",
        "asserterror if P.TryGetAzureKeyVaultSecret('x', S) then; exit(GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(text(r), "DotNetVariableNotCreated");
}

/// A `TimeZoneInfo` host as .NET on Linux answers (al-runner issue 8012): the IANA data of Pacific/Honolulu has DST in
/// 1933-1947, so `SupportsDaylightSavingTime` is true and the 1945 offset is -9:30, where BC on Windows reads the Windows
/// zone data. Handle 7 is `Hawaiian Standard Time`, handle 8 the zone of the id `UTC`; every other member answers a fixed
/// value, so a test sees whether the call reached the host.
fn linux_zone_host() -> Fake {
    Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a)
            if t.name == "System.TimeZoneInfo" && m == "FindSystemTimeZoneById" =>
        {
            let utc = matches!(a.first().map(|a| &a.value), Some(DotNetValue::Str(s)) if s == "UTC");
            reply(handle(if utc { 8 } else { 7 }, "System.TimeZoneInfo"))
        }
        Req::Construct(t, _) if t == "System.DateTimeOffset" => reply(handle(9, "System.DateTimeOffset")),
        Req::Construct(t, _) if t == "System.Text.StringBuilder" => reply(handle(10, "System.Text.StringBuilder")),
        Req::Invoke(DotNetTarget::Instance(10), m, _) if m == "Append" => {
            reply(handle(10, "System.Text.StringBuilder"))
        }
        Req::Get(DotNetTarget::Instance(7), m) | Req::Invoke(DotNetTarget::Instance(7), m, _)
            if m == "SupportsDaylightSavingTime" =>
        {
            reply(DotNetValue::Bool(true))
        }
        Req::Get(DotNetTarget::Instance(7), m) | Req::Invoke(DotNetTarget::Instance(7), m, _)
            if m == "BaseUtcOffset" =>
        {
            reply(DotNetValue::TimeSpan(-36_000 * 10_000_000))
        }
        Req::Invoke(DotNetTarget::Instance(7), m, _) if m == "GetUtcOffset" => {
            reply(DotNetValue::TimeSpan(-34_200 * 10_000_000))
        }
        Req::Invoke(DotNetTarget::Instance(8), m, _) if m == "GetUtcOffset" => reply(DotNetValue::TimeSpan(0)),
        Req::Invoke(DotNetTarget::Instance(7), m, _) if m == "IsDaylightSavingTime" => reply(DotNetValue::Bool(true)),
        Req::Invoke(DotNetTarget::Instance(7), m, _) if m == "ToString" => {
            reply(DotNetValue::Str("(UTC-10:00) Hawaii-Aleutian Time (Honolulu)".into()))
        }
        other => panic!("unexpected {other:?}"),
    })
}

/// Whether a request of `member` reached the host.
fn reached(host: &Fake, member: &str) -> bool {
    host.calls()
        .iter()
        .any(|c| matches!(c, Req::Get(_, m) | Req::Invoke(_, m, _) if m == member))
}

fn zone_cfg(host: &Fake, windows: bool) -> DotNetConfig {
    DotNetConfig {
        policy: Arc::new(Policy::builtin_for(windows)),
        ..cfg(host)
    }
}

const ZONE_DST: &str = "Z := Z.FindSystemTimeZoneById('Hawaiian Standard Time'); exit(Z.SupportsDaylightSavingTime);";

/// Issue 8012: off Windows the sidecar answers from IANA zone data, so `SupportsDaylightSavingTime` is refused before it
/// reaches the host. No corpus test pins the member (needs a Windows BC probe).
#[test]
fn supports_daylight_saving_time_is_refused_off_windows() {
    let host = linux_zone_host();
    let r = run_with(zone_cfg(&host, false), "Z: DotNet TimeZoneInfo;", ZONE_DST, ": Boolean");
    let why = unsupported(&r);
    assert!(
        why.contains("System.TimeZoneInfo.SupportsDaylightSavingTime") && why.contains("Windows zone data"),
        "{why}"
    );
    assert!(!reached(&host, "SupportsDaylightSavingTime"), "{:?}", host.calls());
}

/// On a Windows .NET host the sidecar reads the Windows zone data, as BC does: the member keeps reaching .NET.
#[test]
fn supports_daylight_saving_time_reaches_dotnet_on_windows() {
    let host = linux_zone_host();
    let r = run_with(zone_cfg(&host, true), "Z: DotNet TimeZoneInfo;", ZONE_DST, ": Boolean");
    assert!(matches!(r.result, Ok(Value::Boolean(true))), "{:?}", r.result);
}

/// A neighbor the refusal does not cover keeps main's result: `BaseUtcOffset` still reaches the host off Windows.
#[test]
fn base_utc_offset_still_reaches_dotnet_off_windows() {
    let host = linux_zone_host();
    let r = run_with(
        zone_cfg(&host, false),
        "Z: DotNet TimeZoneInfo; D: Duration;",
        "Z := Z.FindSystemTimeZoneById('Hawaiian Standard Time'); D := Z.BaseUtcOffset; exit(Format(D));",
        ": Text",
    );
    assert!(r.result.is_ok(), "{:?}", r.result);
    assert!(reached(&host, "BaseUtcOffset"), "{:?}", host.calls());
}

const ZONE_VARS: &str = "Z: DotNet TimeZoneInfo; D: Duration;";
const HAWAII: &str = "Z := Z.FindSystemTimeZoneById('Hawaiian Standard Time');";
/// The one origin of an AL DateTime that `GetUtcOffset` runs for (assumption `zone-datetime-utc-instant`): a by-value
/// DateTime parameter, as in the probe's `DoMember(ZoneId, Dt: DateTime, ...)`.
const OFFSET_OF_PARAM: &str = "procedure Off(At: DateTime): Text var Z: DotNet TimeZoneInfo; D: Duration; begin \
    Z := Z.FindSystemTimeZoneById('Hawaiian Standard Time'); D := Z.GetUtcOffset(At); exit(Format(D)); end;";

/// `GetUtcOffset` on `Hawaiian Standard Time` for 1945 (the session clock is in 2024): off Windows the host answers from
/// the IANA data (DST in 1933-1947), Windows has no DST for the zone. Refused before the host (issue 8012).
#[test]
fn utc_offset_of_another_year_is_refused_off_windows() {
    let host = linux_zone_host();
    let body = format!("{HAWAII} D := Z.GetUtcOffset(CreateDateTime(DMY2Date(1, 6, 1945), 120000T)); exit(Format(D));");
    let r = run_with(zone_cfg(&host, false), ZONE_VARS, &body, ": Text");
    let why = unsupported(&r);
    assert!(
        why.contains("System.TimeZoneInfo.GetUtcOffset") && why.contains("Windows zone data"),
        "{why}"
    );
    assert!(!reached(&host, "GetUtcOffset"), "{:?}", host.calls());
}

/// The `DateTimeOffset` overload of `GetUtcOffset` is refused off Windows, also for a date of the session clock's year.
#[test]
fn utc_offset_of_a_datetimeoffset_is_refused_off_windows() {
    let host = linux_zone_host();
    let body = format!(
        "{HAWAII} O := O.DateTimeOffset(CreateDateTime(DMY2Date(1, 7, 2024), 120000T)); D := Z.GetUtcOffset(O); exit(Format(D));"
    );
    let r = run_with(
        zone_cfg(&host, false),
        "Z: DotNet TimeZoneInfo; O: DotNet ClrDateTimeOffset; D: Duration;",
        &body,
        ": Text",
    );
    let why = unsupported(&r);
    assert!(why.contains("System.TimeZoneInfo.GetUtcOffset"), "{why}");
    assert!(!reached(&host, "GetUtcOffset"), "{:?}", host.calls());
}

/// `ToString()` and `Format` of a zone give its display name, which off Windows comes from the host's ICU data, where
/// BC gives the Windows text (corpus:"LT UV Time Zone Rows"/TimeZone_Rows001To012 pins "(UTC-10:00) Hawaii"). Refused there.
#[test]
fn text_of_a_zone_is_refused_off_windows() {
    for text in ["exit(Z.ToString());", "exit(Format(Z));"] {
        let host = linux_zone_host();
        let r = run_with(zone_cfg(&host, false), ZONE_VARS, &format!("{HAWAII} {text}"), ": Text");
        let why = unsupported(&r);
        assert!(
            why.contains("System.TimeZoneInfo.ToString") && why.contains("Windows zone data"),
            "{text}: {why}"
        );
        assert!(!reached(&host, "ToString"), "{text}: {:?}", host.calls());
    }
}

/// A zone passed to a member of another type (`StringBuilder.Append(Object)` calls the zone's `ToString` in .NET) is
/// refused off Windows: the zone's data would reach AL code past the member list.
#[test]
fn a_zone_passed_to_another_member_is_refused_off_windows() {
    let host = linux_zone_host();
    let body = format!("{HAWAII} SB := SB.StringBuilder(); SB.Append(Z); exit('');");
    let r = run_with(
        zone_cfg(&host, false),
        "Z: DotNet TimeZoneInfo; SB: DotNet StringBuilder;",
        &body,
        ": Text",
    );
    let why = unsupported(&r);
    assert!(
        why.contains("System.TimeZoneInfo") && why.contains("Windows zone data"),
        "{why}"
    );
    assert!(!reached(&host, "Append"), "{:?}", host.calls());
}

/// Neighbor that keeps main's result: one `DateTime` of the session clock's year (2024, the fixed test clock) reaches
/// the host off Windows (Base App TypeHelper passes the current UTC time).
#[test]
fn utc_offset_of_the_session_year_reaches_dotnet_off_windows() {
    let host = linux_zone_host();
    let body = "exit(Off(CreateDateTime(DMY2Date(1, 6, 2024), 120000T)));";
    let r = run_extra(zone_cfg(&host, false), "", body, ": Text", OFFSET_OF_PARAM, |_| {});
    assert!(r.result.is_ok(), "{:?}", r.result);
    assert!(reached(&host, "GetUtcOffset"), "{:?}", host.calls());
}

/// Issue 12824: a date that ran while the session clock was in its year still runs in every later year, for the zones
/// whose offsets were measured. Off Windows `GetUtcOffset` takes the years 2026 to 2036 up to the clock's year for
/// those zones, and the clock's own year for every zone.
#[test]
fn utc_offset_of_a_past_year_does_not_stop_at_new_year_off_windows() {
    const JAN_1_2027: i64 = 1_798_761_600_000;
    const JAN_1_2030: i64 = 1_893_456_000_000;
    const JAN_1_2040: i64 = 2_208_988_800_000;
    let on = |zone: &str, clock: i64, day: &str, time: &str| {
        let off = format!(
            "procedure Off(At: DateTime): Text var Z: DotNet TimeZoneInfo; D: Duration; begin \
             Z := Z.FindSystemTimeZoneById('{zone}'); D := Z.GetUtcOffset(At); exit(Format(D)); end;"
        );
        let host = linux_zone_host();
        let r = run_on_host(
            zone_cfg(&host, false),
            al_host::Host::with_clock(al_host::FixedClock::new(clock)),
            "",
            &format!("exit(Off(CreateDateTime(DMY2Date({day}), {time})));"),
            ": Text",
            &off,
            |_| {},
        );
        let utc = matches!(args_of(&host, "GetUtcOffset").as_slice(), [DotNetValue::DateTimeUtc(_)]);
        assert_eq!(r.result.is_ok(), utc, "{zone} {clock} {day} {time}: {:?}", r.result);
        if !utc {
            assert!(
                unsupported(&r).contains("Windows zone data"),
                "{zone} {clock} {day} {time}"
            );
        }
        utc
    };
    const WE: &str = "W. Europe Standard Time";
    for (zone, clock, day, time, served) in [
        (WE, JAN_1_2027, "1, 6, 2026", "120000T", true),
        (WE, JAN_1_2027, "1, 1, 2026", "000000T", true),
        (WE, JAN_1_2027, "31, 12, 2026", "235959T", true),
        (WE, JAN_1_2027, "1, 6, 2027", "120000T", true),
        (WE, JAN_1_2030, "1, 6, 2026", "120000T", true),
        (WE, JAN_1_2030, "1, 6, 2028", "120000T", true),
        (WE, JAN_1_2040, "1, 6, 2036", "120000T", true),
        (WE, JAN_1_2040, "1, 6, 2040", "120000T", true),
        (WE, JAN_1_2040, "1, 6, 2037", "120000T", false),
        ("India Standard Time", JAN_1_2027, "1, 6, 2026", "120000T", true),
        // A zone measured different, or whose Windows rules may differ: the clock's year only.
        ("Central Asia Standard Time", JAN_1_2030, "1, 6, 2026", "120000T", false),
        ("Central Asia Standard Time", JAN_1_2027, "1, 6, 2027", "120000T", true),
        ("Egypt Standard Time", JAN_1_2027, "1, 6, 2026", "120000T", false),
        ("Mid-Atlantic Standard Time", JAN_1_2027, "1, 6, 2026", "120000T", false),
        // Main's refusals stay: before the first served year, and after the clock's year.
        (WE, JAN_1_2027, "31, 12, 2025", "235959T", false),
        (WE, JAN_1_2027, "1, 1, 2028", "000000T", false),
        (WE, al_host::DEFAULT_INSTANT_MILLIS, "1, 6, 2026", "120000T", false),
        (WE, al_host::DEFAULT_INSTANT_MILLIS, "1, 6, 2023", "120000T", false),
    ] {
        assert_eq!(on(zone, clock, day, time), served, "{zone} {clock} {day} {time}");
    }
}

/// The zone of the id `UTC` made in process keeps main's answer for one `DateTime` of any year (ADR-038 amendment
/// 2026-10-27). Its other members are refused like any zone's, and so is the `DateTimeOffset` overload.
#[test]
fn the_utc_zone_keeps_its_offset_for_any_year_and_nothing_else_off_windows() {
    let utc = "Z := Z.FindSystemTimeZoneById('UTC');";
    let host = linux_zone_host();
    let body = format!("{utc} D := Z.GetUtcOffset(CreateDateTime(DMY2Date(1, 6, 1945), 120000T)); exit(Format(D));");
    let r = run_with(zone_cfg(&host, false), ZONE_VARS, &body, ": Text");
    assert!(r.result.is_ok(), "{:?}", r.result);
    assert!(reached(&host, "GetUtcOffset"), "{:?}", host.calls());
    for (vars, body) in [
        (ZONE_VARS, "exit(Format(Z.SupportsDaylightSavingTime));"),
        (ZONE_VARS, "exit(Z.ToString());"),
        (
            "Z: DotNet TimeZoneInfo; O: DotNet ClrDateTimeOffset; D: Duration;",
            "O := O.DateTimeOffset(CreateDateTime(DMY2Date(1, 7, 1975), 120000T)); D := Z.GetUtcOffset(O); exit(Format(D));",
        ),
    ] {
        let host = linux_zone_host();
        let r = run_with(zone_cfg(&host, false), vars, &format!("{utc} {body}"), ": Text");
        assert!(unsupported(&r).contains("Windows zone data"), "{body}");
    }
}

/// A `Date` of the session clock's year is not the measured shape (one `DateTime`): refused off Windows.
#[test]
fn utc_offset_of_a_date_is_refused_off_windows() {
    let host = linux_zone_host();
    let body = format!("{HAWAII} D := Z.GetUtcOffset(DMY2Date(1, 6, 2024)); exit(Format(D));");
    let r = run_with(zone_cfg(&host, false), ZONE_VARS, &body, ": Text");
    let why = unsupported(&r);
    assert!(
        why.contains("System.TimeZoneInfo.GetUtcOffset") && why.contains("Windows zone data"),
        "{why}"
    );
    assert!(!reached(&host, "GetUtcOffset"), "{:?}", host.calls());
}

/// On a Windows .NET host every member keeps reaching .NET, whatever the year or the overload.
#[test]
fn every_zone_member_reaches_dotnet_on_windows() {
    for (vars, body) in [
        ("", "exit(Off(CreateDateTime(DMY2Date(1, 6, 1945), 120000T)));"),
        (
            "Z: DotNet TimeZoneInfo; O: DotNet ClrDateTimeOffset; D: Duration;",
            "O := O.DateTimeOffset(CreateDateTime(DMY2Date(1, 7, 1975), 120000T)); D := Z.GetUtcOffset(O); exit(Format(D));",
        ),
        (ZONE_VARS, "exit(Z.ToString());"),
        (ZONE_VARS, "exit(Format(Z));"),
        (
            "Z: DotNet TimeZoneInfo; SB: DotNet StringBuilder;",
            "SB := SB.StringBuilder(); SB.Append(Z); exit('');",
        ),
    ] {
        let host = linux_zone_host();
        let body = if vars.is_empty() {
            body.to_string()
        } else {
            format!("{HAWAII} {body}")
        };
        let r = run_extra(zone_cfg(&host, true), vars, &body, ": Text", OFFSET_OF_PARAM, |_| {});
        assert!(r.result.is_ok(), "{body}: {:?}", r.result);
    }
}

// ---- lifetime ----------------------------------------------------------------------------

fn stream_script() -> Fake {
    let next = Arc::new(std::sync::atomic::AtomicU64::new(1));
    Fake::new(move |r| match r {
        Req::Construct(t, _) if t == "System.IO.MemoryStream" => reply(handle(
            next.fetch_add(1, std::sync::atomic::Ordering::SeqCst),
            "System.IO.MemoryStream",
        )),
        Req::Get(DotNetTarget::Instance(_), n) if n == "Length" => reply(DotNetValue::Int64(3)),
        other => panic!("unexpected request {other:?}"),
    })
}

#[test]
fn a_dropped_object_goes_on_the_release_queue_and_the_queue_flushes_before_the_next_call() {
    let host = stream_script();
    let r = run(
        &host,
        "M: DotNet MemoryStream; L: BigInteger;",
        "M := M.MemoryStream(); M := M.MemoryStream(); L := M.Length;",
        "",
    );
    assert!(r.result.is_ok(), "{:?}", r.result);
    let log = host.log();
    // The first object is dropped by the second assignment. Dropping only queues it; the host
    // hears about it just before the next call.
    assert_eq!(log[1], Req::Construct("System.IO.MemoryStream".into(), vec![]));
    assert_eq!(log[2], Req::Construct("System.IO.MemoryStream".into(), vec![]));
    assert_eq!(log[3], Req::Release(vec![1]));
    assert_eq!(log[4], Req::Get(DotNetTarget::Instance(2), "Length".into()));
}

#[test]
fn assignment_shares_the_reference_and_a_handle_is_released_once_after_the_last_owner_goes() {
    let host = stream_script();
    let r = run(
        &host,
        "M: DotNet MemoryStream; N: DotNet MemoryStream; L: BigInteger;",
        "M := M.MemoryStream(); N := M; M := M.MemoryStream(); L := M.Length; L := N.Length;",
        "",
    );
    assert!(r.result.is_ok(), "{:?}", r.result);
    // N still holds the first object: nothing is released while it does, and both Length reads
    // address the handles of their own variable.
    assert_eq!(
        host.calls(),
        vec![
            Req::Construct("System.IO.MemoryStream".into(), vec![]),
            Req::Construct("System.IO.MemoryStream".into(), vec![]),
            Req::Get(DotNetTarget::Instance(2), "Length".into()),
            Req::Get(DotNetTarget::Instance(1), "Length".into()),
        ]
    );
    assert!(
        !host.log().iter().any(|q| matches!(q, Req::Release(_))),
        "{:?}",
        host.log()
    );
    drop(r);
    let mut released: Vec<u64> = host
        .log()
        .iter()
        .filter_map(|q| if let Req::Release(h) = q { Some(h.clone()) } else { None })
        .flatten()
        .collect();
    released.sort();
    assert_eq!(released, vec![1, 2], "each handle exactly once, at session end");
    assert_eq!(host.log().last(), Some(&Req::Close));
}

#[test]
fn session_end_flushes_the_queue_and_closes_the_host() {
    let host = stream_script();
    let (program, blocked, oi, ri) = compile(
        "M: DotNet MemoryStream; L: BigInteger;",
        "M := M.MemoryStream(); L := M.Length;",
        "",
    );
    let engine = Engine::with_dotnet(program, blocked, cfg(&host));
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    s.call(oi, ri, inst, vec![]).unwrap();
    assert!(!host.log().contains(&Req::Close), "still open while the session lives");
    drop(s);
    let log = host.log();
    // The routine's locals (and the object it held) are gone: the handle is released, then the
    // host session closes.
    assert_eq!(&log[log.len() - 2..], &[Req::Release(vec![1]), Req::Close]);
}

#[test]
fn constructing_property_get_and_a_returned_handle_round_trip() {
    let host = stream_script();
    let r = run(
        &host,
        "M: DotNet MemoryStream; L: BigInteger;",
        "M := M.MemoryStream(); L := M.Length; exit(Format(L));",
        ": Text",
    );
    assert_eq!(text(r), "3");
    assert_eq!(
        host.calls(),
        vec![
            Req::Construct("System.IO.MemoryStream".into(), vec![]),
            Req::Get(DotNetTarget::Instance(1), "Length".into()),
        ]
    );
}

// ---- marshalling (ADR-014 section 4), one row per AL type --------------------------------

fn arg_of(vars: &str, setup: &str) -> Result<DotNetValue, String> {
    let host = Fake::new(|_| reply(DotNetValue::Null));
    let r = run(
        &host,
        &format!("C: DotNet Convert; {vars}"),
        &format!("{setup} C.Take(V);"),
        "",
    );
    match r.result {
        Ok(_) => match host.calls().first() {
            Some(Req::Invoke(DotNetTarget::Static(t), m, a))
                if t.name == "System.Convert" && m == "Take" && a.len() == 1 =>
            {
                Ok(a[0].value.clone())
            }
            other => Err(format!("{other:?}")),
        },
        Err(Signal::Unsupported(s)) => Err(s.into_reason()),
        Err(other) => Err(format!("{other:?}")),
    }
}

#[test]
fn al_values_go_to_dotnet_as_the_marshalling_table_says() {
    // 2024-01-01 is 638396640000000000 ticks after 0001-01-01 in .NET.
    let day = 638_396_640_000_000_000_i64;
    let rows: Vec<(&str, &str, DotNetValue)> = vec![
        ("V: Text;", "V := 'héllo';", DotNetValue::Str("héllo".into())),
        ("V: Code[10];", "V := 'abc';", DotNetValue::Str("ABC".into())),
        ("V: Integer;", "V := -5;", DotNetValue::Int32(-5)),
        ("V: BigInteger;", "V := 5000000000L;", DotNetValue::Int64(5_000_000_000)),
        ("V: Byte;", "V := 200;", DotNetValue::Byte(200)),
        ("V: Char;", "V := 65;", DotNetValue::Char(65)),
        ("V: Boolean;", "V := true;", DotNetValue::Bool(true)),
        ("V: Decimal;", "V := 1.5;", DotNetValue::Decimal("1.5".into())),
        ("V: Date;", "V := 20240101D;", DotNetValue::DateTime(day)),
        (
            "V: DateTime;",
            "Evaluate(V, '2024-01-01T12:00:00Z', 9);",
            DotNetValue::DateTime(day + 432_000_000_000),
        ),
        ("V: Duration;", "V := 1500;", DotNetValue::TimeSpan(15_000_000)),
        (
            "V: Guid;",
            "Evaluate(V, '{01234567-89AB-CDEF-0123-456789ABCDEF}');",
            DotNetValue::Guid([
                0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF, 0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF,
            ]),
        ),
        ("V: Option A,B,C;", "V := V::C;", DotNetValue::Int32(2)),
        ("V: DotNet MemoryStream;", "", DotNetValue::Null),
    ];
    for (vars, setup, want) in rows {
        assert_eq!(arg_of(vars, setup), Ok(want), "{vars} {setup}");
    }
}

#[test]
fn values_with_no_pinned_marshalling_are_refused_with_a_reason() {
    for (vars, setup, needle) in [
        ("V: Time;", "V := 120000T;", "Time"),
        ("V: Date;", "", "undefined Date"),
        ("V: DateTime;", "", "undefined Date"),
        ("V: List of [Text];", "", "no marshalling row"),
        ("V: Record \"ALT Blob\";", "", "no marshalling row"),
    ] {
        let why = arg_of(vars, setup).expect_err(vars);
        assert!(why.contains(needle), "{vars}: {why}");
    }
}

fn result_of(reply_value: DotNetValue, var: &str, ret: &str) -> Result<Value, Signal> {
    let host = Fake::new(move |_| reply(reply_value.clone()));
    run(
        &host,
        &format!("C: DotNet Convert; V: {var};"),
        "V := C.Make(); exit(V);",
        ret,
    )
    .result
}

#[test]
fn dotnet_results_come_back_as_the_marshalling_table_says() {
    let day = 638_396_640_000_000_000_i64;
    assert!(matches!(result_of(DotNetValue::Str("x".into()), "Text", ": Text"), Ok(Value::Text(s)) if s == "x"));
    assert!(matches!(
        result_of(DotNetValue::Int32(7), "Integer", ": Integer"),
        Ok(Value::Integer(7))
    ));
    assert!(matches!(
        result_of(DotNetValue::Int64(7), "BigInteger", ": BigInteger"),
        Ok(Value::BigInteger(7))
    ));
    assert!(matches!(
        result_of(DotNetValue::Bool(true), "Boolean", ": Boolean"),
        Ok(Value::Boolean(true))
    ));
    assert!(
        matches!(result_of(DotNetValue::Decimal("2.50".into()), "Decimal", ": Decimal"), Ok(Value::Decimal(d)) if d.to_string() == "2.50")
    );
    assert!(
        matches!(result_of(DotNetValue::Int32(3), "Decimal", ": Decimal"), Ok(Value::Decimal(d)) if d.to_string() == "3")
    );
    // 2024-01-01 12:00 is 45_000 s after midnight; AL stores ms since 0001-01-01 plus one.
    let want_ms = (day + 432_000_000_000) / 10_000 + 1;
    assert!(
        matches!(result_of(DotNetValue::DateTime(day + 432_000_000_000), "DateTime", ": DateTime"), Ok(Value::DateTime(ms)) if ms == want_ms)
    );
    assert!(matches!(
        result_of(DotNetValue::TimeSpan(15_000_000), "Duration", ": Duration"),
        Ok(Value::Duration(1500))
    ));
    assert!(matches!(result_of(DotNetValue::Guid([7; 16]), "Guid", ": Guid"), Ok(Value::Guid(g)) if g == [7; 16]));
    assert!(matches!(
        result_of(DotNetValue::Null, "DotNet MemoryStream", ": Integer"),
        Err(Signal::Unsupported(_)) | Ok(_)
    ));
}

#[test]
fn a_result_of_another_kind_is_not_stored_into_a_typed_variable() {
    // BC's conversion of an Integer result into a Text variable is not pinned.
    let e = result_of(DotNetValue::Int32(7), "Text", ": Text").expect_err("refused");
    let Signal::Unsupported(why) = e else { panic!() };
    assert!(why.contains("Integer") && why.contains("not pinned"), "{why}");
}

// corpus:"LT Y51 DotNet Int64": a .NET long into an Integer is the number when it fits, else an overflow error.
#[test]
fn a_long_result_into_an_integer_narrows_or_overflows() {
    assert!(matches!(
        result_of(DotNetValue::Int64(7), "Integer", ": Integer"),
        Ok(Value::Integer(7))
    ));
    match result_of(DotNetValue::Int64(3_000_000_000), "Integer", ": Integer") {
        Err(Signal::Error(e)) => {
            assert_eq!(
                e.message,
                "Overflow under conversion of System.Int64 value 3000000000 to System.Int32."
            );
            assert_eq!(e.code, "ConversionCast");
        }
        other => panic!("{other:?}"),
    }
}

#[test]
fn an_enum_result_keeps_its_clr_type_and_goes_back_as_an_enum_argument() {
    let host = Fake::new(|r| match r {
        Req::Get(DotNetTarget::Static(t), n)
            if t.name == "System.Base64FormattingOptions" && n == "InsertLineBreaks" =>
        {
            reply(DotNetValue::Enum {
                ty: "System.Base64FormattingOptions".into(),
                name: "InsertLineBreaks".into(),
                ordinal: 1,
            })
        }
        Req::Invoke(_, m, a) if m == "ToBase64String" => {
            assert_eq!(
                a[1].value,
                DotNetValue::Enum {
                    ty: "System.Base64FormattingOptions".into(),
                    name: "InsertLineBreaks".into(),
                    ordinal: 1
                }
            );
            reply(DotNetValue::Str("ok".into()))
        }
        other => panic!("unexpected {other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; O: DotNet Base64FormattingOptions; V: DotNet Base64FormattingOptions; T: Text;",
        "V := O.InsertLineBreaks; T := C.ToBase64String('x', V); exit(T);",
        ": Text",
    );
    assert_eq!(text(r), "ok");
}

// ---- errors and by-reference arguments ----------------------------------------------------

#[test]
fn a_dotnet_exception_is_unsupported_with_the_clr_type_message_and_inner_exceptions() {
    let host = Fake::new(|_| {
        Err(DotNetFailure::Exception(DotNetException {
            clr_type: "System.FormatException".into(),
            message: "The input is not a valid Base-64 string".into(),
            inner: vec![("System.ArgumentException".into(), "inner text".into())],
            ..Default::default()
        }))
    });
    let r = run(
        &host,
        "C: DotNet Convert; T: Text;",
        "T := C.FromBase64String('not base64!');",
        "",
    );
    let why = unsupported(&r);
    assert!(why.contains("System.Convert.FromBase64String"), "{why}");
    assert!(
        why.contains("System.FormatException: The input is not a valid Base-64 string"),
        "{why}"
    );
    assert!(why.contains("System.ArgumentException: inner text"), "{why}");
    assert!(why.contains("not pinned"), "{why}");
}

fn get_encoding_failure(clr_type: &'static str, message: &'static str) -> Fake {
    Fake::new(move |_| {
        Err(DotNetFailure::Exception(DotNetException {
            clr_type: clr_type.into(),
            message: message.into(),
            inner: vec![],
            ..Default::default()
        }))
    })
}

// An out-of-range code page: BC raises the .NET message with code DotNetInvoke:ArgumentOutOfRange
// (corpus:"LT RA Encoding Code Pages"/RA_GetEncoding_UnknownCodePage, corpus:"LT RA Encoding Code Pages"/RA_DotNetEncodingCodeunit_StreamRoundTrip).
#[test]
fn get_encoding_of_an_out_of_range_code_page_raises_argument_out_of_range() {
    let host = get_encoding_failure(
        "System.ArgumentOutOfRangeException",
        "Valid values are between 0 and 65535, inclusive. (Parameter 'codepage')",
    );
    let r = run(
        &host,
        "E: DotNet Encoding; X: DotNet Encoding; T: Text;",
        "asserterror X := E.GetEncoding(99999); exit(GetLastErrorText() + '#' + GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Text.Encoding.GetEncoding failed with this message: Valid values are between 0 and 65535, \
         inclusive. (Parameter 'codepage')#DotNetInvoke:ArgumentOutOfRange"
    );
}

// An unknown encoding name: code DotNetInvoke:Argument (corpus:"LT RA Encoding Code Pages"/RA_GetEncoding_UnknownCodePage).
#[test]
fn get_encoding_of_an_unknown_name_raises_argument() {
    let host = get_encoding_failure(
        "System.ArgumentException",
        "'x' is not a supported encoding name. (Parameter 'name')",
    );
    let r = run(
        &host,
        "E: DotNet Encoding; X: DotNet Encoding; T: Text;",
        "asserterror X := E.GetEncoding('x'); exit(GetLastErrorText() + '#' + GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Text.Encoding.GetEncoding failed with this message: 'x' is not a supported encoding name. \
         (Parameter 'name')#DotNetInvoke:Argument"
    );
}

// A code page in range that .NET has no data for (none pinned): still refused, the error BC raises is not pinned.
#[test]
fn get_encoding_of_a_code_page_without_data_is_refused_as_not_pinned() {
    let host = get_encoding_failure(
        "System.NotSupportedException",
        "No data is available for encoding 12345.",
    );
    let r = run(
        &host,
        "E: DotNet Encoding; X: DotNet Encoding;",
        "X := E.GetEncoding(12345);",
        "",
    );
    let why = unsupported(&r);
    assert!(why.contains("System.Text.Encoding.GetEncoding"), "{why}");
    assert!(why.contains("not pinned"), "{why}");
}

#[test]
fn asserterror_around_a_dotnet_exception_is_not_run_until_the_text_is_pinned() {
    let host = Fake::new(|_| {
        Err(DotNetFailure::Exception(DotNetException {
            clr_type: "System.FormatException".into(),
            message: "bad".into(),
            inner: vec![],
            ..Default::default()
        }))
    });
    let r = run(
        &host,
        "C: DotNet Convert; T: Text;",
        "asserterror T := C.FromBase64String('x'); exit(GetLastErrorText());",
        ": Text",
    );
    assert!(
        unsupported(&r).contains("System.FormatException"),
        "Unsupported passes through asserterror"
    );
}

#[test]
fn a_refusal_from_the_host_names_the_member() {
    let host = Fake::new(|_| Err(DotNetFailure::Refused("member not found".into())));
    let r = run(&host, "C: DotNet Convert;", "C.Nope();", "");
    assert_eq!(unsupported(&r), "DotNet System.Convert.Nope: member not found");
}

#[test]
fn by_reference_results_are_written_back_to_the_variable_arguments() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, a) if m == "TryParse" => {
            assert_eq!(a.iter().map(|x| x.by_ref).collect::<Vec<_>>(), vec![false, true]);
            Ok(DotNetReply {
                value: DotNetValue::Bool(true),
                by_ref: vec![(1, DotNetValue::Int32(42))],
                streams: Default::default(),
            })
        }
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; N: Integer; B: Boolean;",
        "B := C.TryParse('42', N); exit(Format(N));",
        ": Text",
    );
    assert_eq!(text(r), "42");
}

// ---- streams (ADR-014 section 4) -----------------------------------------------------------

#[test]
fn an_instream_argument_sends_the_unread_bytes_and_the_read_position_follows_what_dotnet_consumed() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, a) if m == "ReadSome" => {
            assert_eq!(a[0].value, DotNetValue::InStream(b"abcdef".to_vec()));
            Ok(DotNetReply {
                value: DotNetValue::Null,
                by_ref: vec![],
                streams: StreamEffects {
                    consumed: vec![(0, 4)],
                    ..Default::default()
                },
            })
        }
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; B: Record \"ALT Blob\"; O: OutStream; I: InStream; T: Text;",
        "B.Code := 'S'; B.Data.CreateOutStream(O); O.WriteText('abcdef'); B.Insert(); B.Get('S'); B.CalcFields(Data);
         B.Data.CreateInStream(I); C.ReadSome(I); I.ReadText(T); exit(T);",
        ": Text",
    );
    assert_eq!(text(r), "ef", "AL reads on from the byte after the four .NET consumed");
}

// BC hands .NET the Blob's own seekable stream (corpus:"LT SG DotNet Streams"/SG_OutStreamToStream_Describe): a second .NET call on an InStream that an earlier
// .NET call read to its end can seek back and read the whole stream again. Excel Buffer's SelectSheetsNameStream then
// OpenBookStream on one InStream read the workbook twice (al-runner issue 7134; corpus streams/excel-buffer-roundtrip/
// corpus:"STR Excel Stream Test" ExcelBuffer_SelectSheetThenRead_TempBlob_SameStream_PreservesCell).
#[test]
fn an_instream_dotnet_already_read_is_sent_whole_with_its_position_and_the_position_follows_dotnet() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, a) if m == "ReadAll" => {
            assert_eq!(a[0].value, DotNetValue::InStream(b"abcdef".to_vec()));
            Ok(DotNetReply {
                value: DotNetValue::Null,
                by_ref: vec![],
                streams: StreamEffects {
                    consumed: vec![(0, 6)],
                    ..Default::default()
                },
            })
        }
        Req::Invoke(_, m, a) if m == "SeekBack" => {
            assert_eq!(
                a[0].value,
                DotNetValue::InStreamAt {
                    bytes: b"abcdef".to_vec(),
                    at: 6
                }
            );
            Ok(DotNetReply {
                value: DotNetValue::Null,
                by_ref: vec![],
                streams: StreamEffects {
                    consumed: vec![(0, 3)],
                    ..Default::default()
                },
            })
        }
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; B: Record \"ALT Blob\"; O: OutStream; I: InStream; T: Text;",
        "B.Code := 'S'; B.Data.CreateOutStream(O); O.WriteText('abcdef'); B.Insert(); B.Get('S'); B.CalcFields(Data);
         B.Data.CreateInStream(I); C.ReadAll(I); C.SeekBack(I); I.ReadText(T); exit(T);",
        ": Text",
    );
    assert_eq!(text(r), "def", "the position .NET left the whole stream at");
}

#[test]
fn an_outstream_argument_is_bridged_and_the_bytes_dotnet_wrote_are_appended_to_the_blob() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, a) if m == "WriteTo" => {
            assert_eq!(a[0].value, DotNetValue::OutStream);
            Ok(DotNetReply {
                value: DotNetValue::Null,
                by_ref: vec![],
                streams: StreamEffects {
                    bridges: vec![(0, 9)],
                    written: vec![(9, b"from .net".to_vec())],
                    ..Default::default()
                },
            })
        }
        Req::Invoke(_, m, _) if m == "WriteMore" => Ok(DotNetReply {
            value: DotNetValue::Null,
            by_ref: vec![],
            streams: StreamEffects {
                written: vec![(9, b"!".to_vec())],
                ..Default::default()
            },
        }),
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; B: Record \"ALT Blob\"; O: OutStream; I: InStream; T: Text;",
        "B.Code := 'S'; B.Data.CreateOutStream(O); C.WriteTo(O); C.WriteMore(); B.Insert(); B.Get('S'); B.CalcFields(Data);
         B.Data.CreateInStream(I); I.ReadText(T); exit(T);",
        ": Text",
    );
    assert_eq!(text(r), "from .net!", "a later call can still write into the bridge");
}

// A reply that names a bridge the session never opened is refused: for written bytes and for an overwrite alike.
#[test]
fn a_reply_naming_an_unknown_stream_bridge_is_refused() {
    for (effects, want) in [
        (
            StreamEffects {
                written: vec![(77, b"x".to_vec())],
                ..Default::default()
            },
            "bytes for an unknown stream bridge 77",
        ),
        (
            StreamEffects {
                overwritten: vec![77],
                ..Default::default()
            },
            "an unknown stream bridge 77",
        ),
    ] {
        let host = Fake::new(move |r| match r {
            Req::Invoke(_, m, _) if m == "Touch" => Ok(DotNetReply {
                value: DotNetValue::Null,
                by_ref: vec![],
                streams: effects.clone(),
            }),
            other => panic!("{other:?}"),
        });
        let r = run(&host, "C: DotNet Convert;", "C.Touch(); exit('');", ": Text");
        let why = unsupported(&r);
        assert!(why.contains(want), "{why}");
    }
}

// al-runner issue 6317: BC hands .NET the Blob's own stream, so a ZipArchive in Read mode over an OutStream sees the bytes AL
// wrote through it (corpus:"LT WD Zip Over OutStream" WD_Zip_ReadThroughAnOutStream).
#[test]
fn an_outstream_argument_over_written_bytes_carries_them_to_the_bridge() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, a) if m == "ReadBack" => {
            assert_eq!(a[0].value, DotNetValue::OutStreamWith(b"PK zip".to_vec()));
            Ok(DotNetReply {
                value: DotNetValue::Null,
                by_ref: vec![],
                streams: StreamEffects {
                    bridges: vec![(0, 9)],
                    written: vec![(9, b"!".to_vec())],
                    ..Default::default()
                },
            })
        }
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; B: Record \"ALT Blob\"; O: OutStream; I: InStream; T: Text;",
        "B.Code := 'S'; B.Data.CreateOutStream(O); O.WriteText('PK zip'); C.ReadBack(O); B.Insert(); B.Get('S'); B.CalcFields(Data);
         B.Data.CreateInStream(I); I.ReadText(T); exit(T);",
        ": Text",
    );
    assert_eq!(
        text(r),
        "PK zip!",
        "bytes .NET writes past the seeded content follow it"
    );
}

/// A fake that bridges the seeded OutStream on `Open` and rewrites its whole content on `Dispose` (the reply shape of the
/// sidecar for a disposed Update-mode ZipArchive, corpus the file header of corpus:"GZZ Zip Blob Update").
fn rewriting_host() -> Fake {
    Fake::new(|r| match r {
        Req::Invoke(_, m, _) if m == "Open" => Ok(DotNetReply {
            value: DotNetValue::Null,
            by_ref: vec![],
            streams: StreamEffects {
                bridges: vec![(0, 9)],
                ..Default::default()
            },
        }),
        Req::Invoke(_, m, _) if m == "Dispose" => Ok(DotNetReply {
            value: DotNetValue::Null,
            by_ref: vec![],
            streams: StreamEffects {
                replaced: vec![(9, 6, b"new".to_vec(), Some(al_host::dotnet::Rewrite::ZipUpdate4))],
                ..Default::default()
            },
        }),
        other => panic!("{other:?}"),
    })
}

// al-runner issue 8360: a rewrite replaces the Blob's bytes, the new content shorter than the seed included.
#[test]
fn a_rewrite_of_a_seeded_bridge_replaces_the_blobs_bytes() {
    let r = run(
        &rewriting_host(),
        "C: DotNet Convert; B: Record \"ALT Blob\"; O: OutStream; I: InStream; T: Text;",
        "B.Code := 'S'; B.Data.CreateOutStream(O); O.WriteText('PK zip'); C.Open(O); C.Dispose(); B.Insert(); B.Get('S');
         B.CalcFields(Data); B.Data.CreateInStream(I); I.ReadText(T); exit(T);",
        ": Text",
    );
    assert_eq!(text(r), "new");
}

// al-runner issue 8360: AL wrote into the Blob between the call that bridged it and the rewrite, so the Blob no longer holds
// the bridge's bytes; what BC then holds is not measured, so the rewrite is refused.
#[test]
fn a_rewrite_of_a_bridge_al_wrote_into_since_is_refused() {
    let r = run(
        &rewriting_host(),
        "C: DotNet Convert; B: Record \"ALT Blob\"; O: OutStream;",
        "B.Code := 'S'; B.Data.CreateOutStream(O); O.WriteText('PK zip'); C.Open(O); O.WriteText('x'); C.Dispose(); exit('');",
        ": Text",
    );
    let why = unsupported(&r);
    assert!(
        why.contains("a .NET rewrite of an OutStream AL wrote into since the call before"),
        "{why}"
    );
}

// al-runner issue 9291: a host append after an AL write does not hide that write, so the rewrite after it is still refused.
#[test]
fn a_host_append_after_an_al_write_keeps_the_rewrite_refused() {
    let host = Fake::new(|r| {
        let streams = match r {
            Req::Invoke(_, m, _) if m == "Open" => StreamEffects {
                bridges: vec![(0, 9)],
                ..Default::default()
            },
            Req::Invoke(_, m, _) if m == "Append" => StreamEffects {
                written: vec![(9, b"!".to_vec())],
                ..Default::default()
            },
            Req::Invoke(_, m, _) if m == "Dispose" => StreamEffects {
                replaced: vec![(9, 8, b"new".to_vec(), Some(al_host::dotnet::Rewrite::ZipUpdate4))],
                ..Default::default()
            },
            other => panic!("{other:?}"),
        };
        Ok(DotNetReply {
            value: DotNetValue::Null,
            by_ref: vec![],
            streams,
        })
    });
    let r = run(
        &host,
        "C: DotNet Convert; B: Record \"ALT Blob\"; O: OutStream;",
        "B.Code := 'S'; B.Data.CreateOutStream(O); O.WriteText('PK zip'); C.Open(O); O.WriteText('x'); C.Append(); C.Dispose();
         exit('');",
        ": Text",
    );
    let why = unsupported(&r);
    assert!(
        why.contains("a .NET rewrite of an OutStream AL wrote into since the call before"),
        "{why}"
    );
}

// ---- the shipped registry (owner decision 2026-10-14) ------------------------------------

fn no_host() -> Fake {
    Fake::new(|r| panic!("a registered type must never reach the host: {r:?}"))
}

fn run_text(vars: &str, body: &str) -> String {
    let host = no_host();
    let r = run(&host, vars, &format!("exit(Format({body}));"), ": Text");
    let out = text(r);
    assert_eq!(host.log(), vec![], "not even a session was opened");
    out
}

/// `GetRingName` answers an empty ring, so "Environment Information" reads neither preview nor early preview (issue 6675:
/// the role-center pages "SO Processor Activities" and "O365 Activities" reach it in OnOpenPage). An unprobed assumption.
#[test]
fn the_ring_name_is_empty() {
    assert_eq!(run_text("T: DotNet NavTenantSettingsHelper;", "T.GetRingName()"), "");
}

/// Each value, with its source. The ALConfigSettings flags, the environment type, the topology and
/// the application family are measured on real BC 27.5 and later (corpus
/// `corpus:"Probe Environment Contracts"` and the OnPrem suite's `corpus:"Test Server Setting Contracts"`). The probe
/// wins over AL Runner v2 where they differ: the oracle tenant is a sandbox on Azure topology.
#[test]
fn the_server_class_members_answer_the_values_of_the_probe_and_al_runner_v2() {
    let cfg = "C: DotNet ALConfigSettings;";
    for (member, want) in [
        ("EnableSaasExtensionInstallConfigSetting", "No"),
        ("IsSaasExcelAddinEnabled", "No"),
        ("EnableEntraGroupsOnPrem", "No"),
        ("ApiServicesEnabled", "Yes"),
        ("ApiSubscriptionsEnabled", "Yes"),
        ("ApiSubscriptionSendingNotificationTimeout", "30000"),
        ("ApiSubscriptionMaxNumberOfNotifications", "1000"),
        ("ApiSubscriptionDelayTime", "30000"),
        ("TestAutomationEnabled", "Yes"),
        ("UsePermissionsFromExtensions", "Yes"),
        ("IsSaaS", "No"),
    ] {
        assert_eq!(run_text(cfg, &format!("C.{member}()")), want, "{member}");
    }
    let t = "T: DotNet NavTenantSettingsHelper;";
    assert_eq!(run_text(t, "T.IsSandbox()"), "Yes");
    assert_eq!(run_text(t, "T.IsProduction()"), "No");
    assert_eq!(run_text(t, "T.GetEnvironmentName()"), "");
    assert_eq!(run_text(t, "T.GetApplicationFamily()"), "W1");
    assert_eq!(run_text(t, "T.GetLinkedPowerPlatformEnvironmentId()"), "");
    assert_eq!(
        run_text(t, "T.GetEnvironmentApplicationSetting('EnableAgentBuilder')"),
        ""
    );
    // IsAzure is false on every major (corpus:"Probe Environment Contracts"/EnvironmentInformation_IsSaaSInfrastructure_DiffersBetween28And29), 27.5 included.
    assert_eq!(
        text(run_as(
            Some("27.5"),
            "U: DotNet NavUserAccountHelper;",
            "exit(Format(U.IsAzure()));",
            ": Text"
        )),
        "No"
    );
}

/// Tests-ERM `Azure AD Identity Mgmt.IsUserDelegatedAdmin`: the session user is not delegated (corpus
/// `corpus:"Probe Environment Contracts"/UserPermissions_And_AzureAdUserManagement_Answers`, `IsUserDelegated` false), and a delegated admin is a
/// delegated user, so it is not a delegated admin either.
#[test]
fn the_session_user_is_not_a_delegated_admin() {
    assert_eq!(
        text(run_as(
            Some("27.5"),
            "U: DotNet NavUserAccountHelper;",
            "exit(Format(U.IsUserDelegatedAdmin()));",
            ": Text"
        )),
        "No"
    );
}

/// System Application `Azure AD Graph User Impl.IsUserDelegated` calls `NavUserAccountHelper.IsDelegatedUser()`; 165 Microsoft
/// tests (for example Suggest Price Lines UT T202) need it. False in a test session (corpus
/// `corpus:"LT AL UserAccountHelper"/ALUserAccountHelper_Delegated`).
#[test]
fn the_session_user_is_not_a_delegated_user() {
    assert_eq!(
        text(run_as(
            Some("27.5"),
            "U: DotNet NavUserAccountHelper;",
            "exit(Format(U.IsDelegatedUser()));",
            ": Text"
        )),
        "No"
    );
}

/// System Application `Azure AD User Mgmt. Impl.` (run by System Initialization on company open) calls
/// `NavUserAccountHelper.IsUserDelegatedHelpdesk()`: false in a test session on every supported major (corpus
/// `corpus:"LT AL UserAccountHelper"/ALUserAccountHelper_Delegated`).
#[test]
fn the_session_user_is_not_a_delegated_helpdesk() {
    for bc in [Some("27.5"), Some("28.5"), Some("29.0")] {
        assert_eq!(
            text(run_as(
                bc,
                "U: DotNet NavUserAccountHelper;",
                "exit(Format(U.IsUserDelegatedHelpdesk()));",
                ": Text"
            )),
            "No",
            "{bc:?}"
        );
    }
}

/// `Environment Information.IsSaaSInfrastructure` is `NavUserAccountHelper.IsAzure()`: false on every
/// major (corpus `corpus:"Probe Environment Contracts"/EnvironmentInformation_IsSaaSInfrastructure_DiffersBetween28And29`). No target is the newest.
#[test]
fn is_azure_is_false_on_every_major() {
    let u = "U: DotNet NavUserAccountHelper;";
    for (bc, want) in [
        (Some("27.5"), "No"),
        (Some("28.5"), "No"),
        (Some("29.0"), "No"),
        (Some("30.0"), "No"),
        (None, "No"),
    ] {
        assert_eq!(
            text(run_as(bc, u, "exit(Format(U.IsAzure()));", ": Text")),
            want,
            "{bc:?}"
        );
    }
}

/// Base App's `Environment Information Impl.` reads these in a test run; `CanStartSession` is
/// false in the probe because `IsInTestMode` is true there.
#[test]
fn is_in_test_mode_follows_the_running_test_codeunit() {
    let vars = "E: DotNet NavTestExecution;";
    let body = "exit(Format(E.IsInTestMode()));";
    assert_eq!(
        text(run_setup(cfg(&no_host()), vars, body, ": Text", |s| s
            .in_test_codeunit =
            true)),
        "Yes"
    );
    assert_eq!(text(run(&no_host(), vars, body, ": Text")), "No");
}

/// `ALCopilotFunctions.IsPlatformAuthorizationConfigured(caller publisher, System Application publisher)`: false for a caller
/// that is not Microsoft (corpus metadata/session-system/RiAoaiAuthorization.al:44-94, publisher 'AL Language'). A Microsoft caller
/// is not pinned and is refused, and so is a call with other arguments; nothing reaches the host.
#[test]
fn copilot_platform_authorization_is_not_configured_for_a_partner_caller() {
    let vars = "F: DotNet ALCopilotFunctions;";
    let host = no_host();
    let r = run(
        &host,
        vars,
        "exit(Format(F.IsPlatformAuthorizationConfigured('AL Language', 'Microsoft')));",
        ": Text",
    );
    assert_eq!(text(r), "No");
    let r = run(
        &host,
        vars,
        "exit(Format(F.IsPlatformAuthorizationConfigured('Microsoft', 'Microsoft')));",
        ": Text",
    );
    assert!(unsupported(&r).contains("IsPlatformAuthorizationConfigured"));
    let r = run(
        &host,
        vars,
        "exit(Format(F.IsPlatformAuthorizationConfigured('A')));",
        ": Text",
    );
    assert!(unsupported(&r).contains("IsPlatformAuthorizationConfigured"));
    assert_eq!(host.log(), vec![]);
}

/// The try function of System Application's Copilot code: two service settings into two `var` Booleans.
const COPILOT_ASK: &str = "[TryFunction] local procedure Ask(var A: Boolean; var B: Boolean) var F: DotNet ALCopilotFunctions; \
    begin A := F.IsWithinGeo(); B := F.IsWithinEUDB(); end;";
const COPILOT_VARS: &str =
    "A: Boolean; B: Boolean; D: Dictionary of [Text, Text]; T: Text; V: List of [Text]; N: Integer;";

/// Runs `body` after `COPILOT_ASK` on a host that is compared with the measured server (`measured`: the identifier
/// al-test-cli sets) in `environment`.
fn run_copilot(measured: Option<&str>, environment: al_host::Environment, body: &str) -> Ran {
    let body = format!("Ask(A, B); {body}");
    let (program, blocked, oi, ri) = compile_extra(COPILOT_VARS, &body, ": Text", COPILOT_ASK);
    let engine = Engine::with_dotnet(program, blocked, cfg(&no_host()));
    let host = al_host::Host::default()
        .with_measured_application_identifier(measured.map(str::to_string))
        .in_environment(environment);
    let mut s = Session::with_host(engine, host);
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    Ran {
        result,
        session: Some(s),
    }
}

/// A run that stands for the measured server answers False for both settings (assumption
/// `copilot-geo-measured-server`), whichever identifier that server has: ordinary Booleans, on every call.
#[test]
fn copilot_geo_values_are_false_on_the_measured_server() {
    for (body, expected) in [
        ("if A then N := 1; exit(Format(N));", "0"),
        ("if not A then N := 1; exit(Format(N));", "1"),
        ("if B then N := 1; exit(Format(N));", "0"),
        ("if A or B then N := 1; exit(Format(N));", "0"),
        ("Ask(A, B); exit(Format(A) + Format(B));", "NoNo"),
        ("D.Add('g', Format(A)); exit(D.Get('g'));", "No"),
        (
            "D.Add('g', Format(A)); Session.LogMessage('X1', 'm', Verbosity::Normal, \
             DataClassification::SystemMetadata, TelemetryScope::All, D); exit('on');",
            "on",
        ),
    ] {
        for identifier in ["FIN", "NAV"] {
            let r = run_copilot(Some(identifier), al_host::Environment::Saas, body);
            assert_eq!(text(r), expected, "{identifier}: {body}");
        }
    }
}

/// Every other environment has no measured value and refuses the call.
#[test]
fn copilot_geo_values_refuse_outside_the_measured_server() {
    for (measured, environment) in [
        (None, al_host::Environment::Saas),
        (None, al_host::Environment::OnPrem),
        (Some("FIN"), al_host::Environment::OnPrem),
    ] {
        let r = run_copilot(measured, environment, "exit('');");
        assert_eq!(
            unsupported(&r),
            "DotNet Microsoft.Dynamics.Nav.Service.CopilotApi.AL.ALCopilotFunctions.IsWithinGeo: a member the \
             runtime does not implement for a registry type (never forwarded to .NET, ADR-014 section 1)",
            "{measured:?} {environment:?}"
        );
    }
}

/// A SUPER session on table data: the four data rights, no Execute (corpus
/// `corpus:"Test Session Comp Info Close"`); a codeunit gives Execute only (corpus
/// `session/TestSessionEffectivePermission.al` EffectivePermission_Codeunit_Page_Report). Another user is refused.
#[test]
fn the_effective_permission_of_the_session_user_is_the_four_data_rights_on_table_data_and_execute_on_a_codeunit() {
    let vars = "U: DotNet NavUserAccountHelper;";
    let host = no_host();
    let r = run(
        &host,
        vars,
        "exit(U.GetEffectivePermissionForObject(UserSecurityId(), CompanyName(), 0, 79));",
        ": Text",
    );
    assert_eq!(text(r), "1,1,1,1,0");
    let r = run(
        &host,
        vars,
        "exit(U.GetEffectivePermissionForObject(UserSecurityId(), CompanyName(), 5, 79));",
        ": Text",
    );
    assert_eq!(text(r), "0,0,0,0,1");
    let r = run(
        &host,
        vars,
        "exit(U.GetEffectivePermissionForObject(CreateGuid(), CompanyName(), 0, 79));",
        ": Text",
    );
    assert!(unsupported(&r).contains("another user"), "{:?}", r.result);
    assert_eq!(host.log(), vec![]);
}

/// `ServerSettingImpl` does `ALConfigSettings := ALConfigSettings.Instance()` and then calls the
/// settings on the object it got back.
#[test]
fn an_instance_of_a_registered_type_serves_its_members_from_the_registry() {
    let host = no_host();
    let r = run(
        &host,
        "C: DotNet ALConfigSettings; D: DotNet ALConfigSettings;",
        "C := C.Instance(); D := C; exit(Format(D.ApiSubscriptionDelayTime()));",
        ": Text",
    );
    assert_eq!(text(r), "30000");
    assert_eq!(host.log(), vec![]);
}

#[test]
fn registry_results_are_operands() {
    let host = no_host();
    // IsAzure is false on every major (corpus:"Probe Environment Contracts"/EnvironmentInformation_IsSaaSInfrastructure_DiffersBetween28And29).
    let r = run_as(
        Some("27.5"),
        "U: DotNet NavUserAccountHelper; C: DotNet ALConfigSettings; N: Integer;",
        "C := C.Instance(); if C.ApiSubscriptionDelayTime() > 1000 then N := 1; \
         if not U.IsAzure() and C.ApiServicesEnabled() then N += 10; exit(N);",
        ": Integer",
    );
    assert!(matches!(r.result, Ok(Value::Integer(11))), "{:?}", r.result);
    assert_eq!(host.log(), vec![]);
}

/// session-system/TestEnvironmentUserTenantContracts.al:TenantAndAzureAd_Answers (:206-209) pins the three
/// settings System Application reads through `TryGetStringTenantSetting(name, var value)`.
#[test]
fn try_get_string_tenant_setting_answers_the_pinned_names_and_not_the_others() {
    let host = no_host();
    for (name, want) in [("TENANTID", "default"), ("DISPLAYNAME", ""), ("AADTENANTID", "common")] {
        let r = run(
            &host,
            "T: DotNet NavTenantSettingsHelper; V: Text;",
            &format!("V := 'unset'; if not T.TryGetStringTenantSetting('{name}', V) then exit('false'); exit(V);"),
            ": Text",
        );
        assert_eq!(text(r), want, "{name}");
    }
    let r = run(
        &host,
        "T: DotNet NavTenantSettingsHelper; V: Text;",
        "exit(Format(T.TryGetStringTenantSetting('SOMETHINGELSE', V)));",
        ": Text",
    );
    // corpus:"LT BB Nav Helpers"/TenantSettings_TryGetStringTenantSetting `LTBBNOSUCHSETTING`: an unknown name is not found.
    assert_eq!(text(r), "No");
    assert_eq!(host.log(), vec![]);
}

/// al-runner issue 6925 (the reporter's repro): `TryGetStringTenantSetting('DatabaseServer', V)` runs; BC 29.0 does not find
/// the setting and clears V (al-language-onprem-dotnet/dotnet/dotnet/BbNavHelpers.al:185
/// TenantSettings_TryGetStringTenantSetting_SettingNames).
#[test]
fn try_get_string_tenant_setting_does_not_find_the_database_server() {
    let host = no_host();
    let r = run(
        &host,
        "T: DotNet NavTenantSettingsHelper; V: Text;",
        "V := 'unchanged'; exit(Format(T.TryGetStringTenantSetting('DatabaseServer', V)) + '|[' + V + ']');",
        ": Text",
    );
    assert_eq!(text(r), "No|[]");
    assert_eq!(host.log(), vec![]);
}

/// The rule of ADR-014 section 1 for every shipped type: a member the registry does not
/// implement is refused by name, and nothing a registered type does reaches the host.
#[test]
fn a_registered_type_is_never_forwarded_to_the_host() {
    for (alias, clr) in [
        ("ALConfigSettings", al_builtins::dotnet_sigs::AL_CONFIG_SETTINGS),
        (
            "NavTenantSettingsHelper",
            al_builtins::dotnet_sigs::TENANT_SETTINGS_HELPER,
        ),
        ("NavUserAccountHelper", al_builtins::dotnet_sigs::USER_ACCOUNT_HELPER),
        ("NavTestExecution", al_builtins::dotnet_sigs::TEST_EXECUTION),
    ] {
        let host = no_host();
        let r = run(
            &host,
            &format!("X: DotNet {alias};"),
            "X.NotAMemberOfTheRealClass();",
            "",
        );
        let why = unsupported(&r);
        assert!(
            why.contains(&format!("{clr}.NotAMemberOfTheRealClass")) && why.contains("never forwarded"),
            "{why}"
        );
        assert_eq!(host.log(), vec![], "{alias}");
        // A real member the runtime does not provide is refused the same way, not run on .NET.
    }
    let host = no_host();
    let r = run(
        &host,
        "T: DotNet NavTenantSettingsHelper;",
        "T.EnableM365Collaboration();",
        "",
    );
    assert!(unsupported(&r).contains("NavTenantSettingsHelper.EnableM365Collaboration"));
    assert_eq!(host.log(), vec![]);
}

/// The compiler types a result from `dotnet_sigs`; the registry implements it. The two lists
/// name the same members, and each member returns the kind of value its row declares.
#[test]
fn the_declared_result_types_match_the_registry() {
    use al_builtins::dotnet_sigs::{Ret, SIGS};
    let reg = Registry::builtin();
    for (clr, member, ret) in SIGS {
        let t = reg
            .get(clr)
            .unwrap_or_else(|| panic!("{clr} has signatures but is not registered"));
        assert!(
            t.members.iter().any(|m| m.name == *member),
            "{clr}.{member} has a signature but no registry member"
        );
        let _ = ret;
    }
    for t in reg.types() {
        for m in &t.members {
            assert!(
                al_builtins::dotnet_sigs::lookup(&t.clr_name, &m.name).is_some(),
                "{}.{} is registered but has no declared result type",
                t.clr_name,
                m.name
            );
            assert!(
                matches!(&m.pin, Pin::AlRunner(s) if s.starts_with("AL Runner v2 ") && s.contains("AlRunner/"))
                    || matches!(&m.pin, Pin::Probe(s) if s.contains("probe tests/al-language") && s.contains(".al"))
                    || matches!(&m.pin, Pin::Corpus(s) if s.contains(".al:"))
                    || matches!(&m.pin, Pin::Microsoft(s) if s.contains("O365BrandColorTests.Codeunit.al:"))
                    || matches!(&m.pin, Pin::MeasuredServer(s) if s.starts_with("registered assumption ") || s.contains(".al:")),
                "{}.{}: {:?}",
                t.clr_name,
                m.name,
                m.pin
            );
        }
    }
    // The kind of value each parameterless member returns.
    for (clr, member, ret) in SIGS {
        // Need an AL stream; the tests of a DotNet Stream over an AL stream below run them.
        // Need the array or item a call makes: `al-test-cli` tests/platform_tables.rs runs them.
        if [
            al_builtins::dotnet_sigs::NAV_BLOB_STREAM,
            al_builtins::dotnet_sigs::NAV_BLOB_STREAM_TYPE,
            // Needs an AL InStream and a handler made from one; corpus lt-image-handler (PR 1848) runs it.
            al_builtins::dotnet_sigs::IMAGE_HANDLER,
            al_builtins::dotnet_sigs::PERMISSION_SET_RELATION,
            al_builtins::dotnet_sigs::PERMISSION_SET_RELATION_ARRAY,
            // The in-memory Graph and its model classes need a receiver; the corpus Y58MockGraphQuery.al runs them.
            al_builtins::dotnet_sigs::MOCK_GRAPH_QUERY,
            al_builtins::dotnet_sigs::USER_INFO,
            al_builtins::dotnet_sigs::GROUP_INFO,
            al_builtins::dotnet_sigs::ROLE_INFO,
            al_builtins::dotnet_sigs::SERVICE_PLAN_INFO,
            al_builtins::dotnet_sigs::SKU_INFO,
            al_builtins::dotnet_sigs::GRAPH_LIST,
            al_builtins::dotnet_sigs::GRAPH_LIST_ENUMERATOR,
            al_builtins::dotnet_sigs::LICENSE_UNITS_INFO,
        ]
        .contains(clr)
        {
            continue;
        }
        let t = reg.get(clr).unwrap();
        let m = t.members.iter().find(|m| m.name == *member).unwrap();
        let args: Vec<Value> = match *member {
            "GetEnvironmentApplicationSetting" => vec![Value::Text("x".into())],
            "GetEffectivePermissionForObject" => continue, // needs a Guid; the AL test above runs it
            // Needs the Access Control table; al-test-cli tests/platform_tables.rs runs it.
            "IsPermissionSetAssigned" => continue,
            // Need streams; tests/gzip.rs runs them.
            "GZipStream" | "CopyTo" | "Read" | "Dispose" | "Close" => continue,
            // Need other runtime objects; tests/host/bitmap.rs runs them.
            "Bitmap" | "Save" | "FromImage" | "FillEllipse" | "FromHtml" | "SolidBrush" => continue,
            // Need an exception object; tests/host/last_error_object.rs runs them.
            "Message" | "InnerException" | "GetType" | "ToString" | "FullName" | "GetBaseException" | "Equals" => {
                continue;
            }
            "SetTestTenantEnvironmentType" => vec![Value::Boolean(false)],
            "IsPlatformAuthorizationConfigured" => {
                vec![Value::Text("AL Language".into()), Value::Text("Microsoft".into())]
            }
            // These raise by design on a tier without a directory; graph_query_without_a_directory_answers_as_probed runs them.
            "GetGroupPage" | "GetGroupInfo" | "FindFirstGroupInfoForDisplayName" | "GetUser" => continue,
            // Answers a null reference by design; graph_get_current_user_returns_null_without_an_error runs it.
            "GetCurrentUser" | "GetTenantDetail" => continue,
            // Need a GraphQuery(mock) or a MockGraphQuery and its model objects; the corpus Y58MockGraphQuery.al runs them.
            "TryGetUserByObjectId"
            | "GetUserByAuthorizationEmail"
            | "GetUserAssignedPlans"
            | "GetDirectoryRoles"
            | "GetGroupMembers"
            | "GetDirectorySubscribedSkus" => continue,
            // The service-tier camera creates nothing; the al-vm language test
            // a_camera_provider_without_run_on_client_is_not_available_and_creates_null runs it.
            "Create" if *clr == al_builtins::dotnet_sigs::CAMERA_PROVIDER => continue,
            // Answers a null string by design (declared Object: its kind is known at run time);
            // every_environment_variable_reads_as_a_null_string_without_the_host runs it.
            "GetEnvironmentVariable" => continue,
            // Raise by design; the_key_vault_provider_without_a_key_vault_raises_the_pinned_errors runs them.
            "InitializeFromCallingAppExceptSystemApplication" | "TryGetAzureKeyVaultSecret" => continue,
            // Needs codeunit 9015 and a host; get_platform_version_is_the_parsed_platform_file_version_of_codeunit_9015 runs it.
            "GetPlatformVersion" => continue,
            // Refused by design (it lowers permissions); adding_an_effective_permission_set_is_refused runs it.
            "AddEffectivePermissionSet" => continue,
            // Need a staged folder; directory_info_of_a_folder_staged_for_the_company_build_* run them.
            "DirectoryInfo" | "Exists" | "GetFiles" | "GetEnumerator" | "MoveNext" | "Current" | "Length" => continue,
            // Need a query's Application Object Metadata; al-test-cli tests/platform_tables.rs
            // (application_object_metadata_of_a_query_*) runs them.
            // (Count and Item of a runtime-made Dictionary`2 too: tests/host/generic_dictionary.rs runs them.)
            "FromStream" | "Fields" | "Count" | "Item" | "FieldNo" | "TableNo" | "FieldName" => continue,
            // Need a dictionary made with a capacity, or a pair of one; tests/host/generic_dictionary.rs runs them.
            "Add" | "ContainsKey" | "Key" | "Value" | "Remove" | "TryGetValue" | "Values" => continue,
            // Need a BusinessChartData object; tests/host/business_chart_data.rs runs them.
            "ClearMeasures" | "AddMeasure" | "XDimension" => continue,
            // Need a Key Vault helper or test provider object; tests/host/key_vault.rs runs them.
            "AddSecretMapping"
            | "AddCertificateMapping"
            | "SetAzureKeyVaultProvider"
            | "GetAzureKeyVaultSecret"
            | "GetAzureKeyVaultCertificate" => continue,
            // Needs a length and a minimum; tests/host/server_helpers.rs runs it.
            "GeneratePassword" => continue,
            // Raise the NullReference corpus PR 1612 measures on a tier without Entra ID; the Graph tests here run them.
            "GetUserByObjectId" | "IsGroupMember" => continue,
            // Need a user's Guid and the User tables; tests/store/user_account_keys.rs runs them.
            "IsPasswordSet"
            | "TryGetAuthenticationKey"
            | "TryGetNameIdentifier"
            | "TryGetWebServicesKey"
            | "GetAuthenticationStatus" => continue,
            // Need the permission set relation tables: `al-test-cli` tests/platform_tables.rs
            // get_permission_set_relations_* runs them.
            "GetPermissionSetRelations" => continue,
            _ => vec![],
        };
        let mut s = Session::new(Engine::new(al_ir::Program::default(), vec![]));
        let mut args = args;
        if *member == "TryGetStringTenantSetting" {
            args = vec![Value::Text("TENANTID".into()), Value::Text(String::new().into())];
        }
        let v = match m.call_ref {
            Some(f) => f(&mut s, None, &mut args),
            None => (m.call)(&mut s, None, &args),
        }
        .unwrap_or_else(|e| panic!("{clr}.{member}: {e:?}"));
        let ok = match ret {
            Ret::Boolean => matches!(v, Value::Boolean(_)),
            Ret::Integer => matches!(v, Value::Integer(_)),
            Ret::Text => matches!(v, Value::Text(_)),
            Ret::Object => matches!(v, Value::DotNet(_)),
            Ret::Void => matches!(v, Value::Null),
        };
        assert!(ok, "{clr}.{member} declares {ret:?} but returns {v:?}");
    }
}

// The Tenant relation table is read from the compiled program: a session that compiled none refuses instead of
// answering an empty array (review of PR 10443, MED 1: the Metadata catalog path answers empty in an empty program).
#[test]
fn permission_set_relations_without_a_relation_table_refuses() {
    let reg = Registry::builtin();
    let m = reg
        .get(al_builtins::dotnet_sigs::USER_ACCOUNT_HELPER)
        .expect("NavUserAccountHelper")
        .members
        .iter()
        .find(|m| m.name == "GetPermissionSetRelations")
        .expect("GetPermissionSetRelations");
    let mut s = Session::new(Engine::new(al_ir::Program::default(), vec![]));
    let args = [
        Value::Text("X".into()),
        Value::Guid([0; 16]),
        Value::Integer(1),
        Value::Integer(0),
    ];
    let why = match (m.call)(&mut s, None, &args) {
        Err(Signal::Unsupported(w)) => w.to_string(),
        other => panic!("{other:?}"),
    };
    assert!(why.contains("not compiled in this session"), "{why}");
}

// Azure AD Graph on a tier without Entra ID, as probed on BC 27.5 (corpus branch al-runtime-rs-staging,
// tests/al-language-onprem/session-system/PXAzureAdGraph.al:1-12, 86-109): the GraphQuery object is created, the
// collaboration flag is false and the environment group is empty; the calls that need the directory raise a
// NullReference. The runtime answers all of it itself; nothing goes to .NET.
#[test]
fn graph_query_without_a_directory_answers_as_probed() {
    let host = no_host();
    let r = run(
        &host,
        "G: DotNet GraphQuery; s: Text;",
        "G := G.GraphQuery();
         s := Format(IsNull(G)) + Format(G.IsM365CollaborationEnabled()) + '[' + G.GetEnvironmentDirectoryGroup() + ']';
         asserterror G.GetGroupPage(10); s += '|' + GetLastErrorText() + '#' + GetLastErrorCode();
         asserterror G.GetGroupInfo('id'); s += '|' + GetLastErrorText();
         asserterror G.FindFirstGroupInfoForDisplayName('n'); s += '|' + GetLastErrorText();
         asserterror G.GetUser('u'); s += '|' + GetLastErrorText();
         exit(s);",
        ": Text",
    );
    let t = text(r);
    let m = |name: &str| {
        format!(
            "A call to Microsoft.Dynamics.Nav.AzureADGraphClient.GraphQuery.{name} failed with this message: Object reference not set to an instance of an object."
        )
    };
    assert_eq!(
        t,
        format!(
            "NoNo[]|{}#DotNetInvoke:NullReference|{}|{}|{}",
            m("GetGroupPage"),
            m("GetGroupInfo"),
            m("FindFirstGroupInfoForDisplayName"),
            m("GetUser")
        )
    );
    assert_eq!(host.log(), vec![]);
}

// GetCurrentUser on a tier without Entra ID returns without an error and leaves the UserInfo null (probe agent,
// BC 29.0.54011.55816, OnPrem codeunit 61296, corpus:"PZ Azure AD User"): Microsoft's path
// (`Azure AD Graph User`.InitializeGraphUser) then asks for the user's authentication object id. The runtime
// answers it itself; nothing goes to .NET.
#[test]
fn graph_get_current_user_returns_null_without_an_error() {
    let host = no_host();
    let r = run(
        &host,
        "G: DotNet GraphQuery; U: DotNet UserInfo; s: Text;",
        "G := G.GraphQuery(); U := G.GetCurrentUser(); exit(Format(IsNull(U)));",
        ": Text",
    );
    assert_eq!(text(r), "Yes");
    assert_eq!(host.log(), vec![]);
}

// GetUserByObjectId (a guid text and '') and IsGroupMember (two guid texts) on a tier without Entra ID raise the
// NullReference of the other directory calls (corpus PR 1612, Y93GraphNoDirectory.al GraphQuery_Direct_WithoutDirectory,
// cells get_user_by_object_id, get_user_by_object_id_empty, is_group_member). Not pinned yet: each call marks the entry.
#[test]
fn graph_user_by_object_id_and_is_group_member_raise_the_null_reference() {
    use al_builtins::assumptions::{Assumption, take_hits};
    let host = no_host();
    take_hits();
    let r = run(
        &host,
        "G: DotNet GraphQuery; U: DotNet UserInfo; s: Text;",
        "G := G.GraphQuery();
         asserterror U := G.GetUserByObjectId('00000000-0000-0000-0000-000000000001'); s := GetLastErrorText() + '#' + GetLastErrorCode();
         asserterror U := G.GetUserByObjectId(''); s += '|' + GetLastErrorText();
         asserterror if G.IsGroupMember('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002') then; s += '|' + GetLastErrorText() + '#' + GetLastErrorCode();
         exit(s);",
        ": Text",
    );
    let m = |name: &str| {
        format!(
            "A call to Microsoft.Dynamics.Nav.AzureADGraphClient.GraphQuery.{name} failed with this message: Object reference not set to an instance of an object."
        )
    };
    assert_eq!(
        text(r),
        format!(
            "{}#DotNetInvoke:NullReference|{}|{}#DotNetInvoke:NullReference",
            m("GetUserByObjectId"),
            m("GetUserByObjectId"),
            m("IsGroupMember")
        )
    );
    assert_eq!(take_hits(), vec![Assumption::GraphNoDirectoryMembers]);
    assert_eq!(host.log(), vec![]);
}

// Shapes corpus PR 1612 did not measure keep main's refusal: GetUserByObjectId without an argument, IsGroupMember with
// one.
#[test]
fn graph_user_by_object_id_and_is_group_member_refuse_other_argument_shapes() {
    for body in [
        "G := G.GraphQuery(); U := G.GetUserByObjectId();",
        "G := G.GraphQuery(); if G.IsGroupMember('a') then;",
    ] {
        let host = no_host();
        let r = run(&host, "G: DotNet GraphQuery; U: DotNet UserInfo;", body, "");
        assert!(
            matches!(r.result, Err(Signal::Unsupported(_))),
            "{body}: {:?}",
            r.result
        );
    }
}

// The members ObjectId, AssignedPlans, Roles and Groups of a UserInfo that holds no object (the answer of GetCurrentUser,
// and a variable never assigned), also as the collection of a foreach, raise DotNetVariableNotCreated naming the member,
// the codeunit and the procedure (corpus PR 1612, Y93GraphNoDirectory.al UserInfo_FromGetCurrentUser_Members and
// UserInfo_Unassigned_Members). Not pinned yet: each marks the entry.
#[test]
fn members_of_a_null_user_info_raise_variable_not_created() {
    use al_builtins::assumptions::{Assumption, take_hits};
    for (init, body) in [
        (
            "G := G.GraphQuery(); U := G.GetCurrentUser();",
            "s := Format(U.ObjectId());",
        ),
        ("", "s := Format(U.ObjectId());"),
        ("", "if IsNull(U.AssignedPlans()) then;"),
        ("", "if IsNull(U.Roles()) then;"),
        (
            "G := G.GraphQuery(); U := G.GetCurrentUser();",
            "if IsNull(U.Groups()) then;",
        ),
        ("", "foreach P in U.AssignedPlans() do;"),
    ] {
        let host = no_host();
        take_hits();
        let r = run(
            &host,
            "G: DotNet GraphQuery; U: DotNet UserInfo; P: DotNet ServicePlanInfo; s: Text;",
            &format!("{init} asserterror begin {body} end; exit(GetLastErrorText() + '#' + GetLastErrorCode());"),
            ": Text",
        );
        let member = ["ObjectId", "AssignedPlans", "Roles", "Groups"]
            .into_iter()
            .find(|m| body.contains(&format!("U.{m}(")))
            .unwrap();
        assert_eq!(
            text(r),
            format!(
                "A DotNet variable has not been instantiated. Attempting to call Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo.{member} in CodeUnit C: F#DotNetVariableNotCreated"
            ),
            "{body}"
        );
        assert_eq!(take_hits(), vec![Assumption::GraphNoDirectoryMembers], "{body}");
        assert_eq!(host.log(), vec![]);
    }
}

// Neighbors: another member of a null UserInfo, and one of the four with an argument, keep main's refusal.
#[test]
fn other_members_of_a_null_user_info_keep_the_refusal() {
    for body in ["s := Format(U.DisplayName());", "if IsNull(U.Roles(1)) then;"] {
        let host = no_host();
        let r = run(&host, "U: DotNet UserInfo; s: Text;", body, "");
        assert!(
            matches!(r.result, Err(Signal::Unsupported(_))),
            "{body}: {:?}",
            r.result
        );
    }
}

// The members the static reach walk takes as answer-only (al-testrun `written.rs`): the GraphQuery members and the
// UserInfo members corpus PR 1612 measures, and the GraphQuery constructor. ServicePlanInfo, RoleInfo and GroupInfo
// members, unreachable on that tier, and other members are not.
#[test]
fn the_graph_members_corpus_pr_1612_measures_are_answer_only() {
    use al_vm::dotnet::server_classes::answers_only;
    let (gq, ui) = (
        al_builtins::dotnet_sigs::GRAPH_QUERY,
        al_builtins::dotnet_sigs::USER_INFO,
    );
    for m in [
        "GraphQuery",
        "GetCurrentUser",
        "GetUserByObjectId",
        "GetUser",
        "IsGroupMember",
        "GetEnvironmentDirectoryGroup",
    ] {
        assert!(answers_only(gq, m), "{m}");
    }
    for m in ["ObjectId", "AssignedPlans", "Roles", "Groups"] {
        assert!(answers_only(ui, m), "{m}");
    }
    for (t, m) in [
        (gq, "GetGroupPage"),
        (gq, "GetTenantDetail"),
        (ui, "DisplayName"),
        (
            "Microsoft.Dynamics.Nav.LicensingService.Model.ServicePlanInfo",
            "ServicePlanId",
        ),
        (
            "Microsoft.Dynamics.Nav.LicensingService.Model.RoleInfo",
            "RoleTemplateId",
        ),
        ("Microsoft.Dynamics.Nav.LicensingService.Model.GroupInfo", "DisplayName"),
    ] {
        assert!(!answers_only(t, m), "{t}.{m}");
    }
}

// The walk takes the item members of a foreach over AssignedPlans, Roles or Groups of a UserInfo as answer-only because
// that body never runs on this tier (corpus PR 1612 cell "ServicePlanInfo/RoleInfo/GroupInfo members: not reachable on
// this tier"; assumption graph-no-directory-members). The runtime is the backstop: no item member is served, so a call
// that runs anyway is refused, never answered.
#[test]
fn the_items_of_the_unrun_user_info_collections_are_refused_when_called() {
    use al_vm::dotnet::server_classes::unrun_item_type;
    let ui = al_builtins::dotnet_sigs::USER_INFO;
    let model = "Microsoft.Dynamics.Nav.LicensingService.Model.";
    for (m, item) in [
        ("AssignedPlans", "ServicePlanInfo"),
        ("Roles", "RoleInfo"),
        ("Groups", "GroupInfo"),
    ] {
        assert_eq!(unrun_item_type(ui, m), Some(format!("{model}{item}").as_str()), "{m}");
    }
    assert_eq!(unrun_item_type(ui, "ObjectId"), None);
    assert_eq!(unrun_item_type(al_builtins::dotnet_sigs::GRAPH_QUERY, "Roles"), None);
    for body in [
        "s := Format(P.ServicePlanId());",
        "s := P.CapabilityStatus();",
        "s := P.ServicePlanName();",
    ] {
        let host = no_host();
        let r = run(&host, "P: DotNet ServicePlanInfo; s: Text;", body, "");
        assert!(
            matches!(r.result, Err(Signal::Unsupported(_))),
            "{body}: {:?}",
            r.result
        );
        assert_eq!(host.log(), vec![]);
    }
}

// GetTenantDetail answers a TenantInfo, not null, whose InitialDomain, CountryLetterCode and PreferredLanguage are
// empty: Microsoft's Azure AD Tenant Impl. raises "Failed to retrieve ..." for a null TenantInfo, and the corpus
// test expects '' from all three (corpus:"Probe Environment Contracts"/EnvironmentInformation_VersionInstalled_OfTheNullAppId, corpus:"Probe Environment Contracts"/TenantAndAzureAd_Answers).
#[test]
fn graph_get_tenant_detail_answers_an_empty_tenant_info() {
    let host = no_host();
    let r = run(
        &host,
        "G: DotNet GraphQuery; T: DotNet TenantInfo;",
        "G := G.GraphQuery(); T := G.GetTenantDetail(); if IsNull(T) then exit('null'); \
         exit('[' + T.InitialDomain() + '|' + T.CountryLetterCode() + '|' + T.PreferredLanguage() + ']');",
        ": Text",
    );
    assert_eq!(text(r), "[||]");
    assert_eq!(host.log(), vec![]);
}

// Microsoft's CDS Integration Impl.GetOptionSetMetadata: `Result.Add(Pair.Key, Pair.Value)` on a
// `Dictionary of [Integer, Text]` takes .NET results as the element types.
#[test]
fn a_dotnet_result_is_added_to_a_collection_as_its_element_type() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, _) if m == "Num" => reply(DotNetValue::Int32(3)),
        Req::Invoke(_, m, _) if m == "Name" => reply(DotNetValue::Str("Abc".into())),
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; D: Dictionary of [Integer, Text]; L: List of [Text];",
        "D.Add(C.Num(), C.Name()); L.Add(C.Name()); exit(D.Get(3) + L.Get(1));",
        ": Text",
    );
    assert_eq!(text(r), "AbcAbc");
}

/// After `Clear` no set is assigned: the user's own permissions apply again (corpus:"Test Perm Mock Enforcement"/ClearedAssignments_TheSameInsertIsAllowed),
/// and the insert goes through.
#[test]
fn clearing_the_assigned_sets_makes_the_session_unrestricted_again() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(
        &host,
        "H: DotNet PermissionTestHelper; R: Record \"ALT Blob\";",
        "H := H.PermissionTestHelper(); H.AddEffectivePermissionSet('D365 BASIC'); H.Clear(); R.Code := 'A'; R.Insert(); exit('done');",
        ": Text",
    );
    assert_eq!(text(r), "done");
}

/// `Permissions Mock`.Start/Stop/ClearAssignments (codeunit 131006) construct, clear and dispose the platform's
/// `PermissionTestHelper`. With no permission set assigned the user's own permissions apply (corpus
/// corpus:"Test Perm Mock Enforcement"/ClearedAssignments_TheSameInsertIsAllowed), and Start, Stop and ClearAssignments are accepted
/// (corpus:"Test Permissions Mock Lifecyc"/StartThenStopFlipsIsStartedInBothDirections, corpus:"Test Permissions Mock Lifecyc"/ClearAssignmentsIsAcceptedWhileStarted). BC's test runner starts and stops the mock around every
/// test method (Test Runner app, TestRunnerMgt.Codeunit.al:105 and :127).
#[test]
fn the_permission_test_helper_starts_clears_and_stops_without_the_host() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(
        &host,
        "H: DotNet PermissionTestHelper;",
        "H := H.PermissionTestHelper(); H.Clear(); H.Dispose(); exit('done');",
        ": Text",
    );
    assert_eq!(text(r), "done");
    assert_eq!(host.log(), vec![]);
}

/// Assigning a permission set lowers the session's permissions (enforced on BC: corpus
/// corpus:"Test Perm Mock Enforcement"/MockedSet_WithoutTheGrant_RefusesInsert). A set the program does not declare leaves the session not fully
/// composed (ADR-062 stage 1), so a write its known sets do not grant is refused, not raised.
#[test]
fn a_denial_under_an_unknown_permission_set_is_refused() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(
        &host,
        "H: DotNet PermissionTestHelper; R: Record \"ALT Blob\";",
        "H := H.PermissionTestHelper(); H.AddEffectivePermissionSet('D365 BASIC'); R.Code := 'A'; R.Insert();",
        "",
    );
    let why = unsupported(&r);
    assert!(
        why.contains("not fully composed") && why.contains("'D365 BASIC'"),
        "{why}"
    );
}

/// A .NET String passed straight to SecretStrSubstNo becomes the secret's content
/// (corpus:"Test DotNet Value Kinds"/QA_StringResult_IntoSecretText, QA_StringResult_IntoSecretText `SecretStrSubstNo`).
#[test]
fn a_dotnet_string_passed_to_secret_str_subst_no_is_its_content() {
    let host = convert_script();
    let r = run(
        &host,
        "C: DotNet Convert; S: SecretText;",
        "S := SecretStrSubstNo('Basic %1', C.ToBase64String('u:p')); exit(S.Unwrap());",
        ": Text",
    );
    assert_eq!(text(r), "Basic b64(u:p)");
}

/// Only a String is pinned: another .NET kind passed to SecretStrSubstNo is refused when it runs.
#[test]
fn a_dotnet_integer_passed_to_secret_str_subst_no_is_refused() {
    let host = Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, _) if t.name == "System.Convert" && m == "ToInt32" => {
            reply(DotNetValue::Int32(3))
        }
        other => panic!("unexpected request {other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; S: SecretText;",
        "S := SecretStrSubstNo('n %1', C.ToInt32('3')); exit(S.Unwrap());",
        ": Text",
    );
    let why = unsupported(&r);
    assert!(why.contains("SecretText") || why.contains("not pinned"), "{why}");
}

/// A .NET String assigned to a SecretText is its content, and a null string an empty SecretText
/// (corpus:"Test DotNet Value Kinds"/QA_StringResult_IntoSecretText, QA_StringResult_IntoSecretText cases 1 and 4).
#[test]
fn a_dotnet_string_assigned_to_a_secret_text_is_its_content() {
    let host = convert_script();
    let r = run(
        &host,
        "C: DotNet Convert; S: SecretText;",
        "S := C.ToBase64String('u:p'); exit(Format(S.IsEmpty()) + S.Unwrap());",
        ": Text",
    );
    assert_eq!(text(r), "Nob64(u:p)");
    let host = Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, _) if t.name == "System.Convert" && m == "ToBase64String" => {
            reply(DotNetValue::NullString)
        }
        other => panic!("unexpected request {other:?}"),
    });
    let r = run(
        &host,
        "C: DotNet Convert; S: SecretText;",
        "S := C.ToBase64String('u:p'); exit(Format(S.IsEmpty()) + S.Unwrap());",
        ": Text",
    );
    assert_eq!(text(r), "Yes");
}

// ---- folders staged for the company build -----------------------------------------------

/// A file system that, like the company build's resource folder (al-testrun company_data.rs), lists one staged folder.
struct Staged;

impl al_host::FileSystem for Staged {
    fn read(&self, _: &str) -> Option<Vec<u8>> {
        None
    }
    fn write(&mut self, _: &str, _: &[u8]) -> Result<(), String> {
        Err("read only".into())
    }
    fn exists(&self, _: &str) -> bool {
        false
    }
    fn remove(&mut self, _: &str) -> bool {
        false
    }
    fn staged_folder_files(&self, dir: &str) -> Option<Vec<String>> {
        (dir == "\\TEMP\\..\\WalkMeTour").then(|| vec![format!("{dir}\\a.png"), format!("{dir}\\b.png")])
    }
}

const GET_FILES: &str = "Files := Directory.GetFiles(Path); exit(Format(Files.GetLength(0)));";

fn run_staged(host: &Fake, path: &str, files: Option<Staged>) -> Ran {
    let (program, blocked, oi, ri) = compile(
        "Directory: DotNet Directory; Files: DotNet Array; Path: Text;",
        &format!("Path := '{path}'; {GET_FILES}"),
        ": Text",
    );
    let engine = Engine::with_dotnet(program, blocked, cfg(host));
    let h = al_host::Host::default();
    let mut s = Session::with_host(
        engine,
        match files {
            Some(f) => h.with_files(f),
            None => h,
        },
    );
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    Ran {
        result,
        session: Some(s),
    }
}

fn split_script() -> Fake {
    Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a)
            if t.name == "System.Text.RegularExpressions.Regex" && m == "Split" =>
        {
            assert_eq!(
                a.iter().map(|a| a.value.clone()).collect::<Vec<_>>(),
                vec![
                    DotNetValue::Str("\\TEMP\\..\\WalkMeTour\\a.png\n\\TEMP\\..\\WalkMeTour\\b.png".into()),
                    DotNetValue::Str("\n".into())
                ]
            );
            reply(handle(7, "System.String[]"))
        }
        Req::Invoke(DotNetTarget::Instance(7), m, _) if m == "GetLength" => reply(DotNetValue::Int32(2)),
        other => panic!("unexpected request {other:?}"),
    })
}

#[test]
fn directory_get_files_of_a_folder_staged_for_the_company_build_is_a_string_array_of_its_files() {
    let host = split_script();
    assert_eq!(text(run_staged(&host, "\\TEMP\\..\\WalkMeTour", Some(Staged))), "2");
}

#[test]
fn directory_get_files_of_any_other_folder_stays_refused_and_never_reaches_the_host() {
    for (path, files) in [("\\TEMP\\..\\Other", Some(Staged)), ("\\TEMP\\..\\WalkMeTour", None)] {
        let host = split_script();
        let r = run_staged(&host, path, files);
        assert!(unsupported(&r).contains("System.IO.Directory"), "{}", unsupported(&r));
        assert!(host.calls().is_empty(), "{:?}", host.calls());
    }
}

/// A file system that, like the company build's temporary folder (al-testrun company_data.rs), lists a folder AL code created:
/// `\TEMP\pkg/Media` in creation order = name order, `\TEMP\mixed` where the two orders differ.
struct TempListed;

impl al_host::FileSystem for TempListed {
    fn read(&self, _: &str) -> Option<Vec<u8>> {
        None
    }
    fn write(&mut self, _: &str, _: &[u8]) -> Result<(), String> {
        Err("read only".into())
    }
    fn exists(&self, _: &str) -> bool {
        false
    }
    fn remove(&mut self, _: &str) -> bool {
        false
    }
    fn temp_folder_files(&self, dir: &str) -> Option<Vec<String>> {
        match dir {
            "\\TEMP\\pkg/Media" => Some(vec![format!("{dir}/{{A}}-1"), format!("{dir}/{{B}}-1")]),
            "\\TEMP\\empty" => Some(vec![]),
            _ => None,
        }
    }
}

fn run_temp_listed(host: &Fake, path: &str) -> Ran {
    let (program, blocked, oi, ri) = compile(
        "Directory: DotNet Directory; Files: DotNet Array; Path: Text;",
        &format!("Path := '{path}'; {GET_FILES}"),
        ": Text",
    );
    let engine = Engine::with_dotnet(program, blocked, cfg(host));
    let mut s = Session::with_host(engine, al_host::Host::default().with_files(TempListed));
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    Ran {
        result,
        session: Some(s),
    }
}

// Config. XML Exchange.UpdateConfigPackageMediaSet lists the Media folder MediaSet.ExportFile wrote into (windows-check-results
// 2026-10-23 RJ item B; corpus cu 61286 RJ_MediaSet_ExportFile_ConfigPackageShape). The listing marks its assumption.
#[test]
fn directory_get_files_of_a_company_build_temporary_folder_lists_its_files_and_marks_the_name_order_assumption() {
    use al_builtins::assumptions::{Assumption, take_hits};
    let host = Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a)
            if t.name == "System.Text.RegularExpressions.Regex" && m == "Split" =>
        {
            assert_eq!(
                a[0].value,
                DotNetValue::Str("\\TEMP\\pkg/Media/{A}-1\n\\TEMP\\pkg/Media/{B}-1".into())
            );
            reply(handle(7, "System.String[]"))
        }
        Req::Invoke(DotNetTarget::Instance(7), m, _) if m == "GetLength" => reply(DotNetValue::Int32(2)),
        other => panic!("unexpected request {other:?}"),
    });
    take_hits();
    assert_eq!(text(run_temp_listed(&host, "\\TEMP\\pkg/Media")), "2");
    assert_eq!(take_hits(), vec![Assumption::CompanyBuildFolderListingNameOrder]);
}

#[test]
fn directory_get_files_of_an_empty_or_unknown_temporary_folder_is_refused_without_reaching_the_host() {
    for path in ["\\TEMP\\empty", "\\TEMP\\other"] {
        let host = Fake::new(|r| panic!("unexpected request {r:?}"));
        let r = run_temp_listed(&host, path);
        assert!(unsupported(&r).contains("System.IO.Directory"), "{}", unsupported(&r));
        assert!(host.calls().is_empty(), "{:?}", host.calls());
    }
}

/// A staged folder as the DemoTool's PostingExchangeDefinitions: XML files in mixed case, files the pattern leaves out,
/// and an empty one.
struct StagedDefs;

const DEFS: &str = "\\TEMP\\\\..\\PostingExchangeDefinitions";

impl al_host::FileSystem for StagedDefs {
    fn read(&self, path: &str) -> Option<Vec<u8>> {
        match path.rsplit('\\').next()? {
            "b.XML" => Some(b"<b/>".to_vec()),
            "c.xml" => Some(b"<cc/>".to_vec()),
            "Empty.xml" => Some(Vec::new()),
            _ => None,
        }
    }
    fn write(&mut self, _: &str, _: &[u8]) -> Result<(), String> {
        Err("read only".into())
    }
    fn exists(&self, _: &str) -> bool {
        false
    }
    fn remove(&mut self, _: &str) -> bool {
        false
    }
    fn staged_folder_files(&self, dir: &str) -> Option<Vec<String>> {
        (dir == DEFS).then(|| {
            ["b.XML", "c.xml", "c.xml.bak", "d.txt", "Empty.xml"]
                .iter()
                .map(|n| format!("{dir}/{n}"))
                .collect()
        })
    }
}

const ENUMERATE_XML: &str = "DirectoryInfo := DirectoryInfo.DirectoryInfo(Path);
    if not DirectoryInfo.Exists then exit('missing');
    Enumerator := DirectoryInfo.GetFiles(Pattern).GetEnumerator();
    while Enumerator.MoveNext() do begin
        FileInfo := Enumerator.Current();
        R += FileInfo.FullName + '=' + Format(FileInfo.Length) + ';';
    end;
    exit(R);";

fn run_staged_defs(path: &str, pattern: &str, files: bool) -> (Ran, Fake) {
    let h = al_host::Host::default();
    run_staged_on(path, pattern, if files { h.with_files(StagedDefs) } else { h })
}

fn run_staged_on(path: &str, pattern: &str, h: al_host::Host) -> (Ran, Fake) {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let (program, blocked, oi, ri) = compile(
        "DirectoryInfo: DotNet DirectoryInfo; FileInfo: DotNet FileInfo; Enumerator: DotNet IEnumerator; Path: Text; Pattern: Text; R: Text;",
        &format!("Path := '{path}'; Pattern := '{pattern}'; {ENUMERATE_XML}"),
        ": Text",
    );
    let engine = Engine::with_dotnet(program, blocked, cfg(&host));
    let mut s = Session::with_host(engine, h);
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    (
        Ran {
            result,
            session: Some(s),
        },
        host,
    )
}

/// [`StagedDefs`] where `c.xml` holds the start of a placeholder Html page another session wrote (al-runner issues 8702,
/// 8703).
struct StagedOutsideOutput;

impl al_host::FileSystem for StagedOutsideOutput {
    fn read(&self, path: &str) -> Option<Vec<u8>> {
        match path.rsplit('\\').next()? {
            "c.xml" => Some(b"<!DOCTYPE html>\n<html><head><meta charset=\"utf-8\"><title></title></head>".to_vec()),
            _ => StagedDefs.read(path),
        }
    }
    fn write(&mut self, p: &str, b: &[u8]) -> Result<(), String> {
        StagedDefs.write(p, b)
    }
    fn exists(&self, p: &str) -> bool {
        StagedDefs.exists(p)
    }
    fn remove(&mut self, p: &str) -> bool {
        StagedDefs.remove(p)
    }
    fn staged_folder_files(&self, dir: &str) -> Option<Vec<String>> {
        StagedDefs.staged_folder_files(dir)
    }
}

#[test]
fn file_info_length_of_a_staged_placeholder_another_session_wrote_is_refused() {
    let (r, host) = run_staged_on(DEFS, "*.xml", al_host::Host::default().with_files(StagedOutsideOutput));
    let why = unsupported(&r);
    assert!(why.contains("a placeholder Html written outside this session"), "{why}");
    assert!(host.calls().is_empty(), "{:?}", host.calls());
}

#[test]
fn directory_info_of_a_folder_staged_for_the_company_build_lists_its_xml_files_in_windows_order() {
    // Windows BC: '*.xml' selects a.xml, b.XML, c.xml without case and leaves out e.xml.bak and d.txt, in name order
    // (windows-check-results 2026-10-22 QX 14, corpus QxDotNetDemoShapes.al:73); FullName joins with a backslash.
    let (r, host) = run_staged_defs(DEFS, "*.xml", true);
    assert_eq!(text(r), format!("{DEFS}\\b.XML=4;{DEFS}\\c.xml=5;{DEFS}\\Empty.xml=0;"));
    assert!(host.calls().is_empty(), "{:?}", host.calls());
}

#[test]
fn directory_info_of_any_other_folder_or_pattern_stays_refused_and_never_reaches_the_host() {
    for (path, pattern, files) in [
        ("\\TEMP\\..\\Other", "*.xml", true),
        (DEFS, "*.xml", false),
        (DEFS, "*.txt", true),
        (DEFS, "*", true),
    ] {
        let (r, host) = run_staged_defs(path, pattern, files);
        assert!(
            unsupported(&r).contains("System.IO.DirectoryInfo"),
            "{}",
            unsupported(&r)
        );
        assert!(host.calls().is_empty(), "{:?}", host.calls());
    }
}

// ---- the temporary folder of the company build ----------------------------------------------------

/// A file system that, like the company build's (al-testrun company_data.rs), serves static System.IO calls on the
/// temporary folder: one folder `\TEMP\d` holding `\TEMP\d\f.txt`.
#[derive(Default)]
struct TempFolder {
    files: std::collections::BTreeMap<String, Vec<u8>>,
    dir: bool,
}

impl al_host::FileSystem for TempFolder {
    fn read(&self, p: &str) -> Option<Vec<u8>> {
        self.files.get(p).cloned()
    }
    fn write(&mut self, p: &str, b: &[u8]) -> Result<(), String> {
        self.files.insert(p.into(), b.to_vec());
        Ok(())
    }
    fn exists(&self, p: &str) -> bool {
        self.files.contains_key(p)
    }
    fn remove(&mut self, p: &str) -> bool {
        self.files.remove(p).is_some()
    }
    fn serves_path(&self, p: &str) -> bool {
        p.starts_with("\\TEMP\\")
    }
    fn dir_exists(&self, p: &str) -> bool {
        self.dir && p == "\\TEMP\\d"
    }
    fn create_dir(&mut self, p: &str) -> Result<(), String> {
        self.dir |= p == "\\TEMP\\d";
        Ok(())
    }
    fn remove_dir(&mut self, p: &str, recursive: bool) -> Result<(), String> {
        if p != "\\TEMP\\d" || !self.dir || (!recursive && !self.files.is_empty()) {
            return Err("no".into());
        }
        self.dir = false;
        self.files.clear();
        Ok(())
    }
}

fn run_temp(host: &Fake, vars: &str, body: &str, files: Option<TempFolder>) -> Ran {
    let (program, blocked, oi, ri) = compile(vars, body, ": Text");
    let engine = Engine::with_dotnet(program, blocked, cfg(host));
    let h = al_host::Host::default();
    let mut s = Session::with_host(
        engine,
        match files {
            Some(f) => h.with_files(f),
            None => h,
        },
    );
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    Ran {
        result,
        session: Some(s),
    }
}

const TEMP_OPS: &str = "R := Format(Directory.Exists('\\TEMP\\d'));
    Directory.CreateDirectory('\\TEMP\\d');
    R += Format(Directory.Exists('\\TEMP\\d'));
    F.TextMode(true); F.Create('\\TEMP\\d\\f.txt'); F.Write('x'); F.Close();
    R += Format(File.Exists('\\TEMP\\d\\f.txt'));
    File.Delete('\\TEMP\\d\\f.txt');
    R += Format(File.Exists('\\TEMP\\d\\f.txt'));
    Directory.Delete('\\TEMP\\d', true);
    R += Format(Directory.Exists('\\TEMP\\d'));
    exit(R);";

// QxDotNetDemoShapes.al:265-346 (RD_DirectoryExists_Static, RD_FileManagement_ServerFolderOperations): in the company build
// only (owner rule 2026-10-22), never through the .NET host.
#[test]
fn static_directory_and_file_calls_on_the_temporary_folder_are_served_by_the_company_build_file_system() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let vars = "Directory: DotNet Directory; File: DotNet File; F: File; R: Text;";
    let r = run_temp(&host, vars, TEMP_OPS, Some(TempFolder::default()));
    assert_eq!(text(r), "NoYesYesNoNo");
    assert!(host.calls().is_empty(), "{:?}", host.calls());
}

#[test]
fn a_directory_delete_the_file_system_cannot_do_is_refused() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let r = run_temp(
        &host,
        "Directory: DotNet Directory; R: Text;",
        "Directory.Delete('\\TEMP\\d', true); exit('ran');",
        Some(TempFolder::default()),
    );
    assert!(unsupported(&r).contains("Directory.Delete"), "{}", unsupported(&r));
}

// corpus:"LT QX DotNet Demo Shapes"/RD_ServerTempFileName_XmlSave_Compress (RD_ServerTempFileName_XmlSave_Compress): XmlDocument.Save of a server file writes what .NET
// writes to a stream; in the company build the bytes go to its file system.
#[test]
fn xml_document_save_to_a_file_of_the_temporary_folder_saves_into_a_stream_and_writes_the_bytes() {
    let host = Fake::new(|r| match r {
        Req::Construct(t, _) if t == "System.Xml.XmlDocument" => reply(handle(4, "System.Xml.XmlDocument")),
        Req::Invoke(DotNetTarget::Instance(4), m, a) if m == "Save" => {
            assert_eq!(a.len(), 1);
            assert_eq!(a[0].value, DotNetValue::OutStream);
            Ok(DotNetReply {
                value: DotNetValue::Null,
                by_ref: vec![],
                streams: StreamEffects {
                    bridges: vec![(0, 9)],
                    written: vec![(9, b"<a />".to_vec())],
                    ..Default::default()
                },
            })
        }
        other => panic!("unexpected request {other:?}"),
    });
    let body = "X := X.XmlDocument(); X.Save('\\TEMP\\1.tmp');
        F.Open('\\TEMP\\1.tmp'); F.CreateInStream(I); I.ReadText(T); F.Close(); exit(T);";
    let vars = "X: DotNet XmlDocument; F: File; I: InStream; T: Text;";
    let r = run_temp(&host, vars, body, Some(TempFolder::default()));
    assert_eq!(text(r), "<a />");
}

// ---- ADR-056: the session's in-memory file system serves .NET's file calls ---------------------------------------

/// A file system that is neither in memory nor the company build's (as `--files-dir`): .NET file calls stay refused.
struct OnDisk;

impl al_host::FileSystem for OnDisk {
    fn read(&self, _: &str) -> Option<Vec<u8>> {
        None
    }
    fn write(&mut self, _: &str, _: &[u8]) -> Result<(), String> {
        Ok(())
    }
    fn exists(&self, _: &str) -> bool {
        false
    }
    fn remove(&mut self, _: &str) -> bool {
        false
    }
}

fn run_mem(host: &Fake, vars: &str, body: &str) -> Ran {
    run_temp(host, vars, body, None)
}

// The same calls as the company build's (corpus:"LT QX DotNet Demo Shapes"/RD_DirectoryExists_Static, corpus:"LT QX DotNet Demo Shapes"/RD_FileManagement_ServerFolderOperations), on the default in-memory file system of
// every session (ADR-056), never through the .NET host.
#[test]
fn static_directory_and_file_calls_are_served_by_the_in_memory_file_system() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let vars = "Directory: DotNet Directory; File: DotNet File; F: File; R: Text;";
    let r = run_mem(&host, vars, TEMP_OPS);
    assert_eq!(text(r), "NoYesYesNoNo");
    assert!(host.calls().is_empty(), "{:?}", host.calls());
}

// RD_DirectoryExists_Static, corpus:"LT QX DotNet Demo Shapes"/RD_DirectoryExists_Static: missing No, created Yes, with a closing separator Yes, a file
// No, '' No, TemporaryPath Yes, deleted No.
#[test]
fn directory_exists_answers_as_the_corpus_pins_it_on_the_in_memory_file_system() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let body = "P := TemporaryPath() + 'ltrd1';
        R := Format(Directory.Exists(P));
        Directory.CreateDirectory(P);
        R += Format(Directory.Exists(P)) + Format(Directory.Exists(P + '/'));
        F.TextMode(true); F.Create(P + '/f.txt'); F.Write('x'); F.Close();
        R += Format(Directory.Exists(P + '/f.txt')) + Format(Directory.Exists('')) + Format(Directory.Exists(TemporaryPath()));
        Directory.Delete(P, true);
        R += Format(Directory.Exists(P)) + Format(File.Exists(P + '/f.txt'));
        exit(R);";
    let vars = "Directory: DotNet Directory; File: DotNet File; F: File; P: Text; R: Text;";
    assert_eq!(text(run_mem(&host, vars, body)), "NoYesYesNoNoYesNoNo");
}

// Library - Report Dataset.LoadXMLDocumentFromFile checks the file a report's SaveAsXml wrote with DotNet File.Exists.
#[test]
fn file_exists_sees_what_al_wrote_and_marks_the_assumption() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let body = "F.TextMode(true); F.Create('temp/1.xml'); F.Write('x'); F.Close();
        exit(Format(File.Exists('temp/1.xml')) + Format(File.Exists('temp/2.xml')) + Format(File.Exists('C:\\x.txt')));";
    let vars = "File: DotNet File; F: File;";
    al_builtins::assumptions::take_hits();
    let r = run_mem(&host, vars, body);
    let hits = al_builtins::assumptions::take_hits();
    assert_eq!(text(r), "YesNoNo");
    assert!(
        hits.contains(&al_builtins::assumptions::Assumption::DotNetFileExistsSeesRunFiles),
        "{hits:?}"
    );
}

// Windows matches paths without case and takes `/` for `\`; whether a path that differs only so names the file is not
// pinned: refused, never answered No.
#[test]
fn a_path_that_names_a_written_file_only_ignoring_case_or_separators_is_refused() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let vars = "File: DotNet File; Directory: DotNet Directory; F: File;";
    for probe in [
        "File.Exists('TEMP/1.XML')",
        "File.Exists('temp\\1.xml')",
        "Directory.Exists('\\TEMP\\D')",
    ] {
        let body = format!(
            "Directory.CreateDirectory('\\TEMP\\d'); F.TextMode(true); F.Create('temp/1.xml'); F.Write('x'); F.Close(); exit(Format({probe}));"
        );
        let r = run_mem(&host, vars, &body);
        assert!(
            unsupported(&r).contains("ignoring case"),
            "{probe}: {}",
            unsupported(&r)
        );
    }
}

#[test]
fn file_and_directory_members_outside_the_adr_are_refused_without_reaching_the_host() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    for body in [
        "exit(File.ReadAllText('temp/1.xml'));",
        "File.WriteAllText('temp/1.xml', 'x'); exit('ran');",
        "File.Copy('temp/1.xml', 'temp/2.xml'); exit('ran');",
        "File.Delete('temp/missing.xml'); exit('ran');",
        "Directory.Delete('\\TEMP\\missing', true); exit('ran');",
    ] {
        let r = run_mem(&host, "File: DotNet File; Directory: DotNet Directory;", body);
        assert!(unsupported(&r).contains("System.IO."), "{body}: {}", unsupported(&r));
    }
    assert!(host.calls().is_empty(), "{:?}", host.calls());
}

#[test]
fn with_a_files_directory_dotnet_file_calls_stay_refused() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let (program, blocked, oi, ri) = compile(
        "File: DotNet File;",
        "exit(Format(File.Exists('temp/1.xml')));",
        ": Text",
    );
    let engine = Engine::with_dotnet(program, blocked, cfg(&host));
    let mut s = Session::with_host(engine, al_host::Host::default().with_files(OnDisk));
    let inst = s.instance(oi);
    let r = Ran {
        result: s.call(oi, ri, inst, vec![]).map(|(v, _)| v),
        session: None,
    };
    assert!(
        unsupported(&r).contains("touches the file system"),
        "{}",
        unsupported(&r)
    );
}

// XmlDocument.Save of a file: .NET saves into an AL stream and the bytes become the file of the in-memory file system,
// as in the company build (corpus:"LT QX DotNet Demo Shapes"/RD_ServerTempFileName_XmlSave_Compress).
#[test]
fn xml_document_save_to_a_file_writes_the_in_memory_file_system() {
    let host = Fake::new(|r| match r {
        Req::Construct(t, _) if t == "System.Xml.XmlDocument" => reply(handle(4, "System.Xml.XmlDocument")),
        Req::Invoke(DotNetTarget::Instance(4), m, a) if m == "Save" => {
            assert_eq!(a[0].value, DotNetValue::OutStream);
            Ok(DotNetReply {
                value: DotNetValue::Null,
                by_ref: vec![],
                streams: StreamEffects {
                    bridges: vec![(0, 9)],
                    written: vec![(9, b"<a />".to_vec())],
                    ..Default::default()
                },
            })
        }
        other => panic!("unexpected request {other:?}"),
    });
    let body = "X := X.XmlDocument(); X.Save('temp/1.xml');
        F.Open('temp/1.xml'); F.CreateInStream(I); I.ReadText(T); F.Close(); exit(T);";
    let vars = "X: DotNet XmlDocument; F: File; I: InStream; T: Text;";
    assert_eq!(text(run_mem(&host, vars, body)), "<a />");
}

#[test]
fn xml_document_save_into_a_folder_that_does_not_exist_is_refused() {
    let host = Fake::new(|r| match r {
        Req::Construct(t, _) if t == "System.Xml.XmlDocument" => reply(handle(4, "System.Xml.XmlDocument")),
        other => panic!("unexpected request {other:?}"),
    });
    let r = run_mem(
        &host,
        "X: DotNet XmlDocument;",
        "X := X.XmlDocument(); X.Save('\\TEMP\\nofolder\\1.xml'); exit('ran');",
    );
    assert!(unsupported(&r).contains("does not exist"), "{}", unsupported(&r));
}

// XmlDocument.Load of a file: .NET reads the file's bytes as a stream (Library - XPath XML Reader, Library - Report Dataset).
#[test]
fn xml_document_load_of_a_file_reads_it_from_the_in_memory_file_system() {
    let host = Fake::new(|r| match r {
        Req::Construct(t, _) if t == "System.Xml.XmlDocument" => reply(handle(4, "System.Xml.XmlDocument")),
        Req::Invoke(DotNetTarget::Instance(4), m, a) if m == "Load" => {
            assert_eq!(a[0].value, DotNetValue::InStream(b"<a />\r\n".to_vec()));
            reply(DotNetValue::Null)
        }
        other => panic!("unexpected request {other:?}"),
    });
    let body = "F.TextMode(true); F.Create('temp/1.xml'); F.Write('<a />'); F.Close();
        X := X.XmlDocument(); X.Load('temp/1.xml'); exit('ran');";
    assert_eq!(text(run_mem(&host, "X: DotNet XmlDocument; F: File;", body)), "ran");
    let host = Fake::new(|r| match r {
        Req::Construct(t, _) if t == "System.Xml.XmlDocument" => reply(handle(4, "System.Xml.XmlDocument")),
        other => panic!("unexpected request {other:?}"),
    });
    let r = run_mem(
        &host,
        "X: DotNet XmlDocument;",
        "X := X.XmlDocument(); X.Load('temp/none.xml'); exit('ran');",
    );
    assert!(unsupported(&r).contains("does not exist"), "{}", unsupported(&r));
}

// Any other .NET member that opens a file by its path would reach the real disk through the helper: refused (ADR-056).
#[test]
fn a_dotnet_constructor_that_opens_a_file_by_path_is_refused_before_the_host() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let r = run_mem(
        &host,
        "R: DotNet StreamReader;",
        "R := R.StreamReader('temp/1.xml'); exit('ran');",
    );
    assert!(unsupported(&r).contains("file by its path"), "{}", unsupported(&r));
    assert!(host.calls().is_empty(), "{:?}", host.calls());
}

// ---- An AL stream held by a DotNet System.IO.Stream (corpus:"LT SG DotNet Streams") ------------------

const STREAM_VARS: &str = "B: Record \"ALT Blob\" temporary; O: OutStream; I: InStream; S: DotNet Stream; T: Text;";

/// What the Blob holds, read back as text.
const READ_BACK: &str = "B.Data.CreateInStream(I); I.ReadText(T); exit(T);";

/// A host that answers `Encoding.UTF8.GetBytes('cde')` with byte[] handle 7 and `Convert.ToBase64String` of it.
fn bytes_host() -> Fake {
    Fake::new(|r| match r {
        Req::Get(DotNetTarget::Static(t), m) if t.name == "System.Text.Encoding" && m == "UTF8" => {
            reply(handle(6, "System.Text.UTF8Encoding"))
        }
        Req::Invoke(DotNetTarget::Instance(6), m, _) if m == "GetBytes" => reply(handle(7, "System.Byte[]")),
        Req::Get(DotNetTarget::Instance(7), m) if m == "Length" => reply(DotNetValue::Int32(3)),
        Req::Invoke(DotNetTarget::Static(t), m, a) if t.name == "System.Convert" && m == "ToBase64String" => {
            assert_eq!(a[0].value, handle(7, "System.Byte[]"));
            reply(DotNetValue::Str("Y2Rl".into()))
        }
        other => panic!("unexpected request {other:?}"),
    })
}

#[test]
fn an_outstream_given_to_a_stream_variable_describes_itself_without_a_host() {
    let host = no_host();
    let r = run(
        &host,
        STREAM_VARS,
        "B.Data.CreateOutStream(O); O.WriteText('ab'); S := O; \
         exit(S.GetType().FullName + '|' + Format(S.CanRead) + Format(S.CanWrite) + Format(S.CanSeek) + '|' + \
         Format(S.Length) + '|' + Format(S.Position) + '|' + Format(IsNull(S)));",
        ": Text",
    );
    assert_eq!(
        text(r),
        "Microsoft.Dynamics.Nav.Runtime.NavBLOB+InternalStream|YesYesYes|2|2|No"
    );
    assert_eq!(host.log(), vec![]);
}

#[test]
fn write_byte_and_write_of_a_byte_array_reach_the_blob_at_once() {
    let host = bytes_host();
    let r = run(
        &host,
        &format!("{STREAM_VARS} E: DotNet Encoding; Bytes: DotNet ClrBytes;"),
        &format!(
            "B.Data.CreateOutStream(O); S := O; S.WriteByte(65); S.WriteByte(66); Bytes := E.UTF8.GetBytes('cde'); \
             S.Write(Bytes, 0, Bytes.Length); S.Write(Bytes, 1, 1); S.Flush(); {READ_BACK}"
        ),
        ": Text",
    );
    assert_eq!(text(r), "ABcded");
}

#[test]
fn al_writes_and_stream_writes_keep_their_own_positions() {
    let r = run(
        &no_host(),
        STREAM_VARS,
        &format!(
            "B.Data.CreateOutStream(O); O.WriteText('a'); S := O; S.WriteByte(66); O.WriteText('c'); S.WriteByte(68); {READ_BACK}"
        ),
        ": Text",
    );
    assert_eq!(text(r), "acD");
}

#[test]
fn after_close_or_dispose_an_al_write_goes_over_the_stream_bytes() {
    for end in ["Close", "Dispose"] {
        let r = run(
            &no_host(),
            STREAM_VARS,
            &format!("B.Data.CreateOutStream(O); S := O; S.WriteByte(65); S.{end}(); O.WriteText('z'); {READ_BACK}"),
            ": Text",
        );
        assert_eq!(text(r), "z", "{end}");
    }
}

#[test]
fn a_stream_write_after_close_succeeds_but_what_it_wrote_is_not_pinned() {
    let r = run(
        &no_host(),
        STREAM_VARS,
        &format!("B.Data.CreateOutStream(O); S := O; S.WriteByte(65); S.Close(); S.WriteByte(66); {READ_BACK}"),
        ": Text",
    );
    assert!(unsupported(&r).contains("after Close"), "{}", unsupported(&r));
}

#[test]
fn an_outstream_given_to_a_system_object_raises_not_supported_type() {
    let r = run(
        &no_host(),
        "B: Record \"ALT Blob\" temporary; O: OutStream; X: DotNet ClrObject;",
        "B.Data.CreateOutStream(O); asserterror X := O; exit(GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(IsNull(X)));",
        ": Text",
    );
    assert_eq!(text(r), "The type NavOutStream is unknown.|NotSupportedType|Yes");
}

#[test]
fn an_instream_given_to_a_stream_variable_reads_by_itself_and_ends_where_al_read_to() {
    let host = no_host();
    let r = run(
        &host,
        &format!("{STREAM_VARS} T2: Text;"),
        "B.Data.CreateOutStream(O); O.WriteText('hello'); B.Data.CreateInStream(I); S := I; \
         T := S.GetType().FullName + '|' + Format(S.CanRead) + Format(S.CanWrite) + Format(S.CanSeek) + '|' + \
         Format(S.Length) + '|' + Format(S.Position) + '|' + Format(S.ReadByte()) + '|'; \
         I.ReadText(T2); exit(T + T2 + '|' + Format(S.ReadByte()));",
        ": Text",
    );
    let _ = host;
    assert_eq!(
        text(r),
        "Microsoft.Dynamics.Nav.Runtime.NavBLOB+InternalStream|YesYesYes|5|0|104|hello|-1"
    );
}

#[test]
fn what_no_test_pins_about_a_dotnet_stream_over_an_al_stream_is_refused() {
    let refused = |vars: &str, body: &str| -> String {
        let host = Fake::new(|r| match r {
            Req::Construct(..) => reply(handle(9, "System.IO.MemoryStream")),
            other => panic!("unexpected request {other:?}"),
        });
        let r = run(
            &host,
            &format!("{STREAM_VARS} {vars}"),
            &format!("{body} exit('');"),
            ": Text",
        );
        unsupported(&r)
    };
    // A .NET read after an AL read that stopped before the end.
    refused(
        "T2: Text[1];",
        "B.Data.CreateOutStream(O); O.WriteText('hello'); B.Data.CreateInStream(I); S := I; I.Read(T2, 1); S.ReadByte();",
    );
    // A byte value WriteByte cannot hold.
    refused("", "B.Data.CreateOutStream(O); S := O; S.WriteByte(256);");
    // A read from the OutStream side, a write to the InStream side.
    refused("", "B.Data.CreateOutStream(O); S := O; S.ReadByte();");
    refused(
        "",
        "B.Data.CreateOutStream(O); B.Data.CreateInStream(I); S := I; S.WriteByte(1);",
    );
    // Length and Position after a write.
    refused(
        "",
        "B.Data.CreateOutStream(O); S := O; S.WriteByte(65); T := Format(S.Length);",
    );
    refused(
        "",
        "B.Data.CreateOutStream(O); B.Data.CreateInStream(I); S := I; S.ReadByte(); T := Format(S.Position);",
    );
    // A member no test calls.
    refused("", "B.Data.CreateOutStream(O); S := O; S.SetLength(0);");
    // An OutStream whose position is not the end of the Blob.
    refused(
        "",
        "B.Data.CreateOutStream(O); O.WriteText('ab'); B.Data.CreateOutStream(O); S := O;",
    );
    // An AL write that ends elsewhere than the .NET stream's position.
    refused(
        "",
        "B.Data.CreateOutStream(O); S := O; S.WriteByte(65); S.WriteByte(66); O.WriteText('z'); S.WriteByte(67);",
    );
    // The stream handed to a .NET object.
    assert!(
        refused(
            "M: DotNet MsMemoryStream;",
            "B.Data.CreateOutStream(O); S := O; M := M.MemoryStream(); M.CopyTo(S);",
        )
        .contains("runtime-provided")
    );
    // An InStream given to a System.Object.
    refused(
        "X: DotNet ClrObject;",
        "B.Data.CreateOutStream(O); B.Data.CreateInStream(I); X := I;",
    );
}

// ---- the member of a .NET enum named through a property (`Graphics.SmoothingMode::AntiAlias`) -------------

/// System Application, Image Impl..Resize (ImageImpl.Codeunit.al:97 and :129) writes
/// `Graphics.SmoothingMode := Graphics.SmoothingMode::AntiAlias;`: the member of the enum the property holds. It
/// passes on real BC (the reporter's run of Image.Resize). The property is read for the type of its value, then
/// the member is read on that type, as for `Mode::Decompress` on a variable (assumption
/// `dotnet-enum-member-through-property`).
#[test]
fn an_enum_member_named_through_a_property_reads_the_member_of_the_property_type() {
    let ty = "System.Xml.XmlNodeType";
    let host = Fake::new(move |r| match r {
        Req::Construct(t, _) if t == "System.Xml.XmlDocument" => reply(handle(4, "System.Xml.XmlDocument")),
        Req::Get(DotNetTarget::Instance(4), n) if n == "NodeType" => reply(DotNetValue::Enum {
            ty: ty.into(),
            name: "Document".into(),
            ordinal: 9,
        }),
        Req::Get(DotNetTarget::Value(DotNetValue::Enum { ty: t, .. }), n) if t == ty && n == "Element" => {
            reply(DotNetValue::Enum {
                ty: ty.into(),
                name: "Element".into(),
                ordinal: 1,
            })
        }
        Req::Set(DotNetTarget::Instance(4), n, _) if n == "NodeType" => reply(DotNetValue::Null),
        other => panic!("unexpected {other:?}"),
    });
    let r = run(
        &host,
        "X: DotNet XmlDocument;",
        "X := X.XmlDocument(); X.NodeType := X.NodeType::Element;",
        "",
    );
    r.result.as_ref().expect("runs");
    assert_eq!(
        host.calls().last(),
        Some(&Req::Set(
            DotNetTarget::Instance(4),
            "NodeType".into(),
            DotNetValue::Enum {
                ty: ty.into(),
                name: "Element".into(),
                ordinal: 1
            }
        ))
    );
}

/// On an unassigned variable BC still names the member (its compiler knows the property's type); here the property
/// cannot be read, so the expression is refused rather than raising an error BC does not raise.
#[test]
fn an_enum_member_named_through_a_property_of_an_unassigned_variable_is_refused() {
    let host = Fake::new(|r| panic!("unexpected {r:?}"));
    let r = run(
        &host,
        "X: DotNet XmlDocument; V: DotNet ClrObject;",
        "V := X.NodeType::Element;",
        "",
    );
    let why = unsupported(&r);
    assert!(why.contains("NodeType") && why.contains("unassigned"), "{why}");
}

// ADR-056: WorkbookWriter.Create(fileName) of Excel Buffer (CreateBook into File Management.ServerTempFileName) writes into an
// AL stream, the stream form of the same class; the bytes become the file when the writer is closed. Excel Buffer reads the
// file back with AL's File (SaveToStream through File Management.BLOBImportFromServerFile).
const WBW: &str = "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookWriter";
const WBR: &str = "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookReader";
const WSW: &str = "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorksheetWriter";

fn workbook_host() -> Fake {
    Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a) if t.name == WBW && m == "Create" => {
            assert_eq!(a.len(), 1);
            assert_eq!(a[0].value, DotNetValue::OutStream);
            Ok(DotNetReply {
                value: handle(5, WBW),
                by_ref: vec![],
                streams: StreamEffects {
                    bridges: vec![(0, 9)],
                    ..Default::default()
                },
            })
        }
        Req::Get(DotNetTarget::Instance(5), m) if m == "FirstWorksheet" => reply(handle(6, WSW)),
        Req::Invoke(DotNetTarget::Instance(5), m, _) if m == "Close" => Ok(DotNetReply {
            value: DotNetValue::Null,
            by_ref: vec![],
            streams: StreamEffects {
                written: vec![(9, b"PK-book".to_vec())],
                ..Default::default()
            },
        }),
        other => panic!("unexpected request {other:?}"),
    })
}

#[test]
fn workbook_writer_create_of_a_file_writes_the_in_memory_file_system_when_it_is_closed() {
    let host = workbook_host();
    let body = "W := W.Create('temp/1.xlsx'); W.Close();
        F.Open('temp/1.xlsx'); F.CreateInStream(I); I.ReadText(T); F.Close(); exit(T);";
    let vars = "W: DotNet WorkbookWriter; F: File; I: InStream; T: Text;";
    assert_eq!(text(run_mem(&host, vars, body)), "PK-book");
}

// Excel Buffer.CloseBook: `Close` of the workbook writer, then `Clear` of its worksheet writer and of the workbook writer. After
// the Close the two variables are unassigned and the file keeps what Close wrote (assumption clear-closed-workbook-writer: Microsoft's
// Tests-ERM "ERM Analysis View Excel Export" AnalysisViewGeneralInfo passes on real BC through CloseBook and reads the file).
#[test]
fn clear_of_a_closed_workbook_writer_and_its_worksheet_writer_unassigns_them() {
    let host = workbook_host();
    let body = "W := W.Create('temp/1.xlsx'); S := W.FirstWorksheet; W.Close(); Clear(S); Clear(W);
        F.Open('temp/1.xlsx'); F.CreateInStream(I); I.ReadText(T); F.Close();
        exit(Format(IsNull(S)) + ' ' + Format(IsNull(W)) + ' ' + T);";
    let vars = "W: DotNet WorkbookWriter; S: DotNet WorksheetWriter; F: File; I: InStream; T: Text;";
    assert_eq!(text(run_mem(&host, vars, body)), "Yes Yes PK-book");
}

// Before the workbook is closed, a Clear may dispose the writer and change what Close writes: not pinned, refused.
#[test]
fn clear_of_a_workbook_or_worksheet_writer_before_the_close_is_refused() {
    let vars = "W: DotNet WorkbookWriter; S: DotNet WorksheetWriter;";
    let host = workbook_host();
    let r = run_mem(
        &host,
        vars,
        "W := W.Create('temp/1.xlsx'); S := W.FirstWorksheet; Clear(S); exit('ran');",
    );
    assert!(unsupported(&r).contains("WorksheetWriter"), "{}", unsupported(&r));
    let host = workbook_host();
    let r = run_mem(&host, vars, "W := W.Create('temp/1.xlsx'); Clear(W); exit('ran');");
    assert!(unsupported(&r).contains("WorkbookWriter"), "{}", unsupported(&r));
}

// Excel Buffer.OpenBookStream: `XlWrkShtReader := XlWrkBkReader.GetWorksheetByName(SheetName)`. The .NET method is generic
// only (`T GetWorksheetByName<T>(string)`); it works on real BC only with T = the variable's type WorksheetReader (the method
// converts the sheet to T). When the host finds no plain method, the call is made again closed over the declared type of the
// variable the result is stored into (assumption dotnet-generic-result-type, Microsoft's Tests-ERM "ERM Account Schedule II"
// CreateNewExcelTemplate).
const WSR: &str = "Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorksheetReader";

fn generic_host() -> Fake {
    Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, _) if t.name == WBR && m == "Open" => reply(handle(5, WBR)),
        Req::Invoke(DotNetTarget::Instance(5), m, _) if m == "GetWorksheetByName" => Err(DotNetFailure::Refused(
            format!("member 'GetWorksheetByName' of '{WBR}' is generic only: its type argument is not known"),
        )),
        Req::InvokeGeneric(DotNetTarget::Instance(5), m, g, a)
            if m == "GetWorksheetByName" && g == WSR && a.len() == 1 =>
        {
            reply(handle(6, WSR))
        }
        other => panic!("unexpected request {other:?}"),
    })
}

#[test]
fn a_generic_only_method_is_closed_over_the_type_of_the_variable_it_is_assigned_to() {
    let host = generic_host();
    let vars = "R: DotNet WorkbookReader; S: DotNet WorksheetReader; B: Record \"ALT Blob\"; I: InStream;";
    let body =
        "B.Data.CreateInStream(I); R := R.Open(I); S := R.GetWorksheetByName('Sheet1'); exit(Format(IsNull(S)));";
    assert_eq!(text(run_mem(&host, vars, body)), "No");
}

// Not assigned to a DotNet variable, the type argument is not known: refused.
#[test]
fn a_generic_only_method_whose_result_is_not_stored_into_a_dotnet_variable_is_refused() {
    let host = generic_host();
    let vars = "R: DotNet WorkbookReader; B: Record \"ALT Blob\"; I: InStream;";
    let body = "B.Data.CreateInStream(I); R := R.Open(I); R.GetWorksheetByName('Sheet1'); exit('ran');";
    let r = run_mem(&host, vars, body);
    assert!(unsupported(&r).contains("generic only"), "{}", unsupported(&r));
}

// Excel Buffer.ReadSheet ends with CloseBook, which clears the worksheet reader and the workbook reader: both become unassigned
// (assumption clear-workbook-reader, Microsoft's Tests-ERM "ERM Account Schedule II" CreateNewExcelTemplate reads two
// workbooks this way). A later call on a reader another variable still holds is refused: whether the Clear disposed it is not
// pinned.
#[test]
fn clear_of_a_workbook_reader_and_its_worksheet_reader_unassigns_them() {
    let host = generic_host();
    let vars = "R: DotNet WorkbookReader; S: DotNet WorksheetReader; B: Record \"ALT Blob\"; I: InStream;";
    let body = "B.Data.CreateInStream(I); R := R.Open(I); S := R.GetWorksheetByName('Sheet1'); Clear(S); Clear(R);
        exit(Format(IsNull(S)) + ' ' + Format(IsNull(R)));";
    assert_eq!(text(run_mem(&host, vars, body)), "Yes Yes");
}

#[test]
fn a_call_on_a_worksheet_reader_cleared_through_another_variable_is_refused() {
    let host = generic_host();
    let vars = "R: DotNet WorkbookReader; S: DotNet WorksheetReader; S2: DotNet WorksheetReader; B: Record \"ALT Blob\"; I: InStream;";
    let body = "B.Data.CreateInStream(I); R := R.Open(I); S := R.GetWorksheetByName('Sheet1'); S2 := S; Clear(S); exit(Format(S2.RowCount));";
    let r = run_mem(&host, vars, body);
    assert!(
        unsupported(&r).contains("cleared through another variable"),
        "{}",
        unsupported(&r)
    );
}

// What the file holds while the writer is open is not pinned (.NET has created it; its bytes before Close are the package's
// business): a look at it is refused.
#[test]
fn a_workbook_file_read_before_its_writer_is_closed_is_refused() {
    let host = workbook_host();
    let body = "W := W.Create('temp/1.xlsx');
        F.Open('temp/1.xlsx'); F.CreateInStream(I); I.ReadText(T); F.Close(); exit(T);";
    let vars = "W: DotNet WorkbookWriter; F: File; I: InStream; T: Text;";
    let r = run_mem(&host, vars, body);
    assert!(unsupported(&r).contains("WorkbookWriter"), "{}", unsupported(&r));
}

#[test]
fn workbook_writer_create_into_a_folder_that_does_not_exist_is_refused_before_the_host() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let r = run_mem(
        &host,
        "W: DotNet WorkbookWriter;",
        "W := W.Create('\\TEMP\\nofolder\\1.xlsx'); exit('ran');",
    );
    assert!(unsupported(&r).contains("does not exist"), "{}", unsupported(&r));
    assert!(host.calls().is_empty(), "{:?}", host.calls());
}

// WorkbookReader.Open(fileName) (Excel Buffer.OpenBook) reads the file's bytes as a stream, the stream form of the class.
#[test]
fn workbook_reader_open_of_a_file_reads_it_from_the_in_memory_file_system() {
    let host = Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a) if t.name == WBR && m == "Open" => {
            assert_eq!(a.len(), 1);
            assert_eq!(a[0].value, DotNetValue::InStream(b"PK-book".to_vec()));
            reply(handle(6, WBR))
        }
        other => panic!("unexpected request {other:?}"),
    });
    let body = "F.Create('temp/1.xlsx'); F.CreateOutStream(O); O.WriteText('PK-book'); F.Close();
        R := R.Open('temp/1.xlsx'); exit('ran');";
    let vars = "R: DotNet WorkbookReader; F: File; O: OutStream;";
    assert_eq!(text(run_mem(&host, vars, body)), "ran");
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let r = run_mem(
        &host,
        "R: DotNet WorkbookReader;",
        "R := R.Open('temp/none.xlsx'); exit('ran');",
    );
    assert!(unsupported(&r).contains("does not exist"), "{}", unsupported(&r));
}

// WorkbookWriter.Open(fileName) edits an existing workbook: it reads and writes the file. Not served (refused, never sent to
// .NET).
#[test]
fn workbook_writer_open_of_a_file_is_refused_before_the_host() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let body = "F.Create('temp/1.xlsx'); F.CreateOutStream(O); O.WriteText('PK-book'); F.Close();
        W := W.Open('temp/1.xlsx'); exit('ran');";
    let r = run_mem(&host, "W: DotNet WorkbookWriter; F: File; O: OutStream;", body);
    assert!(unsupported(&r).contains("file by its path"), "{}", unsupported(&r));
}

// ---- System.Environment.GetEnvironmentVariable (issue 6222) --------------------------------

/// Every environment variable reads as not set (owner decision 2026-10-30, issue 6222): the answer of a BC container
/// that sets none, never the host's environment. An unset variable is a null string: `= ''` is true, `+ 'x'` gives
/// 'x', assigned to a Text it is empty and to a Variant it is neither Text nor DotNet
/// (corpus:"Test DotNet Value Kinds"/ClrResults_ReadAsTheirAlKind, corpus:"Test DotNet Value Kinds"/NullStringResult_IsEmptyInExpressions).
#[test]
fn every_environment_variable_reads_as_a_null_string_without_the_host() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    let r = run(
        &host,
        "E: DotNet Environment; T: Text; V: Variant;",
        "T := E.GetEnvironmentVariable('PATH'); V := E.GetEnvironmentVariable('HOME'); \
         exit(Format(E.GetEnvironmentVariable('X') = '') + '|' + Format(StrLen(T)) + '|' + \
         (E.GetEnvironmentVariable('X') + 'x') + '|' + Format(V.IsText()) + Format(V.IsDotNet()));",
        ": Text",
    );
    assert_eq!(text(r), "Yes|0|x|NoNo");
    assert_eq!(host.log(), vec![]);
}

/// The overload with a target answers the same, whatever the target (owner decision 2026-10-30, issue 6222).
#[test]
fn the_overload_with_a_target_also_reads_as_not_set() {
    let host = Fake::new(|r| match r {
        Req::Get(DotNetTarget::Static(t), n) if t.name == "System.EnvironmentVariableTarget" && n == "Machine" => {
            reply(DotNetValue::Enum {
                ty: "System.EnvironmentVariableTarget".into(),
                name: "Machine".into(),
                ordinal: 2,
            })
        }
        other => panic!("unexpected {other:?}"),
    });
    let r = run(
        &host,
        "E: DotNet Environment; Target: DotNet EnvironmentVariableTarget; T: Text;",
        "T := E.GetEnvironmentVariable('PATH', Target.Machine); exit('[' + T + ']');",
        ": Text",
    );
    assert_eq!(text(r), "[]");
}

/// Every other member of System.Environment stays refused: it would read the host (issue 6222).
#[test]
fn other_environment_members_stay_refused() {
    let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
    for body in [
        "exit(E.MachineName);",
        "exit(E.GetEnvironmentVariable());",
        "E.SetEnvironmentVariable('A', 'B');",
    ] {
        let ret = if body.starts_with("exit") { ": Text" } else { "" };
        let r = run(&host, "E: DotNet Environment;", body, ret);
        let why = unsupported(&r);
        assert!(why.contains("System.Environment"), "{body}: {why}");
    }
}

/// The shape of issue 6222: a TryFunction that raises an error when the variable is empty, and a caller that falls
/// back when it returns false. On a BC container that sets no variable the TryFunction returns false.
#[test]
fn the_issue_6222_try_function_falls_back_when_the_variable_is_not_set() {
    let src = "dotnet { assembly(\"mscorlib\") { type(\"System.Environment\"; \"System.Environment\") { } } }
codeunit 50100 C
{
    procedure HostEnvironmentType(): Text
    var
        Env: Text;
    begin
        if TryGetHostEnvironmentType(Env) then
            exit(Env);
        exit('from the web client URL');
    end;

    [TryFunction]
    local procedure TryGetHostEnvironmentType(var EnvironmentType: Text)
    var
        Environment: DotNet \"System.Environment\";
        HostEnvironment: Text;
    begin
        HostEnvironment := Environment.GetEnvironmentVariable('MY_HOST_ENVIRONMENT');
        if HostEnvironment = '' then
            Error('No MY_HOST_ENVIRONMENT environment variable set.');
        EnvironmentType := HostEnvironment;
    end;
}";
    assert_eq!(
        al_testkit::text(al_testkit::run(src, "HostEnvironmentType")),
        "from the web client URL"
    );
}

/// al-runner issue 6380: `Identity Management.IsWindowsAuthentication` (and its two siblings) asks
/// `NavUserAccountHelper` for the service tier's credential type. The corpus CI containers answer user name and password
/// (corpus writer Y5, branch al-runtime-rs-staging-y5, corpus:"LT Y5 Auth OnPrem Tests"/Y5_AuthOnPrem_CredentialTypeMembers), and
/// both of the runner's environments are such a container.
#[test]
fn the_credential_type_is_user_name_and_password() {
    use al_builtins::assumptions::take_hits;
    for env in [
        None,
        Some(al_host::Environment::Saas),
        Some(al_host::Environment::OnPrem),
    ] {
        let host = Fake::new(|r| panic!("the host must not be called: {r:?}"));
        let (program, blocked, oi, ri) = compile(
            "U: DotNet NavUserAccountHelper;",
            "exit(Format(U.IsWindowsAuthentication()) + Format(U.IsUserNamePasswordAuthentication()) + Format(U.IsAccessControlServiceAuthentication()));",
            ": Text",
        );
        let engine = Engine::with_dotnet(program, blocked, cfg(&host));
        let mut s = match env {
            None => Session::new(engine),
            Some(e) => Session::with_host(engine, al_host::Host::default().in_environment(e)),
        };
        let inst = s.instance(oi);
        take_hits();
        match s.call(oi, ri, inst, vec![]).map(|(v, _)| v) {
            Ok(Value::Text(t)) => assert_eq!(t, "NoYesNo", "{env:?}"),
            other => panic!("{env:?}: {other:?}"),
        }
        assert!(take_hits().is_empty(), "pinned, not assumed");
    }
}

/// A host whose XmlDocument raises the XmlException `message` on every call.
fn xml_exception(message: &'static str) -> Fake {
    Fake::new(move |r| match r {
        Req::Construct(t, _) if t.contains("XmlDocument") => reply(handle(5, "System.Xml.XmlDocument")),
        Req::Construct(..) => reply(handle(9, "System.IO.MemoryStream")),
        Req::Invoke(..) => Err(DotNetFailure::Exception(DotNetException {
            clr_type: "System.Xml.XmlException".into(),
            message: message.into(),
            inner: vec![],
            ..Default::default()
        })),
        other => panic!("unexpected request {other:?}"),
    })
}

// XmlDocument.Load and LoadXml raise the XmlException's message as `A call to System.Xml.XmlDocument.<member> failed with this
// message: ...`, code DotNetInvoke:Xml (onprem-dotnet corpus:"LT AE XmlDocument Load Errors"/LoadXml_NotXml LoadXml_NotXml, corpus:"LT AE XmlDocument Load Errors"/Load_EmptyStream
// Load_EmptyStream).
#[test]
fn xml_document_load_and_load_xml_raise_the_xml_exception() {
    let host = xml_exception("Data at the root level is invalid. Line 1, position 1.");
    let r = run(
        &host,
        "D: DotNet XmlDocument; M: DotNet MemoryStream;",
        "D := D.XmlDocument(); M := M.MemoryStream(); asserterror D.Load(M); exit(GetLastErrorText() + '#' + GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Xml.XmlDocument.Load failed with this message: Data at the root level is invalid. Line 1, position 1.#DotNetInvoke:Xml"
    );
    let r = run(
        &host,
        "D: DotNet XmlDocument;",
        "D := D.XmlDocument(); asserterror D.LoadXml('not xml'); exit(GetLastErrorText() + '#' + GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Xml.XmlDocument.LoadXml failed with this message: Data at the root level is invalid. Line 1, position 1.#DotNetInvoke:Xml"
    );
}

// ---- ZipArchive in Create mode (corpus:"LT Y44 Zip Create Mode", corpus PR 962) ----------

/// A ZipArchive (1) over a MemoryStream (9); CreateEntry gives entry 2, 4, ...; Open on an entry gives stream entry + 1.
fn zip_host(fail: Option<(&'static str, &'static str, &'static str)>) -> Fake {
    let next = Arc::new(Mutex::new(2u64));
    Fake::new(move |r| {
        let raise = |member: &str| match fail {
            Some((m, t, msg)) if m == member => Some(Err(DotNetFailure::Exception(DotNetException {
                clr_type: t.into(),
                message: msg.into(),
                inner: vec![],
                ..Default::default()
            }))),
            _ => None,
        };
        match r {
            Req::Construct(t, _) if t == "System.IO.MemoryStream" => reply(handle(9, "System.IO.MemoryStream")),
            Req::Construct(t, _) if t == "System.IO.Compression.ZipArchive" => {
                reply(handle(1, "System.IO.Compression.ZipArchive"))
            }
            Req::Invoke(DotNetTarget::Instance(1), m, _) if m == "CreateEntry" => {
                raise("CreateEntry").unwrap_or_else(|| {
                    let mut n = next.lock().unwrap();
                    let h = *n;
                    *n += 2;
                    reply(handle(h, "System.IO.Compression.ZipArchiveEntry"))
                })
            }
            Req::Get(DotNetTarget::Instance(1), m) if m == "Entries" => raise("Entries").unwrap(),
            Req::Invoke(DotNetTarget::Instance(1), m, _) if m == "Entries" => raise("Entries").unwrap(),
            Req::Invoke(DotNetTarget::Instance(h), m, _) if m == "Open" && h % 2 == 0 => {
                reply(handle(h + 1, "System.IO.Compression.DeflateStream"))
            }
            Req::Invoke(DotNetTarget::Instance(_), m, _) if m == "Dispose" || m == "WriteByte" => {
                reply(DotNetValue::Null)
            }
            other => panic!("{other:?}"),
        }
    })
}

const ZIP_VARS: &str = "M: DotNet MemoryStream; Z: DotNet ZipArchive; E: DotNet ZipArchiveEntry; S: DotNet Stream;
    B: Record \"ALT Blob\" temporary; O: OutStream; I: InStream;";
const ZIP_OPEN: &str = "B.Data.CreateOutStream(O); O.WriteText('abc'); B.Data.CreateInStream(I); M := M.MemoryStream();
    Z := Z.ZipArchive(M);";

fn disposed(host: &Fake) -> Vec<u64> {
    host.calls()
        .into_iter()
        .filter_map(|r| match r {
            Req::Invoke(DotNetTarget::Instance(h), m, _) if m == "Dispose" => Some(h),
            _ => None,
        })
        .collect()
}

/// corpus:"LT Y44 Zip Create Mode" Zip_TwoEntries_CopyStreamIntoOpen: the stream Open() returns is closed at the end of the statement, so
/// the next CreateEntry works; Zip_OpenTemporaryNoCopy_SecondCreate: also when it is the receiver of a call.
#[test]
fn the_temporary_stream_of_zip_archive_entry_open_is_disposed_after_its_statement() {
    let host = zip_host(None);
    let r = run(
        &host,
        ZIP_VARS,
        &format!(
            "{ZIP_OPEN} E := Z.CreateEntry('a.txt'); CopyStream(E.Open(), I); E := Z.CreateEntry('b.txt'); E.Open().WriteByte(65); exit('ok');"
        ),
        ": Text",
    );
    assert_eq!(text(r), "ok");
    assert_eq!(disposed(&host), vec![3, 5]);
}

/// corpus:"LT Y44 Zip Create Mode" Zip_OpenKeptInVariable_SecondCreate: a stream kept in a variable stays open (CopyStream does not close it).
#[test]
fn a_zip_entry_stream_kept_in_a_variable_is_not_disposed() {
    let host = zip_host(None);
    let r = run(
        &host,
        ZIP_VARS,
        &format!("{ZIP_OPEN} E := Z.CreateEntry('a.txt'); S := E.Open(); CopyStream(S, I); exit('ok');"),
        ": Text",
    );
    assert_eq!(text(r), "ok");
    assert_eq!(disposed(&host), Vec::<u64>::new());
}

fn zip_error(fail: (&'static str, &'static str, &'static str), body: &str) -> String {
    let r = run(
        &zip_host(Some(fail)),
        ZIP_VARS,
        &format!("{ZIP_OPEN} asserterror {body}; exit(GetLastErrorText() + '|' + GetLastErrorCode());"),
        ": Text",
    );
    text(r)
}

/// corpus:"LT Y44 Zip Create Mode" Zip_OpenKeptInVariable_SecondCreate, Zip_EntriesInCreateMode, Zip_CreateEntry_AfterDispose.
#[test]
fn the_pinned_zip_archive_exceptions_raise_dotnet_invoke_errors() {
    assert_eq!(
        zip_error(
            (
                "CreateEntry",
                "System.IO.IOException",
                "Entries cannot be created while previously created entries are still open."
            ),
            "Z.CreateEntry('b.txt')"
        ),
        "A call to System.IO.Compression.ZipArchive.CreateEntry failed with this message: Entries cannot be created while previously created entries are still open.|DotNetInvoke:IO"
    );
    assert_eq!(
        zip_error(
            (
                "Entries",
                "System.NotSupportedException",
                "Cannot access entries in Create mode."
            ),
            "M := Z.Entries"
        ),
        "A call to System.IO.Compression.ZipArchive.Entries failed with this message: Cannot access entries in Create mode.|DotNetInvoke:NotSupported"
    );
    assert_eq!(
        zip_error(
            (
                "CreateEntry",
                "System.ObjectDisposedException",
                "Cannot access a disposed object.\nObject name: 'System.IO.Compression.ZipArchive'."
            ),
            "Z.CreateEntry('b.txt')"
        ),
        "A call to System.IO.Compression.ZipArchive.CreateEntry failed with this message: Cannot access a disposed object.\nObject name: 'System.IO.Compression.ZipArchive'.|DotNetInvoke:ObjectDisposed"
    );
}

/// corpus:"LT Y44 Zip Create Mode" Zip_CreateEntry_NoObject: CreateEntry, Entries and Dispose on a ZipArchive variable that holds no object.
#[test]
fn a_zip_archive_member_on_no_object_raises_dotnet_variable_not_created() {
    for (body, member) in [
        ("Z.CreateEntry('x.txt')", "CreateEntry"),
        ("M := Z.Entries", "Entries"),
        ("Z.Dispose()", "Dispose"),
    ] {
        let r = run(
            &zip_host(None),
            ZIP_VARS,
            &format!("asserterror {body}; exit(GetLastErrorText() + '|' + GetLastErrorCode());"),
            ": Text",
        );
        assert_eq!(
            text(r),
            format!(
                "A DotNet variable has not been instantiated. Attempting to call System.IO.Compression.ZipArchive.{member} in CodeUnit C: F|DotNetVariableNotCreated"
            )
        );
    }
}

/// corpus:"LT Y44 Zip Create Mode" ReadZip (Zip_TwoEntries_CopyStreamIntoOpen `content_<i>`): CopyStream from the temporary stream of
/// ZipArchiveEntry.Open() reads it whole, then closes it; from a stream kept in a variable it stays refused.
#[test]
fn copystream_from_a_temporary_zip_entry_stream_reads_it_whole_and_closes_it() {
    let host2 = zip_host(None);
    let r = run(
        &host2,
        &format!("{ZIP_VARS} a: Text;"),
        &format!(
            "{ZIP_OPEN} E := Z.CreateEntry('a.txt'); B.Data.CreateOutStream(O); CopyStream(O, E.Open());
            B.Data.CreateInStream(I); I.ReadText(a); exit(a);"
        ),
        ": Text",
    );
    assert_eq!(text(r), "hello");
    assert!(host2.log().contains(&Req::StreamRead(3)), "{:?}", host2.log());
    assert_eq!(disposed(&host2), vec![3]);
    let r = run(
        &zip_host(None),
        ZIP_VARS,
        &format!(
            "{ZIP_OPEN} E := Z.CreateEntry('a.txt'); S := E.Open(); B.Data.CreateOutStream(O); CopyStream(O, S); exit('');"
        ),
        ": Text",
    );
    assert!(
        unsupported(&r).contains("pinned only for the temporary stream"),
        "{}",
        unsupported(&r)
    );
}

/// corpus:"LT Y44 Zip Create Mode" Zip_EntriesInCreateMode `stack_list_create`: an error the DotNet collection of a `foreach` raises is
/// reported at the line of the first statement of the body.
#[test]
fn an_error_in_a_dotnet_foreach_header_names_the_line_of_the_body() {
    let r = run(
        &zip_host(Some((
            "Entries",
            "System.NotSupportedException",
            "Cannot access entries in Create mode.",
        ))),
        ZIP_VARS,
        &format!("{ZIP_OPEN}\nasserterror foreach E in Z.Entries() do\nM := M;\nexit(GetLastErrorCallStack());"),
        ": Text",
    );
    // ZIP_OPEN takes two lines: the foreach is line 3 of the routine, its body line 4.
    let stack = text(r);
    assert!(stack.starts_with("\"C\"(CodeUnit 50100).F line 4"), "{stack}");
}

// NavTenantSettingsHelper.GetPlatformVersion() is the platform file version: a System.Version whose ToString equals
// "Application System Constants".PlatformFileVersion() (Base Application codeunit 9015) on 27.5, 28.5 and 29.0 (corpus
// master corpus:"LT Y35 Platform Version" C304_GetPlatformVersion). The
// runtime asks codeunit 9015 for the text and builds the System.Version with System.Version.Parse on the host.
#[test]
fn get_platform_version_is_the_parsed_platform_file_version_of_codeunit_9015() {
    let host = Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a) if t.name == "System.Version" && m == "Parse" => {
            assert!(
                matches!(&a[0].value, DotNetValue::Str(s) if s == "29.0.55782.0"),
                "{a:?}"
            );
            reply(handle(7, "System.Version"))
        }
        Req::Invoke(DotNetTarget::Instance(7), m, _) if m == "ToString" => {
            reply(DotNetValue::Str("29.0.55782.0".into()))
        }
        other => panic!("unexpected request {other:?}"),
    });
    let src = format!(
        "{DOTNET}{TABLE}
dotnet {{ assembly(\"mscorlib\") {{ type(\"System.Version\"; \"ClrVersion\") {{ }} }} }}
codeunit 9015 \"Application System Constants\" {{ procedure PlatformFileVersion(): Text[80] begin exit('29.0.55782.0'); end; }}
codeunit 50100 C {{ procedure F(): Text var T: DotNet NavTenantSettingsHelper; V: DotNet ClrVersion; begin V := T.GetPlatformVersion(); exit(V.ToString()); end; }}"
    );
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), src)],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "F")
        .unwrap();
    let engine = Engine::with_dotnet(l.program, blocked, cfg(&host));
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    let r = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    assert!(
        matches!(&r, Ok(Value::Text(t)) if t.as_str() == "29.0.55782.0"),
        "{r:?}"
    );
}

// ---- [RunOnClient] ----------------------------------------------------------------------

/// `run` on an engine that runs as `bc` with the fake host `host`.
fn run_as_with(bc: &str, host: &Fake, vars: &str, body: &str, ret: &str) -> Ran {
    run_as_extra(bc, host, vars, body, ret, "")
}

/// `run_as_with` with `extra`, more procedures of the codeunit.
fn run_as_extra(bc: &str, host: &Fake, vars: &str, body: &str, ret: &str, extra: &str) -> Ran {
    run_compiled(bc, host, compile_extra(vars, body, ret, extra))
}

/// As `run_as_extra`, with `F` a `[Test]` method of a test codeunit.
fn run_as_test_extra(bc: &str, host: &Fake, vars: &str, body: &str, extra: &str) -> Ran {
    run_compiled(bc, host, compile_in("Subtype = Test; [Test] ", vars, body, "", extra))
}

fn run_compiled(
    bc: &str,
    host: &Fake,
    (program, blocked, oi, ri): (std::sync::Arc<al_ir::Program>, Vec<Vec<Option<String>>>, usize, usize),
) -> Ran {
    if let Some(Some(r)) = blocked.get(oi).and_then(|o| o.get(ri)) {
        return Ran {
            result: Err(Signal::unsupported(r.clone())),
            session: None,
        };
    }
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    let engine = Engine::with_config(program, blocked, Some(target), cfg(host));
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    Ran {
        result,
        session: Some(s),
    }
}

// A service-tier object assigned to a [RunOnClient] variable raises DotNetCreate, naming the object's assembly with the .NET
// runtime of the BC major: 8.0.0.0 on BC 27 and 28, 10.0.0.0 on BC 29 (corpus master 92fdde19,
// tests/al-language-onprem-dotnet/dotnet/runonclient/BgRunOnClient.al:393-452, Y16_RunOnClient_AssignBetweenClientAndServerVariables).
#[test]
fn a_service_tier_object_cannot_be_assigned_to_a_run_on_client_variable() {
    let host = Fake::new(|r| match r {
        Req::Construct(t, _) if t == "System.Text.StringBuilder" => reply(handle(7, "System.Text.StringBuilder")),
        Req::Invoke(_, m, _) if m == "Append" => reply(handle(7, "System.Text.StringBuilder")),
        other => panic!("unexpected request {other:?}"),
    });
    let vars = "Srv: DotNet StringBuilder; [RunOnClient] Cli: DotNet StringBuilder; Step: Text;";
    let body = "Step := 'construct'; Srv := Srv.StringBuilder(); Srv.Append('srv'); Step := 'assign'; Cli := Srv; Step := 'assigned';";
    for (bc, version) in [("27.5", "8.0.0.0"), ("28.5", "8.0.0.0"), ("29.0", "10.0.0.0")] {
        let r = run_as_with(bc, &host, vars, body, "");
        match r.result {
            Err(Signal::Error(e)) => {
                assert_eq!(e.code, "DotNetCreate", "{bc}");
                assert_eq!(
                    e.message,
                    format!(
                        "Cannot serialize an instance of the following .NET Framework object: assembly System.Private.CoreLib, \
                         Version={version}, Culture=neutral, PublicKeyToken=7cec85d7bea7798e, type System.Text.StringBuilder."
                    ),
                    "{bc}"
                );
            }
            other => panic!("{bc}: {other:?}"),
        }
    }
}

// A service-tier object of a type the probe did not use: its assembly name in the error is not pinned.
#[test]
fn another_service_tier_object_assigned_to_a_run_on_client_variable_is_refused() {
    let host = Fake::new(|r| match r {
        Req::Construct(t, _) if t == "System.IO.MemoryStream" => reply(handle(8, "System.IO.MemoryStream")),
        other => panic!("unexpected request {other:?}"),
    });
    let r = run(
        &host,
        "Srv: DotNet MsMemoryStream; [RunOnClient] Cli: DotNet MsMemoryStream;",
        "Srv := Srv.MemoryStream(); Cli := Srv;",
        "",
    );
    assert!(unsupported(&r).contains("RunOnClient"), "{}", unsupported(&r));
}

// corpus:"LT Y51 DotNet Builtin Args"/DotNetString_ErrorInfoCreate: a variable
// declared `DotNet String` into ErrorInfo.Create is the message (the `String` overload; gap G5-22).
#[test]
fn a_dotnet_string_into_error_info_create_is_the_message() {
    let host = Fake::new(|r| panic!("{r:?}"));
    let r = run(
        &host,
        "S: DotNet ClrString; I: ErrorInfo;",
        "S := 'LT dn message'; I := ErrorInfo.Create(S, true); exit(I.Message + '|' + Format(I.Collectible));",
        ": Text",
    );
    assert_eq!(text(r), "LT dn message|Yes");
}

// corpus:"LT Y51 DotNet Builtin Args"/DotNetMemoryStream_XmlDocumentReadFrom and DotNetMemoryStream_Null_XmlReadFrom: XmlDocument.ReadFrom reads
// the whole MemoryStream and leaves its Position at the end; a variable that holds no object is a Conversion error.
#[test]
fn a_memory_stream_into_xml_document_read_from_reads_it_whole() {
    let host = Fake::new(|r| match r {
        Req::Construct(..) => reply(handle(9, "System.IO.MemoryStream")),
        Req::Set(..) => reply(DotNetValue::Null),
        other => panic!("{other:?}"),
    });
    let r = run(
        &host,
        "M: DotNet MemoryStream; D: XmlDocument;",
        "M := M.MemoryStream(); exit(Format(XmlDocument.ReadFrom(M, D)));",
        ": Text",
    );
    assert_eq!(text(r), "No");
    let calls = host.calls();
    assert!(calls.contains(&Req::StreamRead(9)), "{calls:?}");
    assert!(
        calls.contains(&Req::Set(
            DotNetTarget::Instance(9),
            "Position".into(),
            DotNetValue::Int64(5)
        )),
        "{calls:?}"
    );
    let host = Fake::new(|r| panic!("{r:?}"));
    let r = run(
        &host,
        "M: DotNet MemoryStream; D: XmlDocument;",
        "XmlDocument.ReadFrom(M, D);",
        "",
    );
    match r.result {
        Err(Signal::Error(e)) => assert_eq!(e.code, "Conversion"),
        other => panic!("{other:?}"),
    }
}

// corpus:"LT Y51 DotNet Dict NoCap"/DnDictNoCap_TextKeys_ContainsAdd and DnDictNoCap_ObjectValues: a parameterless Dictionary`2 with Text
// keys compared exactly, Remove, TryGetValue into a var argument, and Values in insertion order.
#[test]
fn a_parameterless_dictionary_takes_text_keys() {
    let host = Fake::new(|r| panic!("{r:?}"));
    let r = run(
        &host,
        "D: DotNet GenDict; V: Text; T: Text; X: Variant;",
        "D := D.Dictionary(); D.Add('B', 'vb'); D.Add('Name', 'v1'); \
         T := Format(D.ContainsKey('Name')) + Format(D.ContainsKey('NAME')) + Format(D.Item('Name')); \
         T += Format(D.TryGetValue('Z', X)) + Format(D.Remove('Name')) + Format(D.Remove('Name')); \
         foreach V in D.Values do T += V; \
         exit(T);",
        ": Text",
    );
    assert_eq!(text(r), "YesNov1NoYesNovb");
}

// corpus:"LT Y51 Blob Stream Position": Position follows what AL read, a Position set reads back and does not move AL, and the stream assigned
// back to the InStream reads it from its start.
#[test]
fn a_position_set_on_a_stream_over_an_instream_and_the_stream_assigned_back() {
    let host = no_host();
    let r = run(
        &host,
        &format!("{STREAM_VARS} C: Char; T2: Text;"),
        "B.Data.CreateOutStream(O); O.WriteText('abcdef'); B.Data.CreateInStream(I); S := I; \
         I.Read(C); I.Read(C); T := Format(S.Position) + '|'; S.Position := -1; T += Format(S.Position) + '|'; \
         I.ReadText(T2); T += T2 + '|'; I := S; I.ReadText(T2); exit(T + T2);",
        ": Text",
    );
    let _ = host;
    assert_eq!(text(r), "2|-1|cdef|abcdef");
}

// Y51BlobStreamPosition.al:224-254 (BlobStream_Position_AfterWrites, writer Y57): before any .NET read or write, Position and
// Length of a stream over an OutStream follow every AL write.
#[test]
fn position_and_length_follow_al_writes_before_any_dotnet_write() {
    let host = no_host();
    let r = run(
        &host,
        &format!("{STREAM_VARS} By: Byte; N: Integer;"),
        "B.Data.CreateOutStream(O); S := O; T := Format(S.Position) + '|' + Format(S.Length) + ';'; \
         O.WriteText('abc'); T += Format(S.Position) + '|' + Format(S.Length) + ';'; By := 139; O.Write(By); \
         T += Format(S.Position) + '|' + Format(S.Length) + ';'; N := 1; O.Write(N); \
         T += Format(S.Position) + '|' + Format(S.Length) + ';'; O.WriteText('x', 1); \
         exit(T + Format(S.Position) + '|' + Format(S.Length));",
        ": Text",
    );
    assert_eq!(text(r), "0|0;3|3;4|4;8|8;9|9");
}

// Y51BlobStreamPosition.al:256-291 (BlobStream_Position_AfterReads): Position follows the AL reads, Read(Text, 2) answers 2;
// a Position set after the end reads back as set, EOS stays Yes, and the next ReadText reads nothing and leaves Position at the end.
#[test]
fn position_follows_al_reads_and_a_set_after_the_end_does_not_restart() {
    let host = no_host();
    let r = run(
        &host,
        &format!("{STREAM_VARS} By: Byte; N: Integer; T2: Text;"),
        "B.Data.CreateOutStream(O); O.WriteText('abcdefghij'); B.Data.CreateInStream(I); S := I; I.Read(By); \
         T := Format(S.Position) + ';'; N := I.ReadText(T2, 3); T += Format(S.Position) + '|' + T2 + '|' + Format(N) + ';'; \
         N := I.Read(T2, 2); T += Format(S.Position) + '|' + T2 + '|' + Format(N) + ';'; \
         N := I.ReadText(T2); T += Format(S.Position) + '|' + T2 + '|' + Format(N) + '|' + Format(I.EOS()) + ';'; \
         S.Position := 2; T += Format(S.Position) + '|' + Format(I.EOS()) + ';'; \
         N := I.ReadText(T2); exit(T + Format(S.Position) + '|' + T2 + '|' + Format(N));",
        ": Text",
    );
    assert_eq!(text(r), "1;4|bcd|3;6|ef|2;10|ghij|4|Yes;2|Yes;10||0");
}

// GetDotNetType of an unassigned Dictionary`2 is System.Type.GetType of its name, pinned (no assumption hit)
// (corpus:"N4 GetDotNetType Generic"/N4_GetDotNetType_UnassignedOpenGenerics); an unassigned Queue`1 keeps main's refusal. (An unassigned List`1 was the refused
// neighbor here until corpus PR 1365, corpus:"N4 GetDotNetType Generic"/N4_GetDotNetType_UnassignedOpenGenerics, measured it as its open definition.)
#[test]
fn get_dotnet_type_of_an_unassigned_dictionary_is_its_definition_and_of_a_queue_refused() {
    let host = Fake::new(|r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a) if t.name == "System.Type" && m == "GetType" => {
            assert!(
                matches!(&a[0].value, DotNetValue::Str(s) if s == "System.Collections.Generic.Dictionary`2"),
                "{a:?}"
            );
            reply(handle(7, "System.RuntimeType"))
        }
        other => panic!("unexpected request {other:?}"),
    });
    al_builtins::assumptions::take_hits();
    let r = run(
        &host,
        "D: DotNet GenDict; T: DotNet ClrType;",
        "T := GetDotNetType(D); exit('ok');",
        ": Text",
    );
    let hits = al_builtins::assumptions::take_hits();
    assert_eq!(text(r), "ok");
    assert!(hits.is_empty(), "{hits:?}");
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let r = run(
        &host,
        "Q: DotNet GenQueue; T: DotNet ClrType;",
        "T := GetDotNetType(Q); exit('ok');",
        ": Text",
    );
    assert!(unsupported(&r).contains("Queue`1"), "{}", unsupported(&r));
}

// ---- .NET exceptions as AL errors (al-runner issue 7924; corpus PR 1365, corpus:"DnExc Outcome") ----------------------

/// A host whose `Uri` constructor gives object 3, and whose other requests throw `class` with `message`, the binding `bound`.
fn throwing(class: &'static str, message: &'static str, bound: &'static str, folded: bool) -> Fake {
    Fake::new(move |r| match r {
        Req::Construct(t, a) if t == "System.Uri" && a.len() == 1 => reply(handle(3, "System.Uri")),
        _ => Err(DotNetFailure::Exception(DotNetException {
            clr_type: class.into(),
            message: message.into(),
            bound: bound.into(),
            folded,
            ..Default::default()
        })),
    })
}

const URI_NULL: &str = "Value cannot be null. (Parameter 'uri')";

fn hits() -> Vec<al_builtins::assumptions::Assumption> {
    al_builtins::assumptions::take_hits()
}

// An instance method that throws ArgumentNullException: asserterror catches it, the text and code are the measured rule's, and
// GetLastErrorObject is a NavNCLDotNetInvokeException over the .NET exception (corpus:"DnExc Outcome"/DnExc_AssertError_LastError_Uri).
#[test]
fn a_measured_dotnet_exception_is_an_al_error_with_the_measured_text_code_and_object() {
    let host = throwing("System.ArgumentNullException", URI_NULL, "method", false);
    hits();
    let r = run(
        &host,
        "Base: DotNet Uri; Other: DotNet Uri; Exc: DotNet ClrObject; Inner: DotNet ClrObject; T: DotNet ClrType; Txt: Text;",
        "Base := Base.Uri('https://example.com/a/'); asserterror if Base.IsBaseOf(Other) then; \
         Txt := GetLastErrorText() + '#' + GetLastErrorCode(); Exc := GetLastErrorObject(); T := Exc.GetType(); \
         Txt += '#' + T.FullName + '#' + Format(Exc.Message = GetLastErrorText()); Inner := Exc.InnerException; T := Inner.GetType(); \
         exit(Txt + '#' + T.FullName + '#' + Inner.Message);",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Uri.IsBaseOf failed with this message: Value cannot be null. (Parameter 'uri')#DotNetInvoke:ArgumentNull\
         #Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDotNetInvokeException#Yes#System.ArgumentNullException\
         #Value cannot be null. (Parameter 'uri')"
    );
    assert!(hits().is_empty(), "the measured calls run without an assumption");
}

// A static method, a property get and a constructor (corpus:"DnExc Outcome"/DnExc_PlainCall_CodeunitRun_UriConvert, corpus:"DnExc Outcome"/DnExc_PlainCall_CodeunitRun_GetterCtor, corpus:"DnExc Outcome"/DnExc_AssertError_TextNotRead): a constructor names the type only, and the
// whole .NET message is kept, its second line too.
#[test]
fn a_static_method_a_property_get_and_a_constructor_raise_the_measured_texts() {
    let host = throwing(
        "System.FormatException",
        "The input string 'abc' was not in a correct format.",
        "method",
        false,
    );
    let r = run(
        &host,
        "C: DotNet Convert; N: Integer;",
        "asserterror N := C.ToInt32('abc'); exit(GetLastErrorText() + '#' + GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Convert.ToInt32 failed with this message: The input string 'abc' was not in a correct format.#DotNetInvoke:Format"
    );
    let host = throwing(
        "System.InvalidOperationException",
        "This operation is not supported for a relative URI.",
        "property",
        false,
    );
    let r = run(
        &host,
        "U: DotNet Uri; P: Text;",
        "U := U.Uri('a'); asserterror P := U.AbsolutePath; exit(GetLastErrorText() + '#' + GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Uri.AbsolutePath failed with this message: This operation is not supported for a relative URI.#DotNetInvoke:InvalidOperation"
    );
    let host = throwing(
        "System.ArgumentOutOfRangeException",
        "capacity ('-1') must be a non-negative value. (Parameter 'capacity')\nActual value was -1.",
        "constructor",
        false,
    );
    let r = run(
        &host,
        "B: DotNet StringBuilder;",
        "asserterror B := B.StringBuilder(-1); exit(GetLastErrorText() + '#' + GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Text.StringBuilder failed with this message: capacity ('-1') must be a non-negative value. \
         (Parameter 'capacity')\nActual value was -1.#DotNetInvoke:ArgumentOutOfRange"
    );
}

// The inner exception's Message of a message with more than one line is measured only for the StringBuilder constructor
// (corpus:"DnExc Outcome"/DnExc_AssertError_LastError_Ctor, the probe reads its first line, corpus:"DnExc Outcome"/DescribeLastError). The same multi-line message from another measured
// call refuses its inner Message; the error text itself is kept.
#[test]
fn a_multi_line_inner_message_runs_only_for_the_measured_constructor() {
    const CTOR_MSG: &str = "capacity ('-1') must be a non-negative value. (Parameter 'capacity')\nActual value was -1.";
    let host = throwing("System.ArgumentOutOfRangeException", CTOR_MSG, "constructor", false);
    let r = run(
        &host,
        "B: DotNet StringBuilder; Exc: DotNet ClrObject; Inner: DotNet ClrObject;",
        "asserterror B := B.StringBuilder(-1); Exc := GetLastErrorObject(); Inner := Exc.InnerException; exit(Inner.Message);",
        ": Text",
    );
    assert_eq!(text(r), CTOR_MSG);
    let host = throwing(
        "System.FormatException",
        "The input string 'abc' was not in a correct format.\nSecond line.",
        "method",
        false,
    );
    let r = run(
        &host,
        "C: DotNet Convert; N: Integer; Exc: DotNet ClrObject; Inner: DotNet ClrObject;",
        "asserterror N := C.ToInt32('abc'); Exc := GetLastErrorObject(); Inner := Exc.InnerException; exit(Inner.Message);",
        ": Text",
    );
    assert!(unsupported(&r).contains("more than one line"), "{}", unsupported(&r));
}

// System.ArgumentException of the X509Certificate2 constructor is an AL error a TryFunction catches (System Application's
// TryInitializeCertificate answers false, corpus:"LT Y58 Azure Key Vault"/KeyVault_Certificates); its text and code are not pinned, so a read of them, or of
// its object, refuses. No assumption: the oracle case pins it.
#[test]
fn argument_exception_of_the_certificate_constructor_is_an_error_whose_text_is_refused() {
    let host = throwing(
        "System.ArgumentException",
        "The value is not valid.",
        "constructor",
        false,
    );
    hits();
    let r = run(
        &host,
        "X: DotNet X509Certificate2;",
        "asserterror X := X.X509Certificate2('cert-value'); exit('caught');",
        ": Text",
    );
    assert_eq!(text(r), "caught");
    assert!(hits().is_empty(), "the oracle case pins it");
    for read in [
        "GetLastErrorText()",
        "GetLastErrorCode()",
        "Format(IsNull(GetLastErrorObject()))",
    ] {
        let r = run(
            &host,
            "X: DotNet X509Certificate2;",
            &format!("asserterror X := X.X509Certificate2('cert-value'); exit({read});"),
            ": Text",
        );
        assert!(unsupported(&r).contains("not pinned"), "{read}: {}", unsupported(&r));
    }
    // A plain call ends the routine on the error, as on BC.
    let r = run(
        &host,
        "X: DotNet X509Certificate2;",
        "X := X.X509Certificate2('cert-value');",
        "",
    );
    assert!(matches!(r.result, Err(Signal::Error(_))), "{:?}", r.result);
}

// RegexParseException of the Regex constructor: BC's text and code, caught by asserterror, and a plain call fails with it
// (assumption dotnet-regex-parse-exception).
#[test]
fn regex_parse_exception_of_the_regex_constructor_is_an_al_error_with_bc_text() {
    let host = throwing(
        "System.Text.RegularExpressions.RegexParseException",
        "Invalid pattern '[invalid(' at offset 9. Unterminated [] set.",
        "constructor",
        false,
    );
    hits();
    let r = run(
        &host,
        "R: DotNet Regex;",
        "asserterror R := R.Regex('[invalid('); exit(GetLastErrorText() + '|' + GetLastErrorCode());",
        ": Text",
    );
    assert_eq!(
        text(r),
        "A call to System.Text.RegularExpressions.Regex failed with this message: Invalid pattern '[invalid(' at offset 9. Unterminated [] set.|DotNetInvoke:RegexParse"
    );
    assert_eq!(
        hits(),
        vec![al_builtins::assumptions::Assumption::DotNetRegexParseException]
    );
    let r = run(&host, "R: DotNet Regex;", "R := R.Regex('[invalid(');", "");
    assert!(matches!(r.result, Err(Signal::Error(_))), "{:?}", r.result);
    // Only the one- and three-argument constructors are measured; a two-argument one keeps main's refusal.
    let r = run(&host, "R: DotNet Regex;", "R := R.Regex('[invalid(', 1);", "");
    assert!(matches!(r.result, Err(Signal::Unsupported(_))), "{:?}", r.result);
}

// Outside the measured calls nothing is shown as an AL error: ArgumentException of another constructor or of a method, a measured
// class thrown by another member, by a measured member with another class, by a member written in another letter case, or with an
// inner exception. Each keeps main's refusal.
#[test]
fn a_dotnet_exception_outside_the_measured_calls_keeps_the_refusal() {
    let cases: [(&str, &str, bool, &str); 6] = [
        (
            "System.ArgumentException",
            "constructor",
            false,
            "asserterror B := B.StringBuilder(-1);",
        ),
        (
            "System.ArgumentException",
            "method",
            false,
            "asserterror N := C.ToInt32('abc');",
        ),
        (
            "System.FormatException",
            "method",
            false,
            "asserterror L := C.ToInt64('abc');",
        ),
        (
            "System.FormatException",
            "method",
            false,
            "U := U.Uri('a'); asserterror if U.IsBaseOf(Other) then;",
        ),
        (
            "System.FormatException",
            "method",
            true,
            "asserterror N := C.toint32('abc');",
        ),
        (
            "System.ArgumentNullException",
            "constructor",
            false,
            "asserterror B := B.StringBuilder(-1);",
        ),
    ];
    for (class, bound, folded, body) in cases {
        let host = throwing(class, "bad", bound, folded);
        let r = run(
            &host,
            "C: DotNet Convert; N: Integer; L: BigInteger; U: DotNet Uri; Other: DotNet Uri; B: DotNet StringBuilder;",
            &format!("{body} exit('caught');"),
            ": Text",
        );
        assert!(
            unsupported(&r).contains("raised the .NET exception"),
            "{class} {body}: {}",
            unsupported(&r)
        );
    }
    let host = Fake::new(|_| {
        Err(DotNetFailure::Exception(DotNetException {
            clr_type: "System.FormatException".into(),
            message: "outer".into(),
            inner: vec![("System.Exception".into(), "inner".into())],
            bound: "method".into(),
            ..Default::default()
        }))
    });
    let r = run(
        &host,
        "C: DotNet Convert; N: Integer;",
        "asserterror N := C.ToInt32('abc'); exit('caught');",
        ": Text",
    );
    assert!(
        unsupported(&r).contains("raised the .NET exception"),
        "{}",
        unsupported(&r)
    );
}

// Bindings the probe did not measure keep main's refusal: no binding named (an older sidecar, an indexer, a property reached
// through a call), a setter, and a property get named as a method.
#[test]
fn unmeasured_bindings_of_a_dotnet_exception_keep_the_refusal() {
    for (bound, body) in [
        ("", "N := C.ToInt32('abc');"),
        ("method", "U := U.Uri('a'); P := U.AbsolutePath;"),
        ("property", "N := C.ToInt32('abc');"),
        ("", "U := U.Uri('a'); U.Port := 1;"),
    ] {
        let host = throwing("System.FormatException", "bad", bound, false);
        let r = run(
            &host,
            "C: DotNet Convert; N: Integer; U: DotNet Uri; P: Text;",
            body,
            "",
        );
        assert!(
            unsupported(&r).contains("raised the .NET exception"),
            "{bound} {body}: {}",
            unsupported(&r)
        );
    }
}

// A class no oracle case or probe shows as an AL error keeps main's refusal: OverflowException of Convert.ToInt32 (not measured).
#[test]
fn an_exception_class_without_evidence_keeps_the_refusal() {
    let host = throwing(
        "System.OverflowException",
        "Value was either too large or too small for an Int32.",
        "method",
        false,
    );
    let r = run(
        &host,
        "C: DotNet Convert; N: Integer;",
        "asserterror N := C.ToInt32('99999999999'); exit('caught');",
        ": Text",
    );
    assert!(
        unsupported(&r).contains("raised the .NET exception System.OverflowException"),
        "{}",
        unsupported(&r)
    );
}

// A failed call that sent an InStream or an OutStream keeps main's refusal: .NET may have read or written the stream before it
// threw, and the reply of a failed call does not carry that (the measured calls send no stream, corpus:"DnExc Raiser"/Raise,
// corpus:"DnExc Raiser"/Raise). A member with a by-reference parameter is the sidecar's to leave unbound (dotnet_sidecar.rs).
#[test]
fn a_failed_call_with_a_stream_argument_keeps_the_refusal() {
    let host = throwing("System.FormatException", "bad", "method", false);
    for body in [
        "B.Data.CreateOutStream(O); O.WriteText('abc'); B.Data.CreateInStream(I); asserterror C.ReadSome(I); exit('caught');",
        "B.Data.CreateOutStream(O); asserterror C.WriteSome(O); exit('caught');",
    ] {
        let r = run(
            &host,
            "C: DotNet Convert; B: Record \"ALT Blob\"; O: OutStream; I: InStream;",
            body,
            ": Text",
        );
        assert!(
            unsupported(&r).contains("raised the .NET exception System.FormatException"),
            "{body}: {}",
            unsupported(&r)
        );
    }
}

// ---- GetDotNetType of an open generic (al-runner issue 7833; corpus:"N4 GetDotNetType Generic") ----------------------

/// A host that answers `System.Type.GetType(name)` with a type object and records the names asked.
fn type_host(asked: Arc<Mutex<Vec<String>>>) -> Fake {
    Fake::new(move |r| match r {
        Req::Invoke(DotNetTarget::Static(t), m, a) if t.name == "System.Type" && m == "GetType" => {
            if let DotNetValue::Str(s) = &a[0].value {
                asked.lock().unwrap().push(s.clone());
            }
            reply(handle(7, "System.RuntimeType"))
        }
        other => panic!("unexpected request {other:?}"),
    })
}

// An unassigned List`1 or KeyValuePair`2, and a Dictionary`2 its own constructor made, give the open generic type definition
// (N4GetDotNetTypeGeneric.al:119-134, :164-172), with no assumption hit; an unassigned Queue`1 stays refused (not measured).
#[test]
fn get_dotnet_type_of_the_measured_open_generics_is_their_definition() {
    let asked = Arc::new(Mutex::new(Vec::new()));
    let host = type_host(asked.clone());
    for (vars, body) in [
        (
            "L: DotNet GenList; T: DotNet ClrType;",
            "T := GetDotNetType(L); exit('ok');",
        ),
        (
            "K: DotNet GenKvp; T: DotNet ClrType;",
            "T := GetDotNetType(K); exit('ok');",
        ),
        (
            "D: DotNet GenDict; T: DotNet ClrType;",
            "D := D.Dictionary(); T := GetDotNetType(D); exit('ok');",
        ),
    ] {
        hits();
        assert_eq!(text(run(&host, vars, body, ": Text")), "ok", "{vars}");
        let hits = hits();
        assert!(hits.is_empty(), "{vars}: {hits:?}");
    }
    assert_eq!(
        *asked.lock().unwrap(),
        [
            "System.Collections.Generic.List`1",
            "System.Collections.Generic.KeyValuePair`2",
            "System.Collections.Generic.Dictionary`2"
        ]
    );
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    let r = run(
        &host,
        "Q: DotNet GenQueue; T: DotNet ClrType;",
        "T := GetDotNetType(Q); exit('ok');",
        ": Text",
    );
    assert!(unsupported(&r).contains("Queue`1"), "{}", unsupported(&r));
}

// The pin makes the dictionary with the parameterless constructor in the variable it reads, and adds nothing
// (corpus:"N4 GetDotNetType Generic"/TryAssignedDictionary). A dictionary copied from another variable, one made with a capacity and one that holds
// entries are not measured: GetDotNetType refuses.
#[test]
fn get_dotnet_type_of_a_dictionary_outside_the_pin_is_refused() {
    let host = Fake::new(|r| panic!("unexpected request {r:?}"));
    for (vars, body) in [
        (
            "D: DotNet GenDict; E: DotNet GenDict; T: DotNet ClrType;",
            "D := D.Dictionary(); E := D; T := GetDotNetType(E); exit('ok');",
        ),
        (
            "D: DotNet GenDict; T: DotNet ClrType;",
            "D := D.Dictionary(3); T := GetDotNetType(D); exit('ok');",
        ),
        (
            "D: DotNet GenDict; T: DotNet ClrType;",
            "D := D.Dictionary(); D.Add(1, 'a'); T := GetDotNetType(D); exit('ok');",
        ),
    ] {
        let r = run(&host, vars, body, ": Text");
        assert!(unsupported(&r).contains("Dictionary`2"), "{body}: {}", unsupported(&r));
    }
}

// ---- [WithEvents] Timer, no trigger or an Elapsed trigger (al-runner issue 7832; pinned corpus:"N4 WE With Disposed") ------------

/// Runs `routine` of `object` in `src` (after the shared DotNet declarations) on `host`.
fn run_src(host: &Fake, src: &str, object: &str, routine: &str) -> Ran {
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), format!("{DOTNET}{src}"))],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == object).unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .unwrap();
    if let Some(Some(r)) = blocked.get(oi).and_then(|o| o.get(ri)) {
        return Ran {
            result: Err(Signal::unsupported(r.clone())),
            session: None,
        };
    }
    let mut s = Session::new(Engine::with_dotnet(l.program, blocked, cfg(host)));
    let inst = s.instance(oi);
    let result = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    Ran {
        result,
        session: Some(s),
    }
}

/// A host for a System.Timers.Timer: each constructor gives a new object, Interval reads back what was set, Enabled is No.
fn timer_host() -> Fake {
    let interval = Arc::new(Mutex::new(String::from("100")));
    let next = Arc::new(Mutex::new(20u64));
    Fake::new(move |r| match r {
        Req::Construct(t, a) if t == "System.Timers.Timer" && a.is_empty() => {
            let mut n = next.lock().unwrap();
            *n += 1;
            reply(handle(*n, "System.Timers.Timer"))
        }
        Req::Set(_, m, DotNetValue::Int32(v)) if m == "Interval" => {
            *interval.lock().unwrap() = v.to_string();
            reply(DotNetValue::Null)
        }
        Req::Get(_, m) if m == "Interval" => reply(DotNetValue::Decimal(interval.lock().unwrap().clone())),
        Req::Get(_, m) if m == "Enabled" => reply(DotNetValue::Bool(false)),
        other => panic!("unexpected request {other:?}"),
    })
}

const TIMER_USES: &str = "procedure F(): Text var S: Text; begin S := Format(IsNull(Tm)); Tm := Tm.Timer(); Tm.Interval := 1000; \
    S += '|' + Format(IsNull(Tm)) + '|' + Format(Tm.Interval) + '|' + Format(Tm.Enabled); Tm := Tm.Timer(); Tm.Interval := 2000; \
    S += '|' + Format(Tm.Interval); Clear(Tm); exit(S + '|' + Format(IsNull(Tm)) + '|' + Format(N)); end;";

const ELAPSED: &str = "trigger Tm::Elapsed(sender: Variant; e: DotNet ClrObject) begin N += 1; end;";

// The uses the probe made run on a codeunit, a page, a table and a report, and the Elapsed trigger never runs
// (corpus:"N4 WE With Disposed"/N4_WithEvents_ElapsedOnly_Helper, corpus:"N4 WE With Disposed"/N4_WithEvents_Page_OnOpenPage, corpus:"N4 WE With Disposed"/N4_WithEvents_Table_Procedure, corpus:"N4 WE With Disposed"/N4_WithEvents_Report_OnPreReport); on a codeunit with no trigger for the Timer they run too
// (corpus:"N4 WE With Disposed"/N4_WithEvents_NoTrigger_Helper). The file is pinned: no assumption.
#[test]
fn a_with_events_timer_with_an_elapsed_trigger_runs_its_measured_uses() {
    let src = format!("codeunit 50100 W {{ var [WithEvents] Tm: DotNet Timer; N: Integer; {TIMER_USES} }}");
    hits();
    let r = run_src(&timer_host(), &src, "W", "F");
    assert_eq!(text(r), "Yes|No|1,000|No|2,000|Yes|0", "no trigger");
    assert!(hits().is_empty(), "no trigger");
    for (kind, head) in [
        ("codeunit", "codeunit 50100 W"),
        ("page", "page 50100 W"),
        (
            "table",
            "table 50100 W { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } }",
        ),
        ("report", "report 50100 W"),
    ] {
        let open = if kind == "table" { "" } else { " {" };
        let src = format!("{head}{open} var [WithEvents] Tm: DotNet Timer; N: Integer; {ELAPSED} {TIMER_USES} }}");
        hits();
        let r = run_src(&timer_host(), &src, "W", "F");
        assert_eq!(text(r), "Yes|No|1,000|No|2,000|Yes|0", "{kind}");
        assert!(hits().is_empty(), "{kind}");
    }
}

// The report of the probe runs: ProcessingOnly, no request page, OnPreReport assigns the Timer, OnAfterGetRecord of a one-row
// data item reads it; Run completes, GetShown of the variable after Run is empty and the Elapsed trigger never runs
// (corpus:report:"N4 WE Report"/OnPreReport, corpus:report:"N4 WE Report"/GetShown, corpus:report:"N4 WE Report"/Timer, corpus:"N4 WE With Disposed"/N4_WithEvents_Report_OnPreReport; the probe's data item is the Integer table, outside this test's workspace).
#[test]
fn a_report_with_a_with_events_timer_runs_as_the_probe_runs_it() {
    let src = format!(
        "{TABLE} report 50101 R {{ ProcessingOnly = true; UsageCategory = None; \
         dataset {{ dataitem(One; \"ALT Blob\") {{ \
         trigger OnAfterGetRecord() begin Shown += '|row:' + Format(Tm.Interval); end; }} }} \
         var [WithEvents] Tm: DotNet Timer; N: Integer; Shown: Text; \
         trigger OnPreReport() begin Shown := Format(IsNull(Tm)); Tm := Tm.Timer(); Tm.Interval := 3500; \
         Shown += '|' + Format(IsNull(Tm)) + '|' + Format(Tm.Interval) + '|' + Format(Tm.Enabled); end; \
         procedure GetShown(): Text begin exit(Shown + Format(N)); end; {ELAPSED} }} \
         codeunit 50100 W {{ procedure F(): Text var R: Report R; B: Record \"ALT Blob\"; begin B.Code := 'A'; B.Insert(); \
         R.UseRequestPage(false); R.Run(); exit(R.GetShown()); end; }}"
    );
    hits();
    let r = run_src(&timer_host(), &src, "W", "F");
    assert_eq!(text(r), "0");
    assert!(hits().is_empty());
}

// ClearAll nulls the WithEvents Timer, which the probe does not measure (it measures Clear): refused in the object that holds
// the Timer and in an extension of it, and in a codeunit whose WithEvents Timer has no trigger.
#[test]
fn clear_all_where_it_reaches_a_with_events_timer_is_refused() {
    let host = Fake::new(|r| match r {
        Req::Construct(..) => reply(handle(21, "System.Timers.Timer")),
        other => panic!("unexpected request {other:?}"),
    });
    let src = format!(
        "codeunit 50100 W {{ var [WithEvents] Tm: DotNet Timer; N: Integer; {ELAPSED} \
         procedure F(): Boolean begin Tm := Tm.Timer(); ClearAll(); exit(IsNull(Tm)); end; }}"
    );
    let r = run_src(&host, &src, "W", "F");
    assert!(unsupported(&r).contains("WithEvents"), "{}", unsupported(&r));
    let src = format!(
        "page 50100 P {{ var [WithEvents] Tm: DotNet Timer; N: Integer; {ELAPSED} }} \
         pageextension 50101 X extends P {{ procedure F() begin ClearAll(); end; }}"
    );
    let r = run_src(&host, &src, "X", "F");
    assert!(unsupported(&r).contains("WithEvents"), "{}", unsupported(&r));
    let src = "codeunit 50100 W { var [WithEvents] Tm: DotNet Timer; N: Integer; \
         procedure F(): Text begin N := 5; ClearAll(); exit(Format(N) + Format(IsNull(Tm))); end; }";
    let r = run_src(&host, src, "W", "F");
    assert!(unsupported(&r).contains("WithEvents"), "{}", unsupported(&r));
}

// Every other use, member, trigger set or type keeps the refusal.
#[test]
fn a_with_events_timer_outside_the_measured_uses_stays_refused() {
    let host = Fake::new(|r| match r {
        Req::Construct(..) => reply(handle(21, "System.Timers.Timer")),
        other => panic!("unexpected request {other:?}"),
    });
    for (decl, triggers, body) in [
        ("Tm: DotNet Timer", ELAPSED, "Tm := Tm.Timer(); Tm.Start();"),
        ("Tm: DotNet Timer", ELAPSED, "Tm := Tm.Timer(); Tm.Enabled := true;"),
        ("Tm: DotNet Timer", ELAPSED, "Tm := Tm.Timer(); Other := Tm;"),
        ("Tm: DotNet Timer", ELAPSED, "Tm := Tm.Timer(); Keep(Tm);"),
        ("Tm: DotNet Timer", ELAPSED, "Tm := Other;"),
        ("Tm: DotNet Timer", ELAPSED, "Tm := Tm.Timer(); Tm.Interval(5);"),
        (
            "Tm: DotNet Timer",
            "trigger Tm::Elapsed(sender: Variant; e: DotNet ClrObject) begin end; trigger Tm::Disposed(sender: Variant; e: DotNet ClrObject) begin end;",
            "Tm := Tm.Timer();",
        ),
        (
            "Tm: DotNet Timer",
            "trigger Tm::Disposed(sender: Variant; e: DotNet ClrObject) begin end;",
            "Tm := Tm.Timer();",
        ),
        ("Tm: DotNet StringBuilder", ELAPSED, "Tm := Tm.StringBuilder();"),
    ] {
        let src = format!(
            "codeunit 50100 W {{ var [WithEvents] {decl}; Other: DotNet Timer; N: Integer; {triggers} \
             procedure F() begin {body} end; procedure Keep(T: DotNet Timer) begin end; }}"
        );
        let r = run_src(&host, &src, "W", "F");
        assert!(
            unsupported(&r).contains("WithEvents"),
            "{decl} {body}: {}",
            unsupported(&r)
        );
    }
    // An xmlport is not measured.
    let src = format!(
        "xmlport 50100 W {{ schema {{ textelement(Root) {{ }} }} var [WithEvents] Tm: DotNet Timer; N: Integer; {ELAPSED} \
         procedure F(): Boolean begin exit(IsNull(Tm)); end; }}"
    );
    let r = run_src(&host, &src, "W", "F");
    assert!(unsupported(&r).contains("WithEvents"), "{}", unsupported(&r));
}

// ---- [WithEvents] AzureML variable, no trigger: the shape of Microsoft's test 139540 (al-runner issue 7832) -------------------

/// A host that takes no request: the AzureML types are server classes the DotNet policy refuses before a request.
fn azure_ml_shape_host() -> Fake {
    Fake::new(|r| panic!("unexpected request {r:?}"))
}

/// The uses codeunit 2001 "Azure ML Connector" makes of its WithEvents variables (Base Application
/// System/AI/AzureMLConnector.Codeunit.al:17-22, :42-61), which Microsoft's test 139540 reaches: IsNull, the assignment from
/// the variable's own constructor with and without arguments, a method call, and the variable as the argument of a method call
/// of another such variable; then the neighbors that stay refused.
const AZURE_ML_SHAPE: &str = "dotnet { assembly(\"Microsoft.Dynamics.Nav.AzureMLWrapper\") { \
    type(\"Microsoft.Dynamics.Nav.AzureMLWrapper.AzureMLRequest\"; AzureMLRequest) { } \
    type(\"Microsoft.Dynamics.Nav.AzureMLWrapper.AzureMLInputBuilder\"; AzureMLInputBuilder) { } } } \
    codeunit 50100 W { var [WithEvents] Req: DotNet AzureMLRequest; [WithEvents] Inp: DotNet AzureMLInputBuilder; \
    Other: DotNet AzureMLRequest; \
    procedure IsInit(): Boolean begin exit(not IsNull(Req) and not IsNull(Inp)); end; \
    procedure Init(): Integer begin Req := Req.AzureMLRequest('k', 'u', 0); Inp := Inp.AzureMLInputBuilder(); \
      Req.SetInput('input1', Inp); exit(Req.GetOutputLength('Output1')); end; \
    procedure Cleared() begin Clear(Req); end; \
    procedure Copied() begin Other := Req; end; \
    procedure FromOther() begin Req := Other; end; \
    procedure Passed() begin Keep(Req); end; \
    procedure ArgOfPlain() begin Other.SetInput('input1', Inp); end; \
    procedure PropRead(): Integer begin exit(Req.Timeout); end; \
    procedure All() begin ClearAll(); end; \
    procedure NotCtor() begin Req := Req.SetInput('input1', Inp); end; \
    procedure Keep(X: DotNet AzureMLRequest) begin end; }";

// An AzureML WithEvents variable in a codeunit that declares no trigger for it: the uses codeunit 2001 makes run as a plain
// DotNet variable's, a flagged pass (assumption with-events-no-trigger-azure-ml-shape; no probe measures it, Microsoft's 139540
// passes on real BC through these uses). Every other use, a trigger for the variable, another object type and another DotNet
// type keep the refusal.
#[test]
fn an_azure_ml_with_events_variable_runs_flagged_in_the_shape_of_codeunit_2001() {
    let ids = || hits().iter().map(|a| a.info().id).collect::<Vec<_>>();
    let host = azure_ml_shape_host();
    hits();
    let r = run_src(&host, AZURE_ML_SHAPE, "W", "IsInit");
    assert!(matches!(r.result, Ok(Value::Boolean(false))), "{:?}", r.result);
    assert_eq!(ids(), ["with-events-no-trigger-azure-ml-shape"]);
    // The constructor lowers as a plain DotNet variable's; the DotNet policy then refuses the AzureML server class, as for any
    // variable of it.
    let r = run_src(&host, AZURE_ML_SHAPE, "W", "Init");
    assert!(unsupported(&r).contains("refused by policy"), "{}", unsupported(&r));
    for routine in [
        "Cleared",
        "Copied",
        "FromOther",
        "Passed",
        "ArgOfPlain",
        "PropRead",
        "All",
        "NotCtor",
    ] {
        let r = run_src(&host, AZURE_ML_SHAPE, "W", routine);
        assert!(unsupported(&r).contains("WithEvents"), "{routine}: {}", unsupported(&r));
    }
    let with_trigger = AZURE_ML_SHAPE.replace(
        "Other: DotNet AzureMLRequest;",
        "Other: DotNet AzureMLRequest; trigger Req::Disposed(sender: Variant; e: DotNet ClrObject) begin end;",
    );
    let r = run_src(&host, &with_trigger, "W", "IsInit");
    assert!(unsupported(&r).contains("WithEvents"), "{}", unsupported(&r));
    let page = AZURE_ML_SHAPE.replace("codeunit 50100 W {", "page 50100 W {");
    let r = run_src(&host, &page, "W", "IsInit");
    assert!(unsupported(&r).contains("WithEvents"), "page: {}", unsupported(&r));
    let other_type = "codeunit 50100 W { var [WithEvents] Sb: DotNet StringBuilder; \
        procedure IsInit(): Boolean begin exit(IsNull(Sb)); end; }";
    let r = run_src(&host, other_type, "W", "IsInit");
    assert!(
        unsupported(&r).contains("WithEvents"),
        "StringBuilder: {}",
        unsupported(&r)
    );
}

/// Every member of `server_classes::ANSWERS_ONLY` is a registry member that is called (not a constructor or a property
/// write) that writes no argument back.
#[test]
fn the_members_that_only_answer_are_registered_calls() {
    use al_vm::dotnet::server_classes::{ANSWERS_ONLY, answers_only};
    let reg = Registry::builtin();
    for (clr, member) in ANSWERS_ONLY {
        // The UserInfo members are served only on the null UserInfo, where they raise (`not_created.rs`; the
        // null-UserInfo tests here run them): the class is not registered.
        if *clr == al_builtins::dotnet_sigs::USER_INFO {
            continue;
        }
        let t = reg.get(clr).unwrap_or_else(|| panic!("{clr} is not registered"));
        // A constructor is listed by the class's short name (`constructor_answers_only`).
        let kind = if clr.rsplit('.').next() == Some(*member) {
            MemberKind::Construct
        } else {
            MemberKind::Call
        };
        let m = t
            .member(member, kind)
            .unwrap_or_else(|| panic!("{clr}.{member} is not a {kind:?}"));
        assert_eq!(m.kind, kind, "{clr}.{member}");
        assert!(m.call_ref.is_none(), "{clr}.{member} writes an argument back");
        assert!(
            answers_only(&clr.to_lowercase(), &member.to_uppercase()),
            "{clr}.{member}"
        );
    }
    let helper = al_builtins::dotnet_sigs::TENANT_SETTINGS_HELPER;
    assert!(!answers_only(helper, "IsProduction"));
    assert!(!answers_only(helper, "SetTestTenantEnvironmentType"));
}

/// The wire values of the arguments of the first request of `member`.
fn args_of(host: &Fake, member: &str) -> Vec<DotNetValue> {
    host.calls()
        .iter()
        .find_map(|c| match c {
            Req::Invoke(_, m, a) if m == member => Some(a.iter().map(|a| a.value.clone()).collect()),
            _ => None,
        })
        .unwrap_or_default()
}

/// Issue 8587: `GetUtcOffset` gets an AL DateTime parameter as a UTC moment (kind Utc on the wire), on a Windows host and, for the
/// session clock's year, off Windows (assumption `zone-datetime-utc-instant`).
#[test]
fn an_al_datetime_parameter_reaches_a_zone_as_a_utc_moment() {
    let at = "CreateDateTime(DMY2Date(1, 6, 2024), 120000T)";
    for windows in [true, false] {
        let host = linux_zone_host();
        let r = run_extra(
            zone_cfg(&host, windows),
            "",
            &format!("exit(Off({at}));"),
            ": Text",
            OFFSET_OF_PARAM,
            |_| {},
        );
        assert!(r.result.is_ok(), "{windows}: {:?}", r.result);
        assert!(
            matches!(args_of(&host, "GetUtcOffset").as_slice(), [DotNetValue::DateTimeUtc(_)]),
            "{windows}: {:?}",
            host.calls()
        );
    }
}

/// Issue 8587, the shapes the assumption does not cover, on a Windows host where the policy lets every member through: a
/// DateTime a DotNet variable holds, a Date, and another member that reads a DateTime's kind are refused before the host.
#[test]
fn a_zone_refuses_a_datetime_of_unmeasured_kind_on_windows() {
    let at = "CreateDateTime(DMY2Date(1, 6, 2024), 120000T)";
    for (member, vars, body) in [
        (
            "GetUtcOffset",
            "Z: DotNet TimeZoneInfo; D: Duration; Dn: DotNet ClrDateTime;",
            format!("Dn := {at}; D := Z.GetUtcOffset(Dn); exit(Format(D));"),
        ),
        (
            "GetUtcOffset",
            ZONE_VARS,
            "D := Z.GetUtcOffset(DMY2Date(1, 6, 2024)); exit(Format(D));".to_string(),
        ),
        // Only BC on Linux measured it (corpus pull request 1582); no Windows run yet.
        (
            "IsDaylightSavingTime",
            ZONE_VARS,
            format!("exit(Format(Z.IsDaylightSavingTime({at})));"),
        ),
        (
            "IsAmbiguousTime",
            ZONE_VARS,
            format!("exit(Format(Z.IsAmbiguousTime({at})));"),
        ),
        (
            "ConvertTimeFromUtc",
            ZONE_VARS,
            format!("exit(Format(Z.ConvertTimeFromUtc({at}, Z)));"),
        ),
        (
            "GetUtcOffset",
            ZONE_VARS,
            format!("D := Z.GetUtcOffset(RoundDateTime({at}, 1000)); exit(Format(D));"),
        ),
        // The probe measured a parameter only: every other origin of an AL DateTime is refused.
        (
            "GetUtcOffset",
            ZONE_VARS,
            format!("D := Z.GetUtcOffset({at}); exit(Format(D));"),
        ),
        (
            "GetUtcOffset",
            "Z: DotNet TimeZoneInfo; D: Duration; At: DateTime;",
            format!("At := {at}; D := Z.GetUtcOffset(At); exit(Format(D));"),
        ),
        (
            "GetUtcOffset",
            ZONE_VARS,
            "D := Z.GetUtcOffset(CurrentDateTime); exit(Format(D));".to_string(),
        ),
    ] {
        let host = linux_zone_host();
        let r = run_with(zone_cfg(&host, true), vars, &format!("{HAWAII} {body}"), ": Text");
        let why = unsupported(&r);
        assert!(
            why.contains(&format!("System.TimeZoneInfo.{member}")) && why.contains("not measured"),
            "{body}: {why}"
        );
        assert!(!reached(&host, member), "{body}: {:?}", host.calls());
    }
}

/// Issue 9052: BC gives a DotNet DateTime assigned from an AL DateTime the kind Utc (corpus pull request 1582,
/// `kind_2023-01-15T12:00:00Z`); the runner does not track the kind, so the members that read it are refused before the host.
#[test]
fn a_dotnet_datetime_refuses_the_members_that_read_its_kind() {
    let at = "CreateDateTime(DMY2Date(1, 6, 2024), 120000T)";
    let vars = "Dn: DotNet ClrDateTime; T: Text;";
    for (member, body) in [
        ("Kind", "T := Format(Dn.Kind);"),
        ("ToString", "T := Dn.ToString('o');"),
        ("ToString", "T := Dn.ToString('O');"),
        ("ToString", "T := Dn.ToString('yyyy-MM-ddTHH:mm:ssK');"),
        ("ToString", "T := Dn.ToString('HH:mm zzz');"),
        ("ToBinary", "T := Format(Dn.ToBinary());"),
        // Before 1601 .NET raises (not measured): main's refusal is kept (`datetime_utc_zone_member`).
        (
            "ToFileTime",
            "Dn := CreateDateTime(DMY2Date(1, 1, 1600), 0T); T := Format(Dn.ToFileTime());",
        ),
        // The result of ToUniversalTime is served, its kind is not kept.
        ("Kind", "Dn := Dn.ToUniversalTime(); T := Format(Dn.Kind);"),
    ] {
        let host = linux_zone_host();
        let r = run_with(
            zone_cfg(&host, true),
            vars,
            &format!("Dn := {at}; {body} exit(T);"),
            ": Text",
        );
        let why = unsupported(&r);
        assert!(
            why.contains(&format!("System.DateTime.{member}")) && why.contains("kind"),
            "{body}: {why}"
        );
        assert!(!reached(&host, member), "{body}: {:?}", host.calls());
    }
}

/// Issues 9052 and 9092: `ToUniversalTime()`, `ToLocalTime()` and `ToFileTime()` give the same answer for every kind while the
/// service tier's zone is UTC (corpus pull request 1653, DotNetDateTimeKind.al: Origin_AlParam :367 touniversal, tolocal
/// `al=2023-01-15T12:00:00Z`, tofiletime `133182576000000000`); the runner answers them with no host call, flagged.
#[test]
fn a_dotnet_datetime_answers_the_utc_zone_conversions_without_the_host() {
    use al_builtins::assumptions::{Assumption, take_hits};
    let at = "CreateDateTime(DMY2Date(15, 1, 2023), 120000T)";
    let vars = "Dn: DotNet ClrDateTime; Al: DateTime; T: Text;";
    for (member, body, want) in [
        (
            "ToUniversalTime",
            "Dn := Dn.ToUniversalTime(); Al := Dn; T := Format(Al, 0, 9);",
            "2023-01-15T12:00:00Z",
        ),
        (
            "ToLocalTime",
            "Al := Dn.ToLocalTime(); T := Format(Al, 0, 9);",
            "2023-01-15T12:00:00Z",
        ),
        ("ToFileTime", "T := Format(Dn.ToFileTime());", "133182576000000000"),
    ] {
        let host = linux_zone_host();
        take_hits();
        let r = run_with(
            zone_cfg(&host, true),
            vars,
            &format!("Dn := {at}; {body} exit(T);"),
            ": Text",
        );
        assert_eq!(text(r), want, "{body}");
        assert_eq!(
            take_hits(),
            vec![Assumption::DotnetDatetimeUtcZoneConversions],
            "{body}"
        );
        assert!(!reached(&host, member), "{body}: {:?}", host.calls());
    }
}

/// Every member of `server_classes::CONSTANT_ANSWERS` is a registered call (al-runner issue 8954), apart from
/// `ANSWERS_ONLY`; only `TryGetStringTenantSetting` writes an argument back.
#[test]
fn the_constant_answers_are_registered_calls() {
    use al_vm::dotnet::server_classes::{ANSWERS_ONLY, CONSTANT_ANSWERS, answers_only, keeps_nothing};
    let reg = Registry::builtin();
    for (clr, member) in CONSTANT_ANSWERS {
        let t = reg.get(clr).unwrap_or_else(|| panic!("{clr} is not registered"));
        // A constructor is listed by the class's short name (`constructor_answers_only`).
        let kind = if clr.rsplit('.').next() == Some(*member) {
            MemberKind::Construct
        } else {
            MemberKind::Call
        };
        let m = t
            .member(member, kind)
            .unwrap_or_else(|| panic!("{clr}.{member} is not a {kind:?}"));
        assert_eq!(m.kind, kind, "{clr}.{member}");
        assert_eq!(
            m.call_ref.is_some(),
            *member == "TryGetStringTenantSetting",
            "{clr}.{member}"
        );
        assert!(!answers_only(clr, member), "{clr}.{member} is in ANSWERS_ONLY");
        assert!(
            keeps_nothing(&clr.to_lowercase(), &member.to_uppercase()),
            "{clr}.{member}"
        );
    }
    assert!(ANSWERS_ONLY.iter().all(|(c, m)| keeps_nothing(c, m)));
    let helper = al_builtins::dotnet_sigs::TENANT_SETTINGS_HELPER;
    assert!(!keeps_nothing(helper, "SetTestTenantEnvironmentType"));
}

// ---- A null DotNet passed where its declared type is a .NET value type (al-runner issue 8268; assumption
// dotnet-null-value-type-argument, corpus pull request 1623, dotnet-null-valuetype/N8268DotNetNullValueType.al) ----

/// [TryFunction] helpers that take the null as a by-value parameter, the place the probe measured most cells in
/// (N8268DotNetNullValueType.al:337-407).
const TRY_HELPERS: &str = "[TryFunction] local procedure TryToInt32(Bo: DotNet ClrBoolean) var Cv: DotNet Convert; T: Text; begin T := Format(Cv.ToInt32(Bo)); end; \
    [TryFunction] local procedure TrySbRemove(I: DotNet ClrInt32) var Sb: DotNet StringBuilder; begin Sb := Sb.StringBuilder('abcdef'); Sb.Remove(I, 2); end; \
    [TryFunction] local procedure TrySbCtor(I: DotNet ClrInt32) var Sb: DotNet StringBuilder; begin Sb := Sb.StringBuilder(I, 5); end; \
    [TryFunction] local procedure TryLocal() var B: DotNet ClrByte; Cv: DotNet Convert; T: Text; begin T := Cv.ToString(B, 2); end; \
    local procedure Plain(B: DotNet ClrByte) var Cv: DotNet Convert; T: Text; begin T := Cv.ToString(B, 2); end;";

/// The wire values of the arguments of the first request the host got for `member`.
fn sent_args(host: &Fake, member: &str) -> Vec<DotNetValue> {
    host.log()
        .into_iter()
        .find_map(|r| match r {
            Req::Invoke(_, m, a) if m == member => Some(a.into_iter().map(|a| a.value).collect()),
            _ => None,
        })
        .unwrap_or_else(|| panic!("no {member} request"))
}

// N8268DotNetNullValueType.al:167 (Convert.ToString(null Byte, 2) = '0', a local of the test), :211 (Convert.ToInt32(null
// Boolean) = 0) and :275 (StringBuilder.Remove(null Int32, 2)), both through a by-value parameter of a [TryFunction]
// (:346, :389): the null goes to .NET as the default value of its declared type.
#[test]
fn a_null_value_type_argument_of_a_measured_method_goes_to_dotnet_as_its_default() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, _) if m == "ToString" => reply(DotNetValue::Str("0".into())),
        Req::Invoke(_, m, _) if m == "ToInt32" => reply(DotNetValue::Int32(0)),
        Req::Construct(t, _) if t == "System.Text.StringBuilder" => reply(handle(7, "System.Text.StringBuilder")),
        Req::Invoke(_, m, _) if m == "Remove" => reply(handle(7, "System.Text.StringBuilder")),
        _ => reply(DotNetValue::Null),
    });
    let vars = "B: DotNet ClrByte; Bo: DotNet ClrBoolean; I: DotNet ClrInt32; Cv: DotNet Convert; Sb: DotNet StringBuilder; T: Text;";
    let body = "T := Cv.ToString(B, 2); if not TryToInt32(Bo) then Error('x'); if not TrySbRemove(I) then Error('y');";
    for bc in ["27.5", "28.5", "29.0"] {
        let r = run_as_test_extra(bc, &host, vars, body, TRY_HELPERS);
        assert!(r.result.is_ok(), "{bc}: {:?}", r.result);
    }
    assert_eq!(
        sent_args(&host, "ToString"),
        vec![DotNetValue::Byte(0), DotNetValue::Int32(2)]
    );
    assert_eq!(sent_args(&host, "ToInt32"), vec![DotNetValue::Bool(false)]);
    assert_eq!(
        sent_args(&host, "Remove"),
        vec![DotNetValue::Int32(0), DotNetValue::Int32(2)]
    );
}

// N8268DotNetNullValueType.al:48-57 (DateTimeOffset(D, null TimeSpan), a local of the test) and :293 (StringBuilder(null
// Int32, 5) through a by-value parameter of a [TryFunction], :400): a constructor raises DotNetCreate:NullReference naming
// the assembly BC 27 or BC 28 and later reports; .NET is not called.
#[test]
fn a_null_value_type_argument_of_a_measured_constructor_raises_dotnet_create() {
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, _) if m == "UtcNow" => reply(DotNetValue::DateTime(638_000_000_000_000_000)),
        other => panic!("unexpected request {other:?}"),
    });
    let vars = "D: DotNet ClrDateTime; Ts: DotNet ClrTimeSpan; Dto: DotNet ClrDateTimeOffset; I: DotNet ClrInt32; Sb: DotNet StringBuilder;";
    let cases = [
        (
            "D := D.UtcNow(); Dto := Dto.DateTimeOffset(D, Ts);",
            "System.DateTimeOffset",
        ),
        ("TrySbCtor(I);", "System.Text.StringBuilder"),
    ];
    for (body, ty) in cases {
        for (bc, assembly) in [
            (
                "27.5",
                "System.Runtime, Version=10.0.0.0, Culture=neutral, PublicKeyToken=b03f5f7f11d50a3a",
            ),
            (
                "28.5",
                "mscorlib, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089",
            ),
            (
                "29.0",
                "mscorlib, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089",
            ),
        ] {
            match run_as_test_extra(bc, &host, vars, body, TRY_HELPERS).result {
                Err(Signal::Error(e)) => {
                    assert_eq!(e.code, "DotNetCreate:NullReference", "{bc} {ty}");
                    assert_eq!(
                        e.message,
                        format!(
                            "Cannot create an instance of the following .NET Framework object: assembly {assembly}, type {ty}."
                        ),
                        "{bc}"
                    );
                }
                other => panic!("{bc} {ty}: {other:?}"),
            }
        }
    }
}

// Shapes the probe did not measure refuse: a null Int64, a null Int32 into Convert.ToString with a Text second argument, a
// null Int32 to a property setter, a measured method or constructor on a BC major the probe did not run, a measured call
// whose null comes through a var parameter, and a measured call with its null in the other place: a local where the probe
// passed a [TryFunction] parameter, a parameter of a plain procedure, a local of a [TryFunction] or a local of a procedure that
// is no [Test] method where it used a local of the test (N8268DotNetNullValueType.al:167 against :337-407).
#[test]
fn a_null_value_type_argument_outside_the_measured_calls_is_refused() {
    // The replies of the measured calls, so that only the null argument can refuse.
    let host = Fake::new(|r| match r {
        Req::Invoke(_, m, _) if m == "ToString" => reply(DotNetValue::Str("0".into())),
        Req::Invoke(_, m, _) if m == "ToInt32" => reply(DotNetValue::Int32(0)),
        Req::Construct(t, _) if t == "System.Text.StringBuilder" => reply(handle(7, "System.Text.StringBuilder")),
        Req::Invoke(_, m, _) if m == "Remove" => reply(handle(7, "System.Text.StringBuilder")),
        _ => reply(DotNetValue::Null),
    });
    let vars = "L: DotNet ClrInt64; I: DotNet ClrInt32; B: DotNet ClrByte; Bo: DotNet ClrBoolean; Cv: DotNet Convert; Sb: DotNet StringBuilder; T: Text;";
    let extra = format!(
        "{TRY_HELPERS} procedure G(var N: DotNet ClrInt32) var Cv: DotNet Convert; T: Text; begin T := Cv.ToString(N, 2); end;"
    );
    let refused = [
        ("29.0", "T := Cv.ToString(L, 2);"),
        ("29.0", "T := Cv.ToString(I, 'x');"),
        ("29.0", "Sb := Sb.StringBuilder(); Sb.Capacity := I;"),
        ("26.5", "Sb := Sb.StringBuilder(I, 5);"),
        ("26.5", "T := Cv.ToString(B, 2);"),
        ("30.0", "T := Cv.ToString(B, 2);"),
        ("26.5", "TrySbCtor(I);"),
        ("30.0", "TrySbCtor(I);"),
        ("29.0", "G(I);"),
        ("29.0", "T := Format(Cv.ToInt32(Bo));"),
        ("29.0", "Sb := Sb.StringBuilder('abcdef'); Sb.Remove(I, 2);"),
        ("29.0", "Sb := Sb.StringBuilder(I, 5);"),
        ("29.0", "Plain(B);"),
        ("29.0", "TryLocal();"),
    ]
    .map(|(bc, body)| (bc, body, run_as_test_extra(bc, &host, vars, body, &extra).result));
    // The measured Convert.ToString(null Byte, 2) with its null in a local of a procedure that is no [Test] method.
    let helper_local = (
        "29.0",
        "helper local",
        run_as_extra("29.0", &host, vars, "T := Cv.ToString(B, 2);", "", "").result,
    );
    let served: Vec<String> = refused
        .into_iter()
        .chain([helper_local])
        .filter(|(_, _, r)| !matches!(r, Err(Signal::Unsupported(why)) if why.contains(": a null ")))
        .map(|(bc, body, r)| format!("{bc} {body}: {r:?}"))
        .collect();
    assert!(served.is_empty(), "{served:#?}");
}

// ---- ImageHandler (al-vm dotnet/image_handler.rs; probes of corpus PR 1848 and 1978, assumption image-handler-measured-images) ----

/// The answer of `F` after the handler was made from a stream holding `put` (statements that write the Blob).
fn image_handler(put: &str, after: &str) -> Ran {
    let vars = "Holder: Record \"ALT Blob\" temporary; Ins: InStream; Out: OutStream; H: DotNet ImageHandler; B: Byte; Skip: Text[2];";
    let body = format!(
        "Holder.Data.CreateOutStream(Out); {put} Holder.Data.CreateInStream(Ins); {after} H := H.ImageHandler(Ins); H.ResizeImage(0, 0, 200);"
    );
    run_extra(cfg(&no_host()), vars, &body, "", "", |_| {})
}

const TIFF_SIGNATURE: &str = "B := 73; Out.Write(B); Out.Write(B); B := 42; Out.Write(B); B := 0; Out.Write(B);";

#[test]
fn image_handler_refuses_what_a_linux_host_measured_and_windows_did_not_confirm() {
    for (what, put) in [
        ("TIFF", TIFF_SIGNATURE),
        (
            "ICO",
            "B := 0; Out.Write(B); Out.Write(B); B := 1; Out.Write(B); B := 0; Out.Write(B);",
        ),
    ] {
        let why = unsupported(&image_handler(put, ""));
        assert!(why.contains("Windows nightly check open"), "{what}: {why}");
    }
}

#[test]
fn image_handler_refuses_a_header_the_probes_do_not_measure() {
    let why = unsupported(&image_handler(
        "B := 1; Out.Write(B); B := 2; Out.Write(B); B := 3; Out.Write(B);",
        "",
    ));
    assert!(why.contains("an image header the probes do not measure"), "{why}");
}

#[test]
fn image_handler_refuses_a_successful_resize_and_a_side_with_the_quality_out_of_range() {
    // Plain text is 1 x 1 for the handler (measured), so the constructor passes and ResizeImage answers.
    let why = unsupported(&image_handler("Out.WriteText('abc');", ""));
    assert!(why.contains("both out of range"), "{why}");
    let vars = "Holder: Record \"ALT Blob\" temporary; Ins: InStream; Out: OutStream; H: DotNet ImageHandler;";
    let body = "Holder.Data.CreateOutStream(Out); Out.WriteText('abc'); Holder.Data.CreateInStream(Ins); H := H.ImageHandler(Ins); H.ResizeImage(1, 1, 90);";
    let why = unsupported(&run_extra(cfg(&no_host()), vars, body, "", "", |_| {}));
    assert!(why.contains("the bytes of a resized image are not measured"), "{why}");
}

#[test]
fn image_handler_reads_the_whole_stream_from_any_position_and_leaves_it_there() {
    let vars =
        "Holder: Record \"ALT Blob\" temporary; Ins: InStream; Out: OutStream; H: DotNet ImageHandler; Skip: Text[2];";
    let body = "Holder.Data.CreateOutStream(Out); Out.WriteText('abc'); Holder.Data.CreateInStream(Ins); Ins.Read(Skip, 2); H := H.ImageHandler(Ins); exit(Format(H.Width) + 'x' + Format(H.Height) + ' ' + Format(Ins.Position));";
    let r = run_extra(cfg(&no_host()), vars, body, ": Text", "", |_| {});
    assert_eq!(text(r), "1x1 3");
}

#[test]
fn image_handler_of_a_stream_never_created_raises_not_initialized() {
    let vars = "Ins: InStream; H: DotNet ImageHandler;";
    let r = run_extra(cfg(&no_host()), vars, "H := H.ImageHandler(Ins);", "", "", |_| {});
    match r.result {
        Err(Signal::Error(e)) => assert_eq!(e.code, "NotInitialized"),
        other => panic!("{other:?}"),
    }
}

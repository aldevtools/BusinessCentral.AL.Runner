//! `NavApp.GetCurrentModuleInfo` and friends, and the `ModuleInfo` type: what an app's manifest
//! says about it (corpus:"Test NavApp Extended", corpus:"Test NavApp Caller Identity",
//! corpus:"Test NavApp Callstack Infos", corpus:"Test BC Platform Contracts", corpus:"Test Misc Types").
//!
//! Resources, entitlements and archive data of an app are not here.
//!
//! Entry points: `native_for`.

use crate::assumptions::{Assumption, assume};
use crate::describe::Describe;
use crate::native::{AlError, Ctx, ModuleLookup, NativeFn, Signal, unsupported};
use crate::signature::Signature;
use crate::value::{LibraryValue, ModuleInfoState, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Out = Result<Value, Signal>;

/// The id of the Microsoft "Application" app, which every app under test depends on through `application` in its manifest.
pub const APPLICATION_APP_ID: &str = "c1335042-3002-4257-bf8a-75c898ccb1b8";

/// The id of Microsoft's "Test Runner" app, whose codeunits call a test method on BC.
pub const TEST_RUNNER_APP_ID: &str = "23de40a6-dfe8-4f80-80db-d70f83ce8caf";

pub const REGISTRY: &[(&str, NativeFn)] = &[
    ("NavApp.GetCurrentModuleInfo#1", get_current),
    ("NavApp.GetCallerModuleInfo#1", get_caller),
    ("NavApp.GetModuleInfo#1", get_module),
    ("NavApp.GetCallstackModuleInfos#1", |c, _, _| callstack(c, 0)),
    ("NavApp.GetCallerCallstackModuleInfos#1", |c, _, _| callstack(c, 1)),
    ("NavApp.GetResource#1", get_resource),
    ("NavApp.GetResourceAsText#1", get_resource_as_text),
    ("NavApp.GetResourceAsJson#1", get_resource_as_json),
    ("NavApp.ListResources#1", list_resources),
    // True while an install codeunit runs (corpus:"Test NavApp Extended", corpus:"Test BC Platform Contracts": false in a test).
    ("NavApp.IsInstalling#1", |c, _, _| Ok(Value::Boolean(c.install_scope()))),
    ("NavApp.GetArchiveVersion#1", get_archive_version),
    ("NavApp.GetArchiveRecordRef#1", get_archive_record_ref),
    ("NavApp.DeleteArchiveData#1", |c, _, a| {
        archive_data(c, a, "DeleteArchiveData")
    }),
    ("NavApp.RestoreArchiveData#1", |c, _, a| {
        archive_data(c, a, "RestoreArchiveData")
    }),
    ("NavApp.LoadPackageData#1", |c, _, a| {
        archive_data(c, a, "LoadPackageData")
    }),
    ("NavApp.IsUnlicensed#1", is_unlicensed),
];

/// Outside install and upgrade code there is no archive: `GetArchiveVersion` is the empty text
/// (corpus:"LT P94 NavApp Archive"/GetArchiveVersion_OutsideUpgrade). Install code is refused (not pinned).
fn get_archive_version(c: &mut dyn Ctx, _: Option<&mut Value>, _: &mut [Value]) -> Out {
    if c.install_scope() {
        return unsupported("NavApp.GetArchiveVersion in install code (not pinned)");
    }
    Ok(Value::Text("".into()))
}

/// Outside install and upgrade code `GetArchiveRecordRef` answers false and leaves a closed RecordRef closed, for the
/// app's own table, table 0, an unknown and a negative number (corpus:"LT P94 NavApp Archive"/GetArchiveRecordRef_OwnTable, corpus:"LT P94 NavApp Archive"/GetArchiveRecordRef_ZeroAndUnknownTable). An open RecordRef is not pinned.
fn get_archive_record_ref(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    if c.install_scope() {
        return unsupported("NavApp.GetArchiveRecordRef in install code (not pinned)");
    }
    if !matches!(a.first(), Some(Value::Integer(_))) {
        return unsupported(format!("NavApp.GetArchiveRecordRef of table {}", a.first().describe()));
    }
    match a.get(1) {
        Some(Value::Library(_, l)) if matches!(&*l.borrow(), LibraryValue::Empty) => Ok(Value::Boolean(false)),
        other => unsupported(format!(
            "NavApp.GetArchiveRecordRef into {} (only a closed RecordRef is pinned)",
            other.describe()
        )),
    }
}

/// `DeleteArchiveData`, `RestoreArchiveData` and `LoadPackageData` outside install and upgrade code: no error for table 0
/// and an unknown table (corpus:"LT P94 NavApp Archive"/DeleteArchiveData_ZeroTable, corpus:"LT P94 NavApp Archive"/DeleteArchiveData_UnknownTable, corpus:"LT P94 NavApp Archive"/RestoreArchiveData_ZeroTable, corpus:"LT P94 NavApp Archive"/RestoreArchiveData_UnknownTable, corpus:"LT P94 NavApp Archive"/LoadPackageData_ZeroTable, corpus:"LT P94 NavApp Archive"/LoadPackageData_UnknownTable). For a table of the workspace Delete and Restore do nothing
/// too: there is no archive (GetArchiveRecordRef of the same table answers false, corpus:"LT P94 NavApp Archive"/GetArchiveRecordRef_OwnTable; corpus:"LT P94 NavApp Archive"/DeleteArchiveData_OwnTable,
/// 111-136). `LoadPackageData` outside install code does nothing either, with or without a data file in the app
/// (corpus:"LT P94 NavApp Archive"/RestoreArchiveData_UnknownTable, corpus:"LT P94 NavApp Archive"/LoadPackageData_OwnTable; corpus:"LT Y85 Package Data" Y85_Outside_*). In install code Delete and Restore are
/// not pinned and refused; `LoadPackageData` is the Session's (al-vm `package_data`).
fn archive_data(c: &mut dyn Ctx, a: &mut [Value], what: &str) -> Out {
    if c.install_scope() {
        // `LoadPackageData` of a table of an app that ships no package data loads nothing, per company and per database
        // (metadata/Y64InstallLeads.al:81-96, corpus:"LT Y64 Install"/OnInstallAppPerDatabase, corpus:"LT Y64 Install"/OnInstallAppPerCompany). What it loads when the app
        // ships data (`Tab<id>.navxdata`), and Delete and RestoreArchiveData in install code, are not pinned.
        if what == "LoadPackageData"
            && let [Value::Integer(table), rest @ ..] = &*a
            && rest.iter().all(|v| matches!(v, Value::Boolean(_)))
            && c.table_without_package_data(*table)
        {
            return Ok(Value::Null);
        }
        if what == "LoadPackageData"
            && let [Value::Integer(table)] = &*a
        {
            return c.load_package_data(*table);
        }
        return unsupported(format!("NavApp.{what} in install code (not pinned)"));
    }
    if !matches!(a.first(), Some(Value::Integer(_))) {
        return unsupported(format!("NavApp.{what} of table {}", a.first().describe()));
    }
    if !matches!(a.get(1), None | Some(Value::Boolean(_))) {
        return unsupported(format!("NavApp.{what} with RunTrigger {}", a.get(1).describe()));
    }
    Ok(Value::Null)
}

/// `NavApp.IsUnlicensed` is false without an argument, for the running app's id, the null id and an id no app has
/// (corpus:"LT P94 NavApp Info"/TryUnlicensed, corpus:"LT P94 NavApp Info"/IsUnlicensed_NoArgument, corpus:"LT P94 NavApp Info"/IsUnlicensed_OwnApp, corpus:"LT P94 NavApp Info"/IsUnlicensed_NullGuid, corpus:"LT P94 NavApp Info"/IsUnlicensed_UnknownApp). Another installed app is not pinned.
fn is_unlicensed(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let Some(arg) = a.first() else {
        return Ok(Value::Boolean(false));
    };
    let Some(id) = guid_arg(arg) else {
        return unsupported(format!("NavApp.IsUnlicensed with {} as the app id", arg.describe()));
    };
    let own = c.module_at_frame(0).is_some_and(|m| m.id == id);
    if own || id == [0; 16] || matches!(c.module_by_id(&id), ModuleLookup::NotInstalled) {
        return Ok(Value::Boolean(false));
    }
    unsupported("NavApp.IsUnlicensed of another installed app (not pinned)")
}

fn module_value(m: ModuleInfoState) -> Value {
    library_value(LibraryValue::ModuleInfo(m))
}

fn library_value(v: LibraryValue) -> Value {
    Value::Library("ModuleInfo".into(), Rc::new(RefCell::new(v)))
}

fn set_info(args: &mut [Value], m: ModuleInfoState) -> Out {
    match args.first_mut() {
        Some(slot) => {
            *slot = module_value(m);
            Ok(Value::Boolean(true))
        }
        None => unsupported("a module info call without its var parameter"),
    }
}

fn get_current(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    match c.module_at_frame(0) {
        Some(m) => set_info(a, m),
        None => unsupported("the app of the running code has no readable manifest id"),
    }
}

/// The immediate caller's app, even when it is the same app
/// (corpus:"Test NavApp Caller Identity").
fn get_caller(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    match c.module_at_frame(1) {
        Some(m) => set_info(a, m),
        None => unsupported("GetCallerModuleInfo with no caller in the workspace (the test runner calls a test)"),
    }
}

fn guid_arg(v: &Value) -> Option<[u8; 16]> {
    match v {
        Value::Guid(g) => Some(*g),
        other => crate::native::text_of(other).and_then(|t| crate::ops::parse_guid(&t)),
    }
}

fn plain_guid(g: &[u8; 16]) -> String {
    let h: String = g.iter().map(|b| format!("{b:02x}")).collect();
    format!(
        "{}-{}-{}-{}-{}",
        &h[0..8],
        &h[8..12],
        &h[12..16],
        &h[16..20],
        &h[20..32]
    )
}

/// `GetModuleInfo(AppId, var Info)`: an installed app, else `Info` becomes unreadable ([`not_found_read`]) and the
/// answer is false when the result is used, else an error that names the id (corpus:"Test NavApp Extended"/NavApp_GetModuleInfo_UnknownId_StatementForm_RaisesNamingTheId, corpus:"Test NavApp Extended"/NavApp_GetModuleInfo_UnknownId_StatementForm_RaisesNotInstalledMessage, corpus:"Test NavApp Extended"/NavApp_GetModuleInfo_UnknownId_BooleanForm_ReturnsFalseWithoutRaising: "No installed extension was
/// found with ID" and the id). The null id answers with a Microsoft module there: refused.
fn get_module(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let Some(id) = a.first().and_then(guid_arg) else {
        return unsupported(format!("GetModuleInfo with {} as the app id", a.first().describe()));
    };
    if id == [0; 16] {
        // True, with a module whose data version is the installed application's (at least 27):
        // corpus:"Probe Environment Contracts"/EnvironmentInformation_Name_AndApplicationFamily, corpus:"Probe Environment Contracts"/EnvironmentInformation_CanStartSession_AndPowerPlatformEnvironment. Its other properties are not pinned.
        if a.len() < 2 {
            return unsupported("GetModuleInfo without its var parameter");
        }
        a[1] = module_value(c.application_module());
        return Ok(Value::Boolean(true));
    }
    match c.module_by_id(&id) {
        ModuleLookup::Found(m) => {
            if a.len() < 2 {
                return unsupported("GetModuleInfo without its var parameter");
            }
            a[1] = module_value(m);
            Ok(Value::Boolean(true))
        }
        ModuleLookup::OutsideWorkspace => {
            unsupported("GetModuleInfo of an app outside the workspace (Microsoft apps, ADR-013)")
        }
        ModuleLookup::NotInstalled => {
            if let Some(info) = a.get_mut(1) {
                *info = library_value(LibraryValue::ModuleInfoNotFound);
            }
            if c.ret_used() {
                return Ok(Value::Boolean(false));
            }
            Err(Signal::Error(Box::new(AlError {
                message: format!("No installed extension was found with ID '{}'.", plain_guid(&id)),
                code: "App".into(),
                call_stack: String::new(),
                ..Default::default()
            })))
        }
    }
}

/// Whether builtin `id` leaves what it wrote into a `var` argument there although it raised: the statement form of a failed
/// `GetModuleInfo` ([`get_module`]; corpus PR 1945, ModuleInfoEmpty.al:171-173, :237-241).
pub fn writes_var_on_error(id: crate::builtin_id::BuiltinId) -> bool {
    id.name() == "NavApp.GetModuleInfo#1"
}

/// A member read of the `ModuleInfo` a failed lookup left: BC raises a .NET exception that neither `asserterror` nor
/// `Codeunit.Run` catches. Both lookup forms, also into a variable that held a module, and every copy of the variable
/// (corpus PR 1945, ModuleInfoEmpty.al:19-23 and the procedures from :831, which cannot be tests for that reason).
fn not_found_read() -> Signal {
    assume(Assumption::ModuleInfoReadAfterFailedLookup);
    Signal::Uncatchable(Box::new(AlError {
        message:
            "Unexpected CLR exception thrown.: System.NullReferenceException: Object reference not set to an instance \
                  of an object."
                .into(),
        ..Default::default()
    }))
}

/// The apps on the call stack, each once, innermost first
/// (corpus:"Test NavApp Callstack Infos").
fn callstack(c: &mut dyn Ctx, skip: usize) -> Out {
    let items = c.module_callstack(skip).into_iter().map(module_value).collect();
    Ok(Value::List(Rc::new(RefCell::new(items))))
}

pub(crate) fn state(r: Option<&mut Value>) -> Result<ModuleInfoState, Signal> {
    state_of(r, false)
}

/// The module behind a `ModuleInfo`; the module BC makes up for the null id is only readable where
/// `synthesized_ok` (its data version).
fn state_of(r: Option<&mut Value>, _synthesized_ok: bool) -> Result<ModuleInfoState, Signal> {
    match r {
        Some(Value::Library(_, cell)) => match &*cell.borrow() {
            LibraryValue::ModuleInfo(m) => Ok(m.clone()),
            LibraryValue::ModuleInfoNotFound => Err(not_found_read()),
            // A ModuleInfo nobody filled, or one cleared: the null id, empty texts, versions 0.0.0.0, the null package
            // id and no dependencies (corpus:"LT PlT NavApp"/ModuleInfo_Uninitialized,
            // corpus:"LT PlT NavApp"/CurrentModuleInfo_RepeatableAndIndependent after Clear).
            LibraryValue::Empty => Ok(ModuleInfoState {
                id: [0; 16],
                name: String::new(),
                publisher: String::new(),
                version: Some([0; 4]),
                dependencies: Vec::new(),
                synthesized: false,
                dependencies_assume: None,
                // Each of the four links reads '' too (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_Unknown_ContextHelp,
                // corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_Unknown_Eula, corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_Unknown_Help,
                // corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_Unknown_Privacy).
                links: Some(Default::default()),
            }),
            other => unsupported(format!("a ModuleInfo nobody filled ({})", other.describe())),
        },
        other => unsupported(format!("a ModuleInfo method on {}", other.describe())),
    }
}

fn version_value(v: [i32; 4]) -> Value {
    Value::Library("Version".into(), Rc::new(RefCell::new(LibraryValue::Version(v))))
}

fn app_version(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    version_of(state(r)?)
}

fn version_of(m: ModuleInfoState) -> Out {
    match m.version {
        Some(v) => Ok(version_value(v)),
        None => unsupported("the manifest of this app has no version the runtime can read"),
    }
}

/// A freshly installed app's data version is its app version (not pinned further: the corpus asks
/// only that a version comes back, corpus:"Test Misc Types").
///
/// While its install code runs, an app's data version is 0.0.0.0, per company and per database: the app was not
/// installed before (corpus:"LT CM Install Leads"/Item43_ModuleInfoVersions_DuringInstall; this runtime
/// always installs fresh). The data version belongs to the app asked about, not to the app whose code asks: a dependency
/// app's code that reads the installing app's data version (GetModuleInfo of its id, GetCallerModuleInfo) gets 0.0.0.0
/// too, and its own data version is its app version (corpus:"LT X3 First Install Versions"/FirstInstall_PerCompany_OwnCodeAndDependency per
/// company, corpus:"LT X3 First Install Versions"/FirstInstall_PerDatabase_OwnCodeAndDependency per database, al-runner issue 6367; corpus PR 874, branch al-runtime-rs-staging-x3 at 83d0857d, not
/// yet on master). The app being installed is the app of the outermost frame: the install routine (al-testrun
/// `install::plan` groups each install root under its own app).
fn data_version(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    let m = state_of(r, true)?;
    if c.install_without_client()
        && c.module_at_root()
            .or_else(|| c.module_at_frame(0))
            .is_some_and(|installing| installing.id == m.id)
    {
        return Ok(version_value([0, 0, 0, 0]));
    }
    version_of(m)
}

/// The package id of the app with id `app` (16 bytes in text order): a service tier assigns it when it
/// publishes the app, so the runtime makes one up that follows the app id. The corpus pins that it is not empty
/// for a real app, differs from the app id in its first characters (corpus:"W5 ModuleInfo Tests":
/// ModuleInfo_PackageId_ComparedToId), is one value for all objects of the app (AllObj, AllObjWithCaption) and
/// differs between apps (corpus:"Test AllObj Owning App Kinds"/AllObj_Get_BaseApplicationTable_PackageIdsDifferFromThisApp, corpus:"Test AllObj Owning App Kinds"/AssertOwnedByThisApp). The null id has the null package id
/// (corpus:"W5 ModuleInfo Tests"/ModuleInfo_NullId_Properties).
pub fn package_id_of(app: [u8; 16]) -> [u8; 16] {
    if app == [0; 16] {
        return [0; 16];
    }
    // Two 64-bit FNV-1a lanes over the id and a fixed salt, laid out as a version 4 guid.
    let salt = b"al-runtime/package-id/v1";
    let mut out = [0u8; 16];
    for (lane, chunk) in out.chunks_mut(8).enumerate() {
        let mut h: u64 = 0xcbf2_9ce4_8422_2325 ^ (lane as u64).wrapping_mul(0x9e37_79b9_7f4a_7c15);
        for b in app.iter().chain(salt) {
            h ^= u64::from(*b);
            h = h.wrapping_mul(0x0000_0100_0000_01b3);
        }
        chunk.copy_from_slice(&h.to_be_bytes());
    }
    out[6] = (out[6] & 0x0f) | 0x40;
    out[8] = (out[8] & 0x3f) | 0x80;
    out
}

fn package_id(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    Ok(Value::Guid(package_id_of(state(r)?.id)))
}

fn dependencies(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    let m = state(r)?;
    // The Test Runner module of a run that did not load its app (al-runner issue 6248): its manifest is not known.
    if m.synthesized && m.name == "Test Runner" {
        return unsupported("the dependencies of the Test Runner app, which this run did not load");
    }
    if let Some(a) = m.dependencies_assume {
        crate::assumptions::assume(a);
    }
    let items = m
        .dependencies
        .iter()
        .map(|d| {
            Value::Library(
                "ModuleDependencyInfo".into(),
                Rc::new(RefCell::new(LibraryValue::Text(plain_guid(d).into()))),
            )
        })
        .collect();
    Ok(Value::List(Rc::new(RefCell::new(items))))
}

/// The guid a `ModuleDependencyInfo` value holds.
fn dependency_id(r: Option<&mut Value>) -> Result<[u8; 16], Signal> {
    match r {
        Some(Value::Library(_, cell)) => match &*cell.borrow() {
            LibraryValue::Text(t) => crate::ops::parse_guid(t)
                .ok_or_else(|| Signal::Unsupported("a ModuleDependencyInfo with a broken id".into())),
            other => unsupported(format!("a ModuleDependencyInfo nobody filled ({})", other.describe())),
        },
        other => unsupported(format!("a ModuleDependencyInfo method on {}", other.describe())),
    }
}

/// The app a dependency names, from the apps of the workspace (corpus:"PA Misc Contracts"/ModuleInfo_CurrentModule:
/// `Dep.Name`, `Dep.Id`, `Dep.Publisher`).
fn dependency_app(c: &mut dyn Ctx, r: Option<&mut Value>) -> Result<ModuleInfoState, Signal> {
    let id = dependency_id(r)?;
    if crate::ops::parse_guid(APPLICATION_APP_ID) == Some(id) {
        return Ok(ModuleInfoState {
            id,
            name: "Application".into(),
            publisher: "Microsoft".into(),
            version: None,
            dependencies: Vec::new(),
            synthesized: false,
            dependencies_assume: None,
            links: None,
        });
    }
    match c.module_by_id(&id) {
        ModuleLookup::Found(m) => Ok(m),
        _ => unsupported("the name or publisher of a dependency whose app is not among the apps of the workspace"),
    }
}

/// Whether a `ModuleDependencyInfo` is one nobody filled: its id is the null id and its name and publisher are empty
/// (corpus:"LT PlT NavApp"/DependencyInfo_Uninitialized).
fn untouched_dependency(r: &Option<&mut Value>) -> bool {
    matches!(r, Some(Value::Library(_, cell)) if matches!(&*cell.borrow(), LibraryValue::Empty))
}

pub fn native_for_dependency(sig: &Signature) -> Option<NativeFn> {
    if sig.receiver != "ModuleDependencyInfo" || !sig.instance {
        return None;
    }
    let f: NativeFn = match sig.name.as_str() {
        "Id" => |_, r, _| {
            if untouched_dependency(&r) {
                return Ok(Value::Guid([0; 16]));
            }
            Ok(Value::Guid(dependency_id(r)?))
        },
        "Name" => |c, r, _| {
            if untouched_dependency(&r) {
                return Ok(Value::Text("".into()));
            }
            Ok(Value::Text(dependency_app(c, r)?.name.into()))
        },
        "Publisher" => |c, r, _| {
            if untouched_dependency(&r) {
                return Ok(Value::Text("".into()));
            }
            Ok(Value::Text(dependency_app(c, r)?.publisher.into()))
        },
        _ => return None,
    };
    Some(f)
}

pub fn native_for(sig: &Signature) -> Option<NativeFn> {
    if sig.receiver == "ModuleDependencyInfo" {
        return native_for_dependency(sig);
    }
    if sig.receiver != "ModuleInfo" || !sig.instance {
        return None;
    }
    let f: NativeFn = match sig.name.as_str() {
        "Id" => |_, r, _| Ok(Value::Guid(state(r)?.id)),
        "Name" => |_, r, _| Ok(Value::Text(state(r)?.name.into())),
        "Publisher" => |_, r, _| Ok(Value::Text(state(r)?.publisher.into())),
        "AppVersion" => app_version,
        "DataVersion" => data_version,
        "PackageId" => package_id,
        "Dependencies" => dependencies,
        other => return crate::module_links::native_for(other),
    };
    Some(f)
}

// ---- packaged resources ----------------------------------------------------------------------

/// The resource `name` of the app that owns the running code, else the error BC raises
/// (corpus:"Test NavApp GetResource"/NavApp_GetResource_MissingName_ThrowsResourceNotFound, corpus:"Test NavApp GetResource"/NavApp_GetResourceAsText_MissingName_ThrowsResourceNotFound, corpus:"Test NavApp GetResource"/Initialize: "A resource matching '{0}' could not be found in app
/// '{1}'."; the corpus asserts the part up to the app name).
fn resource(c: &dyn Ctx, name: &str) -> Result<Vec<u8>, Signal> {
    let Some((app, content)) = c.app_resource(name) else {
        return unsupported("resources of an app the runtime does not know");
    };
    match content {
        Some(bytes) => Ok(bytes),
        None => Err(Signal::Error(Box::new(AlError {
            message: format!("A resource matching '{name}' could not be found in app '{app}'."),
            code: String::new(),
            call_stack: String::new(),
            ..Default::default()
        }))),
    }
}

fn name_arg(a: &[Value]) -> Result<String, Signal> {
    match a.first().and_then(crate::native::text_of) {
        Some(n) => Ok(n.to_string()),
        None => unsupported(format!("a resource name that is not text: {}", a.first().describe())),
    }
}

/// The `TextEncoding` argument at `at` of GetResourceAsText and GetResourceAsJson, checked against the resource's `bytes`:
/// UTF-8 when omitted (ordinals as documented: MSDos 0, UTF8 1, UTF16 2, Windows 3). UTF8 is pinned by
/// corpus:"Test NavApp GetResource"/NavApp_GetResource_TopLevelFile_ReturnsExactContent. The other three are pinned for ASCII bytes of an even count without a byte
/// order mark: MSDos and Windows give the same text as UTF8, UTF16 reads two bytes as one little-endian character
/// (corpus:"W5 NavApp Resource Tests"/GetResourceAsText_Encodings: 28 bytes read as 28, 14, 28 and 28 characters). Other bytes are not pinned.
fn encoding_arg(a: &[Value], at: usize, name: &str, bytes: &[u8]) -> Result<crate::stream::Encoding, Signal> {
    use crate::stream::Encoding;
    let enc = match a.get(at) {
        None | Some(Value::Option(1, _)) => return Ok(Encoding::Utf8),
        Some(Value::Option(0, _)) => Encoding::MsDos,
        Some(Value::Option(2, _)) => Encoding::Utf16,
        Some(Value::Option(3, _)) => Encoding::Windows,
        Some(other) => {
            return unsupported(format!(
                "a resource read with text encoding {other}",
                other = other.describe()
            ));
        }
    };
    if !bytes.is_ascii() || (enc == Encoding::Utf16 && bytes.len() % 2 != 0) {
        return unsupported(format!(
            "a read of resource `{name}` as text with an encoding other than UTF8: only ASCII bytes are pinned, and for UTF16 an even count of them"
        ));
    }
    Ok(enc)
}

fn get_resource(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    use crate::stream::Encoding;
    let name = name_arg(a)?;
    // UTF8 is pinned (corpus:"Test NavApp GetResource"/NavApp_GetResource_TopLevelFile_ReturnsExactContent). The other encodings read the bytes as a stream created with
    // them does, and no encoding reads as MSDos (corpus:"LT Y18 Res Encodings"/Utf16LeWithBom, corpus:"LT Y18 Res Encodings"/Utf16LeWithoutBom, corpus:"LT Y18 Res Encodings"/Utf8WithBom, corpus:"LT Y18 Res Encodings"/Utf8WithoutBom,
    // corpus:"LT Y18 Res Encodings"/Windows1252: ReadText lines and CopyStream of UTF-16LE with and without a byte order mark, UTF-8 and Windows-1252 bytes).
    let enc = match a.get(2) {
        Some(Value::Option(1, _)) => Encoding::Utf8,
        None => Encoding::MsDos,
        Some(_) => Encoding::from_arg(&a[1..])?,
    };
    let data = resource(c, &name)?;
    // BC raises InvalidStreamData on the UTF-16 read of the Windows-1252 bytes (corpus:"LT Y18 Res Encodings"/Windows1252), which
    // hold an unpaired surrogate (DFF6) and have an odd length; an odd length alone reads (corpus:"LT Y18 Res Encodings"/Utf8WithBom). That the surrogate raises,
    // and when, is not pinned.
    if enc == Encoding::Utf16 {
        let body = data.strip_prefix(&[0xFF, 0xFE][..]).unwrap_or(&data);
        let units = body.chunks_exact(2).map(|p| u16::from_le_bytes([p[0], p[1]]));
        if char::decode_utf16(units).any(|c| c.is_err()) {
            return unsupported(format!(
                "a UTF-16 read of resource `{name}`, whose bytes hold an unpaired surrogate (not pinned)"
            ));
        }
    }
    match a.get(1) {
        Some(Value::Library(_, cell)) => {
            // The ImageHandler constructor reads a stream of the two measured forms (no encoding, UTF8): ImageHandlerResourceStreams.al.
            let made = match a.get(2) {
                None | Some(Value::Option(1, _)) => crate::stream::Made::Resource,
                Some(_) => crate::stream::Made::Other,
            };
            *cell.borrow_mut() = LibraryValue::InStream(crate::stream::InState::snapshot(data, enc).made_by(made));
            Ok(Value::Null)
        }
        other => unsupported(format!("GetResource into {}", other.describe())),
    }
}

fn get_resource_as_text(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = name_arg(a)?;
    let bytes = resource(c, &name)?;
    let enc = encoding_arg(a, 1, &name, &bytes)?;
    // Without an encoding BC reads one character per byte (corpus al-language-testlibraries/test-framework/data-driven-tests-and-handlers/
    // BiDataDriven.al:481-482: 47 characters for the 45 of UTF-8, corpus PR 861), as Windows-1252: the bytes 80..FF and the
    // UTF-8 and Windows-1252 forms of a text read as the Windows encoding does (corpus:"SES ResText High Test":
    // GetResourceAsText_NoEncoding_HighBytes, _Windows1252Text; the same as corpus:"LT Y18 Res Encodings"/HighBytesWindows).
    // A resource that starts with a byte order mark is not pinned.
    if a.get(1).is_none() {
        if bytes.starts_with(&[0xEF, 0xBB, 0xBF])
            || bytes.starts_with(&[0xFF, 0xFE])
            || bytes.starts_with(&[0xFE, 0xFF])
        {
            return unsupported(format!(
                "GetResourceAsText of `{name}` without a text encoding, which starts with a byte order mark (not pinned)"
            ));
        }
        return Ok(Value::Text(crate::stream::Encoding::Windows.decode(&bytes).into()));
    }
    Ok(Value::Text(enc.decode(&bytes).into()))
}

fn get_resource_as_json(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = name_arg(a)?;
    let bytes = resource(c, &name)?;
    let text = encoding_arg(a, 1, &name, &bytes)?.decode(&bytes);
    match crate::json::read_object(&text)? {
        crate::json::ObjectRead::Object(v) => {
            crate::assumptions::assume(crate::assumptions::Assumption::GetResourceAsJsonObjectValue);
            Ok(v)
        }
        // An ASCII text that is no JSON at all fails as ReadFrom does (corpus:"W5 NavApp Resource Tests"/GetResourceAsJson_NotJson
        // GetResourceAsJson_NotJson: `Hello from packaged resource`, code InvalidJsonData). Other bytes (a byte order
        // mark, a non-ASCII character) are not pinned.
        crate::json::ObjectRead::NotJson if bytes.is_ascii() => Err(crate::json::invalid_json()),
        crate::json::ObjectRead::NotJson => unsupported(format!(
            "resource `{name}` holds bytes that are not ASCII and do not read as JSON (not pinned)"
        )),
        crate::json::ObjectRead::OtherKind => unsupported(format!(
            "resource `{name}` is JSON but not a JSON object (error text not pinned)"
        )),
    }
}

/// Whether `ListResources(filter)` lists `name` (corpus PR 2299, session-system/NavAppResourceMatrix.al, codeunit "ListRes Matrix
/// Tests"; id `list-resources-filter-rules` while the matrix is not pinned). Characters compare in their case.
/// - No `*`: the name contains the filter (`rd/d` lists `lrd/dup.lrdx`), so `""` lists every name.
/// - With `*`: the name starts with the text before the first `*`. Each later character of the filter then takes its first
///   occurrence after the one before, with no second try (`*.lrd` lists `dup.lXrd`, but `*d` does not list `lrd/m/pud.lrd`).
///   A final `*` needs at least one more character (`top.lrd*` lists nothing); else the last character found ends the name.
fn listed(filter: &str, name: &str) -> bool {
    let Some((prefix, rest)) = filter.split_once('*') else {
        return name.contains(filter);
    };
    let Some(tail) = name.strip_prefix(prefix) else {
        return false;
    };
    let mut left = tail.chars();
    let all_found = rest.chars().filter(|c| *c != '*').all(|w| left.any(|c| c == w));
    all_found && left.next().is_some() == filter.ends_with('*')
}

/// What the pinned cells alone say about `name` (corpus:"LT NRS Resource Tests"/ListResources_PathFilters_TestSession,
/// session-system/NavAppResourceListJson.al:392-412): the whole name, a `*` for any run of characters, `/` too, and for a filter
/// without `*` or `/` the file one folder deep. A call that [`listed`] answers otherwise runs on the unpinned matrix.
fn listed_by_pin(filter: &str, name: &str) -> bool {
    fn glob(p: &str, t: &str) -> bool {
        match p.split_once('*') {
            None => p == t,
            Some((head, rest)) => t.strip_prefix(head).is_some_and(|t| {
                t.char_indices()
                    .map(|(i, _)| i)
                    .chain([t.len()])
                    .any(|i| glob(rest, &t[i..]))
            }),
        }
    }
    filter.is_empty()
        || glob(filter, name)
        || (!filter.contains(['*', '/']) && name.split_once('/').is_some_and(|(_, file)| file == filter))
}

fn list_resources(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let Some((_, resources)) = c.app_resources() else {
        return unsupported("resources of an app the runtime does not know");
    };
    let filter = match a.first() {
        None => None,
        Some(v) => Some(
            crate::native::text_of(v)
                .ok_or_else(|| Signal::Unsupported("a resource filter that is not text".into()))?,
        ),
    };
    let names: Vec<String> = resources.into_iter().map(|(n, _)| n).collect();
    if filter.as_deref().is_none_or(str::is_empty) {
        // Every name of the package with its folder path (corpus:"LT NRS Resource Tests"/ListResources_All_TestSession,
        // al:371-372); the order of the package is not the order BC gives (not stable there).
        crate::assumptions::assume(crate::assumptions::Assumption::ListResourcesNamesOrder);
    }
    if let Some(f) = filter.as_deref() {
        if names.iter().any(|n| listed(f, n) != listed_by_pin(f, n)) {
            crate::assumptions::assume(crate::assumptions::Assumption::ListResourcesFilterRules);
        }
    }
    let items = names
        .into_iter()
        .filter(|n| filter.as_deref().is_none_or(|f| listed(f, n)))
        .map(|s| Value::Text(s.into()))
        .collect();
    Ok(Value::List(Rc::new(RefCell::new(items))))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_filter_without_a_star_is_a_part_of_the_name() {
        assert!(listed("", "a.yaml"));
        assert!(listed("rd/d", "lrd/dup.lrdx"));
        assert!(!listed("dup.lrd", "lrd/m/dup.lXrd"));
        assert!(!listed("nrs/?.yaml", "nrs/a.yaml"));
    }

    #[test]
    fn a_star_filter_has_a_fixed_start_gaps_and_an_end() {
        assert!(listed("*.lrd", "lrd/m/dup.lXrd"));
        assert!(listed("*p1.lrg", "lrd/chr/p+1.lrg"));
        assert!(!listed("*.lrd", "lrd/dup.lrdx"));
        assert!(!listed("p+*.lrg", "lrd/chr/p+1.lrg"));
        assert!(!listed("top.lrd*", "top.lrd"));
        assert!(listed("top.l*", "top.lrd"));
        assert!(!listed("*d", "lrd/m/pud.lrd"));
        assert!(!listed("*", ""));
    }

    #[test]
    fn the_id_is_taken_where_the_pinned_reading_differs() {
        for (f, n) in [
            ("*.json", "nrs/obj.json"),
            ("a.yaml", "a.yaml"),
            ("nrs/*", "nrs/sub/e.xml"),
        ] {
            assert_eq!(listed(f, n), listed_by_pin(f, n), "{f} {n}");
        }
        for (f, n) in [("a.yaml", "nrs/sub/a.yaml"), ("*.yaml", "x.yaXml"), ("nrs*", "nrs")] {
            assert_ne!(listed(f, n), listed_by_pin(f, n), "{f} {n}");
        }
    }
}

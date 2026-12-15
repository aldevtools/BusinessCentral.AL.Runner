//! `NavApp.GetCurrentModuleInfo` and friends, and the `ModuleInfo` type: what an app's manifest
//! says about it (corpus:"Test NavApp Extended", corpus:"Test NavApp Caller Identity",
//! corpus:"Test NavApp Callstack Infos", corpus:"Test BC Platform Contracts", corpus:"Test Misc Types").
//!
//! Resources, entitlements and archive data of an app are not here.
//!
//! Entry points: `native_for`.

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
/// and an unknown table (P94NavApp.al:93-109, 138-154, 165-181). For a table of the workspace Delete and Restore do nothing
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
    Value::Library("ModuleInfo".into(), Rc::new(RefCell::new(LibraryValue::ModuleInfo(m))))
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

/// `GetModuleInfo(AppId, var Info)`: an installed app, else false when the result is used, else an
/// error that names the id (corpus:"Test NavApp Extended"/NavApp_GetModuleInfo_UnknownId_StatementForm_RaisesNamingTheId, corpus:"Test NavApp Extended"/NavApp_GetModuleInfo_UnknownId_StatementForm_RaisesNotInstalledMessage, corpus:"Test NavApp Extended"/NavApp_GetModuleInfo_UnknownId_BooleanForm_ReturnsFalseWithoutRaising: "No installed extension was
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
        ModuleLookup::NotInstalled if c.ret_used() => Ok(Value::Boolean(false)),
        ModuleLookup::NotInstalled => Err(Signal::Error(Box::new(AlError {
            message: format!("No installed extension was found with ID '{}'.", plain_guid(&id)),
            code: "App".into(),
            call_stack: String::new(),
            ..Default::default()
        }))),
    }
}

/// The apps on the call stack, each once, innermost first
/// (corpus:"Test NavApp Callstack Infos").
fn callstack(c: &mut dyn Ctx, skip: usize) -> Out {
    let items = c.module_callstack(skip).into_iter().map(module_value).collect();
    Ok(Value::List(Rc::new(RefCell::new(items))))
}

fn state(r: Option<&mut Value>) -> Result<ModuleInfoState, Signal> {
    state_of(r, false)
}

/// The module behind a `ModuleInfo`; the module BC makes up for the null id is only readable where
/// `synthesized_ok` (its data version).
fn state_of(r: Option<&mut Value>, _synthesized_ok: bool) -> Result<ModuleInfoState, Signal> {
    match r {
        Some(Value::Library(_, cell)) => match &*cell.borrow() {
            LibraryValue::ModuleInfo(m) => Ok(m.clone()),
            // A ModuleInfo nobody filled, or one cleared: the null id, empty texts, versions 0.0.0.0, the null package
            // id and no dependencies (corpus:"LT PlT NavApp"/ModuleInfo_Uninitialized ModuleInfo_Uninitialized,
            // corpus:"LT PlT NavApp"/CurrentModuleInfo_RepeatableAndIndependent CurrentModuleInfo_RepeatableAndIndependent after Clear).
            LibraryValue::Empty => Ok(ModuleInfoState {
                id: [0; 16],
                name: String::new(),
                publisher: String::new(),
                version: Some([0; 4]),
                dependencies: Vec::new(),
                synthesized: false,
                dependencies_assume: None,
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
        });
    }
    match c.module_by_id(&id) {
        ModuleLookup::Found(m) => Ok(m),
        _ => unsupported("the name or publisher of a dependency whose app is not among the apps of the workspace"),
    }
}

/// Whether a `ModuleDependencyInfo` is one nobody filled: its id is the null id and its name and publisher are empty
/// (corpus:"LT PlT NavApp"/DependencyInfo_Uninitialized DependencyInfo_Uninitialized).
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
        _ => return None,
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
    use crate::json::ObjectRead;
    let name = name_arg(a)?;
    let bytes = resource(c, &name)?;
    let utf8_call = matches!(a.get(1), None | Some(Value::Option(1, _)));
    let text = encoding_arg(a, 1, &name, &bytes)?.decode(&bytes);
    match crate::json::read_resource_object(&text)? {
        ObjectRead::Object(v) => {
            crate::assumptions::assume(crate::assumptions::Assumption::GetResourceAsJsonObjectValue);
            Ok(v)
        }
        // An ASCII text that is no JSON, a whole JSON array or number, and a byte order mark before a whole object raise
        // `The data does not represent a valid JSON token.` (corpus:"W5 NavApp Resource Tests"/GetResourceAsJson_NotJson,
        // corpus:"LT NRS Resource Tests"/GetResourceAsJson_Values_TestSession: `nrs/a.yaml`, `nrs/arr.json`, `nrs/scalar.json`, `nrs/bom.json`).
        // The array, number and byte order mark forms are pinned for the two calls the corpus makes, `GetResourceAsJson(Name)` and
        // `GetResourceAsJson(Name, TextEncoding::UTF8)` (session-system/NavAppResourceListJson.al:323,329); with another
        // encoding, with text after the array or number, or with a byte order mark before anything else, main's refusal stays.
        ObjectRead::Array | ObjectRead::Number | ObjectRead::BomObject if utf8_call => Err(crate::json::invalid_json()),
        ObjectRead::NotJson if bytes.is_ascii() => Err(crate::json::invalid_json()),
        ObjectRead::NotJson => unsupported(format!(
            "resource `{name}` holds bytes that are not ASCII and do not read as JSON (not pinned)"
        )),
        ObjectRead::Array | ObjectRead::Number | ObjectRead::BomObject | ObjectRead::OtherKind => unsupported(format!(
            "resource `{name}` is JSON but not a JSON object read as the pinned calls read it (error text not pinned)"
        )),
    }
}

/// The filter of `NavApp.ListResources(Filter)`, matched against the full name with its subfolder path
/// (corpus:"LT NRS Resource Tests"/ListResources_GlobalFilters_TestSession, corpus:"LT NRS Resource Tests"/ListResources_PathFilters_TestSession,
/// session-system/NavAppResourceListJson.al:379-412): case-sensitive (`*.YAML` finds only `nrs/Upper.YAML`,
/// `NRS/*` and `nrs/A.yaml` find nothing), `*` is the only wildcard and also matches `/`, `?` and `\` stand for themselves
/// (`nrs/?.yaml` finds nothing). `""` and `*` are the list of no filter.
fn glob(pattern: &str, text: &str) -> bool {
    fn go(p: &[char], t: &[char]) -> bool {
        match p.split_first() {
            None => t.is_empty(),
            Some(('*', rest)) => (0..=t.len()).any(|i| go(rest, &t[i..])),
            Some((c, rest)) => t.first() == Some(c) && go(rest, &t[1..]),
        }
    }
    go(&pattern.chars().collect::<Vec<_>>(), &text.chars().collect::<Vec<_>>())
}

/// Main's answer for `filter` and `name`: the whole name matches the filter as a glob ([`glob`]), and a filter without a wildcard
/// and without `/` also names the file one folder deep (`a.yaml` finds `nrs/a.yaml`, corpus:"LT NRS Resource Tests"/ListResources_PathFilters_TestSession).
fn resource_matches_pinned(filter: &str, name: &str) -> bool {
    if filter.contains(['*', '/']) {
        glob(filter, name)
    } else {
        name == filter || name.split_once('/').is_some_and(|(_, file)| file == filter)
    }
}

/// The filter rules of corpus PR 2271 (assumption `list-resources-filter-rules`), the same on 27.5, 28.5 and 29.0:
/// - a filter without a wildcard finds the names that end in it at a folder boundary, or that equal it: `d.yaml` finds
///   `nrs/sub/d.yaml`, `sub/d.yaml` finds it too, `dup.lrb` finds `lrb/dup.lrb`, `lrb/m/dup.lrb` and `lrb/m/n/dup.lrb`, `/a.yaml`
///   finds `nrs/a.yaml`; a filter with a blank, a tab, a line break, a backslash, `./`, `//`, `..` or a trailing `/` finds nothing,
///   and neither raises an error (FilterRules_*: Filter_BareDeep, Filter_Blanks, Filter_Backslash);
/// - a filter with a wildcard, not ending in `*`, and a `.` after its last `*` reads as a glob in which every character between
///   that `*` and the last `.` is followed by a `*`: `*d.yaml` is `*d*.yaml` and finds `nrs/sub/d.yaml` and `nrs/sub/deep/f.yaml`,
///   `*b.yaml` finds `nrs/b.yaml`, `nrs/sub/d.yaml` and `nrs/sub/deep/f.yaml`, `*m/dup.lrb` is `*m*/*d*u*p*.lrb` and finds
///   `lrb/m/dup.lrb` and `lrb/m/n/dup.lrb` (Filter_CaseWild, Filter_StarSuffix: all 14 cells of such a filter read so);
/// - a filter that ends in `*` and holds a `.` that follows a character other than `*` finds nothing (`*dup.lrb*`,
///   `nrs/sub/d.yaml*`, `d.yam*`, `a.*`, `d.*`, `a.yaml*`).
///
/// Any other filter keeps the pinned answer.
fn resource_matches_measured(filter: &str, name: &str) -> bool {
    if !filter.contains('*') {
        return name == filter
            || name.ends_with(&format!("/{filter}"))
            || (filter.starts_with('/') && name.ends_with(filter));
    }
    if filter.ends_with('*') {
        let dot_after_literal = filter
            .char_indices()
            .any(|(i, c)| c == '.' && filter[..i].chars().next_back().is_some_and(|p| p != '*'));
        return !dot_after_literal && glob(filter, name);
    }
    let after_star = filter.rfind('*').map_or(0, |i| i + 1);
    match filter[after_star..].rfind('.') {
        Some(dot) => {
            let at = after_star + dot;
            let stem: String = filter[after_star..at].chars().flat_map(|c| [c, '*']).collect();
            glob(&format!("{}{stem}{}", &filter[..after_star], &filter[at..]), name)
        }
        None => glob(filter, name),
    }
}

/// Whether the measured rules ([`resource_matches_measured`]) answer a `ListResources(filter)` call: every fact by equality with the
/// cells of corpus PR 2271 (`PB Resource Tests`, session-system/NavAppResourceFilterShapes.al): the call is not in install code
/// (the cells run in a test session; install code is pinned only for the rule of [`resource_matches_pinned`],
/// session-system/NavAppResourceListJson.al:467-517), every character of the filter and of every package name is a letter, a digit,
/// `.`, `/`, `-`, `_` (or `*` in the filter), and no folder segment of the filter or of a name holds a `.` (the cells have no blank,
/// no dotted folder). Any other call keeps the pinned answer.
fn measured_rules_apply(install: bool, filter: &str, names: &[&str]) -> bool {
    let plain = |s: &str, star: bool| {
        s.chars()
            .all(|c| c.is_ascii_alphanumeric() || matches!(c, '.' | '/' | '-' | '_') || (star && c == '*'))
    };
    let undotted_folders = |s: &str| s.rsplit_once('/').is_none_or(|(folders, _)| !folders.contains('.'));
    !install
        && plain(filter, true)
        && undotted_folders(filter)
        && names.iter().all(|n| plain(n, false) && undotted_folders(n))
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
    // No filter, `""` and `*` are the same list in the same order (corpus:"LT NRS Resource Tests"/ListResources_Order_TestSession).
    // Only the call with no argument takes the order of the package from `ListResourcesNamesOrder`: a call with an argument, `""`
    // and `*` too, has the answer main gave (every name in package order, nothing assumed).
    if a.is_empty() {
        // Every name of the package with its folder path (corpus:"LT NRS Resource Tests"/ListResources_All_TestSession); the
        // order of the package is not the order BC gives (not stable there, so no test asserts it).
        crate::assumptions::assume(crate::assumptions::Assumption::ListResourcesNamesOrder);
    }
    let filter = filter.filter(|f| !matches!(f.as_str(), "" | "*"));
    let measured = filter.as_deref().is_some_and(|f| {
        let names: Vec<&str> = resources.iter().map(|(n, _)| n.as_str()).collect();
        measured_rules_apply(c.install_scope(), f, &names)
    });
    let mut differs = false;
    let items = resources
        .into_iter()
        .filter(|(n, _)| {
            let Some(f) = filter.as_deref() else { return true };
            let pinned = resource_matches_pinned(f, n);
            if !measured {
                return pinned;
            }
            let found = resource_matches_measured(f, n);
            differs |= found != pinned;
            found
        })
        .map(|(n, _)| Value::Text(n.into()))
        .collect();
    // A name or a missing name that only the measured rules decide: the list runs through corpus PR 2271.
    if differs {
        crate::assumptions::assume(crate::assumptions::Assumption::ListResourcesFilterRules);
    }
    Ok(Value::List(Rc::new(RefCell::new(items))))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn found(filter: &str, name: &str) -> bool {
        resource_matches_measured(filter, name)
    }

    #[test]
    fn measured_rules_apply_only_to_the_cells_facts() {
        let names = ["nrs/a.yaml", "nrs/sub/d.yaml"];
        assert!(measured_rules_apply(false, "*d.yaml", &names));
        assert!(measured_rules_apply(false, "nrs/sub/*", &names));
        // Install code keeps the pinned rule.
        assert!(!measured_rules_apply(true, "*d.yaml", &names));
        // A dotted folder in the filter or in a name, a blank or a backslash keep the pinned rule.
        assert!(!measured_rules_apply(false, "nrs.v1/*", &names));
        assert!(!measured_rules_apply(false, "*d.yaml", &["nrs.v1/a.yaml"]));
        assert!(!measured_rules_apply(false, "a b.yaml", &["nrs/sub/a b.yaml"]));
        assert!(!measured_rules_apply(false, "a b.yaml", &names));
        assert!(!measured_rules_apply(false, "nrs\\*", &names));
    }

    #[test]
    fn pinned_rule_answers_a_dotted_folder_and_a_blank() {
        assert!(resource_matches_pinned("nrs.v1/*", "nrs.v1/a.yaml"));
        assert!(!resource_matches_pinned("a b.yaml", "nrs/sub/a b.yaml"));
        assert!(resource_matches_pinned("a b.yaml", "nrs/a b.yaml"));
    }

    #[test]
    fn filter_is_case_sensitive_and_star_only() {
        assert!(found("*.yaml", "nrs/sub/d.yaml"));
        assert!(!found("*.YAML", "nrs/a.yaml"));
        assert!(!found("nrs/?.yaml", "nrs/a.yaml"));
        assert!(!found("NRS/*", "nrs/a.yaml"));
    }

    #[test]
    fn bare_name_finds_the_name_at_a_folder_boundary() {
        assert!(found("a.yaml", "nrs/a.yaml"));
        assert!(found("d.yaml", "nrs/sub/d.yaml"));
        assert!(found("sub/d.yaml", "nrs/sub/d.yaml"));
        assert!(found("/a.yaml", "nrs/a.yaml"));
        assert!(!found("a.yaml ", "nrs/a.yaml"));
        assert!(!found("a.yaml/", "nrs/a.yaml"));
        assert!(!found("ub/d.yaml", "nrs/sub/d.yaml"));
        assert!(!found("/nrs/a.yaml", "nrs/a.yaml"));
    }

    #[test]
    fn star_before_the_extension_reads_as_a_star_before_the_dot() {
        assert!(found("*d.yaml", "nrs/sub/deep/f.yaml"));
        assert!(found("*b.yaml", "nrs/sub/d.yaml"));
        assert!(!found("*a.yaml", "nrs/sub/d.yaml"));
        assert!(found("*m/dup.lrb", "lrb/m/n/dup.lrb"));
        assert!(!found("*d.yaml*", "nrs/sub/d.yaml"));
        assert!(found("lrb/*", "lrb/dup.lrb"));
        assert!(found("*deep*", "nrs/sub/deep/f.yaml"));
    }
}

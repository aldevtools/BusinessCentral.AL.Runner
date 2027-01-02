//! What a login reads or changes besides the data that al-testrun `runtime/login_settled.rs` compares between logins and
//! hands on to the next one (al-runner issue 12677, assumption `partner-login-isolated-storage`).
//!
//! The state of the session and of the server is open ended (row version counter, scheduled tasks, encryption key, media
//! store, files, application areas, ...), so this is an allowlist: every AL builtin and DotNet member
//! (`Session::note_builtin_call`) and every read of a computed platform table (`platform::Providers::kind`) that is not
//! listed here is noted, also one that is added later; a noted login leaves what the earlier logins left unsure
//! (`login_settled.rs`). A method is listed when its answer and its effect are:
//! - values it is given, the variable it is called on, or what the program itself declares;
//! - rows, number sequences, isolated storage or manual bindings, which are compared;
//! - the language or WorkDate, which are compared;
//! - who, when and with which client the session is, which the logins that run aside have of their own.
//!
//! Not listed, because a login before the last app was installed may find it otherwise: which apps and objects there are
//! (`NavApp.GetModuleInfo`, the platform tables of objects and permissions), the fields and keys of a table by position, the
//! values of an enum, `ModuleInfo.DataVersion` and the execution context. A method that is listed and can tell a value of an
//! enum or a property of a field which another app declares is noted apart ([`names_declared`]).
//!
//! Which apps, tables and fields the login met, and whether it read the field SystemRowVersion: `login_routines.rs`.
//!
//! Entry points: [`LoginTouched::note_builtin`], [`LoginTouched::note_table`], `Session::login_touched_other`.

use crate::Session;
use al_builtins::builtin_id::BuiltinId;
use al_builtins::platform::Virtual;
use std::cell::Cell;

/// Classes all of whose methods work on the values they are called on and given.
const VALUES: &[&str] = &[
    "Base64Convert",
    "BigInteger",
    "BigText",
    "Boolean",
    "Byte",
    "Date",
    "DateTime",
    "Decimal",
    "Dictionary",
    "Duration",
    "ErrorInfo",
    "InStream",
    "Integer",
    "Interface",
    "JsonArray",
    "JsonObject",
    "JsonToken",
    "JsonValue",
    "KeyRef",
    "List",
    "ModuleDependencyInfo",
    "OutStream",
    "RecordId",
    "SecretText",
    "TextBuilder",
    "Time",
    "Variant",
    "Version",
];

/// Classes whose whole state is compared.
const COMPARED: &[&str] = &["IsolatedStorage", "NumberSequence"];

/// Methods of a Record or RecordRef besides those `effects::plain_builtin` lists: they change rows or the variable.
const ROWS: &[&str] = &[
    "AddLoadFields",
    "AreFieldsLoaded",
    "Caption",
    "ChangeCompany",
    "ClearMarks",
    "Close",
    "Copy",
    "Delete",
    "DeleteAll",
    "Duplicate",
    "Field",
    "FieldError",
    "FieldErrorComputed",
    "FieldErrorConstant",
    "FullyQualifiedName",
    "GetTable",
    "GetTableVariant",
    "Insert",
    "IsDirty",
    "LoadFields",
    "LockTable",
    "Mark",
    "MarkedOnly",
    "Modify",
    "ModifyAll",
    "Name",
    "Number",
    "Open",
    "ReadIsolation",
    "Relation",
    "Rename",
    "SecurityFiltering",
    "SetBaseLoadFields",
    "SetCurrFieldNo",
    "SetPosition",
    "SetTable",
    "SetView",
    "SystemCreatedAtNo",
    "SystemCreatedByNo",
    "SystemIdNo",
    "SystemModifiedAtNo",
    "SystemModifiedByNo",
    "TestField",
    "TransferFields",
    "Validate",
    "ValidateVariant",
];

/// Whether a login that calls `id` stays within the module header's list.
fn builtin_listed(id: BuiltinId) -> bool {
    let base = id.written_base();
    let (class, _) = base.name().split_once('.').unwrap_or(("", base.name()));
    let method = base.method();
    if crate::effects::plain_builtin(id) || VALUES.contains(&class) || COMPARED.contains(&class) {
        return true;
    }
    match class {
        "Record" | "RecordRef" => ROWS.contains(&method) || crate::effects::PLAIN_RECORD.contains(&method),
        "FieldRef" => matches!(
            method,
            "Active"
                | "CalcField"
                | "CalcSum"
                | "Caption"
                | "Class"
                | "FieldError"
                | "FieldErrorLiteral"
                | "GetFilter"
                | "GetRangeMax"
                | "GetRangeMin"
                | "IsEnum"
                | "Length"
                | "Name"
                | "Number"
                | "Record"
                | "Relation"
                | "SetFilter"
                | "SetRange"
                | "TestField"
                | "Type"
                | "Validate"
                | "Value"
        ),
        // Equal logins draw equal Guids (`Session::set_time`). A sequential Guid follows a counter of the server.
        "Guid" => matches!(method, "CreateGuid" | "ToText"),
        "Enum" => matches!(method, "AsInteger" | "FromInteger"),
        "System" => matches!(
            method,
            "ClearAll"
                | "CompressArray"
                | "CopyArray"
                | "CopyStream"
                | "CreateGuid"
                | "DaTi2Variant"
                | "Date2DMY"
                | "Date2DWY"
                | "DMY2Date"
                | "DT2Date"
                | "DT2Time"
                | "DWY2Date"
                | "Variant2Date"
                | "Variant2Time"
                | "WorkDate"
        ),
        "Blob" => matches!(
            method,
            "CreateInStream" | "CreateOutStream" | "HasValue" | "Length" | "LengthSign"
        ),
        "Codeunit" => method == "Run",
        // Each raises an error; the last error a login leaves is session state, which is compared.
        "Dialog" => matches!(
            method,
            "Error"
                | "ErrorComputed"
                | "ErrorConstant"
                | "ErrorGlobalText"
                | "ErrorGlobalTextPinned"
                | "ErrorNotLiteral"
        ),
        // `SelectLatestVersion` drops cached rows: no other session writes between a login's reads here.
        "Database" => matches!(
            method,
            "Commit" | "CompanyName" | "SelectLatestVersion" | "SessionId" | "TenantId" | "UserId"
        ),
        // The subscriber's own app and the one that called it, and the files in its own app.
        "NavApp" => matches!(
            method,
            "GetCallerModuleInfo" | "GetCurrentModuleInfo" | "GetResource" | "GetResourceAsText"
        ),
        "ModuleInfo" => matches!(
            method,
            "AppVersion" | "Dependencies" | "Id" | "Name" | "PackageId" | "Publisher"
        ),
        // `LogMessage` is telemetry, which reaches no AL code.
        "Session" => matches!(
            method,
            "BindSubscription" | "CurrentClientType" | "DefaultClientType" | "LogMessage" | "UnbindSubscription"
        ),
        _ => false,
    }
}

/// Whether the answer of `id`, which is listed, can differ with the values an app adds to an enum or the properties it
/// changes of a field (caption, table relation). A FieldRef and a SetFilter on a field of an enum type are noted where the
/// field is known (`login_routines.rs`).
fn names_declared(id: BuiltinId) -> bool {
    let base = id.written_base();
    let (class, _) = base.name().split_once('.').unwrap_or(("", base.name()));
    match class {
        // The ids of a number, a Boolean or a Date target are other ones.
        "System" => matches!(
            id.method(),
            "Evaluate" | "EvaluateEnumField" | "EvaluateEnumTarget" | "EvaluateEnumVariable"
        ),
        "Enum" => base.method() == "FromInteger",
        "Record" | "RecordRef" | "FieldRef" => matches!(
            base.method(),
            "Caption"
                | "FieldCaption"
                | "FieldError"
                | "FieldErrorComputed"
                | "FieldErrorConstant"
                | "FieldErrorLiteral"
                | "GetFilters"
                | "GetPosition"
                | "GetView"
                | "Relation"
                | "SetPosition"
                | "SetView"
                | "TestField"
                | "Validate"
                | "ValidateVariant"
        ),
        _ => false,
    }
}

/// Whether the rows of `kind` are the same in every session of one server, whatever is installed.
fn table_listed(kind: Virtual) -> bool {
    matches!(
        kind,
        Virtual::Integer | Virtual::Date | Virtual::WindowsLanguage | Virtual::LanguageSelection
    )
}

/// Whether the login that runs touched what this module does not list. Shared with the platform tables (`EventStats`).
#[derive(Default)]
pub(crate) struct LoginTouched {
    on: Cell<bool>,
    other: Cell<bool>,
    /// A call that [`names_declared`].
    declared: Cell<bool>,
    pub(crate) met: crate::login_routines::Met,
}

impl LoginTouched {
    /// Whether a login runs that is watched.
    #[inline]
    pub(crate) fn watched(&self) -> bool {
        self.on.get()
    }

    /// The login read or changed what is not listed.
    pub(crate) fn note_other(&self) {
        self.other.set(true);
    }

    /// The login can tell what another app declares for an enum or a field.
    pub(crate) fn note_declared(&self) {
        self.declared.set(true);
    }

    /// AL code calls `id` (`None`: a DotNet member).
    #[inline]
    pub(crate) fn note_builtin(&self, id: Option<BuiltinId>) {
        if self.on.get() {
            if !id.is_some_and(builtin_listed) {
                self.note_other();
            }
            if id.is_some_and(names_declared) {
                self.note_declared();
            }
        }
    }

    /// AL code reads the computed table `kind`.
    #[inline]
    pub(crate) fn note_table(&self, kind: Virtual) {
        if self.on.get() && !table_listed(kind) {
            self.other.set(true);
        }
    }
}

impl Session {
    /// The login of this session starts: what it touches is noted until [`Session::end_login_touched`].
    pub fn watch_login_touched(&mut self) {
        let touched = &self.events.event_stats.login_touched;
        touched.on.set(true);
        touched.other.set(false);
        touched.declared.set(false);
        touched.met.clear();
    }

    pub(crate) fn end_login_touched(&mut self) {
        self.events.event_stats.login_touched.on.set(false);
    }

    /// Whether this session's login read or changed what is neither compared nor handed on to the next login.
    pub fn login_touched_other(&self) -> bool {
        self.events.event_stats.login_touched.other.get()
    }

    /// Whether this session's login called a method that can tell a value an app adds to an enum, or a property it changes of
    /// a field.
    pub fn login_names_declared(&self) -> bool {
        self.events.event_stats.login_touched.declared.get()
    }
}

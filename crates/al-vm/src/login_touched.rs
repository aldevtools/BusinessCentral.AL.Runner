//! What a login reads or changes besides the data that al-testrun `runtime/login_settled.rs` compares between logins and
//! hands on to the next one (al-runner issue 12677, assumption `partner-login-isolated-storage`).
//!
//! The state of the session and of the server is open ended (row version counter, scheduled tasks, encryption key, media
//! store, files, application areas, ...), so this is an allowlist: every AL builtin and DotNet member
//! (`Session::note_builtin_call`) and every read of a computed platform table (`platform::Providers::kind`) that is not
//! listed here is noted, also one that is added later. Listed is what works on values, on rows, number sequences and
//! isolated storage (compared), on the manual bindings (compared), or reads who and when the session is.
//!
//! Entry points: [`LoginTouched::note_builtin`], [`LoginTouched::note_table`], `Session::login_touched_other`.

use crate::Session;
use al_builtins::builtin_id::BuiltinId;
use al_builtins::platform::Virtual;
use std::cell::{Cell, RefCell};

/// Classes whose methods work on the values they are called on and given.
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
    "Enum",
    "ErrorInfo",
    "FieldRef",
    "Guid",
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
    "ModuleInfo",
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
    "CurrentKeyIndex",
    "Delete",
    "DeleteAll",
    "Duplicate",
    "Field",
    "FieldCount",
    "FieldError",
    "FieldErrorComputed",
    "FieldErrorConstant",
    "FieldExist",
    "FieldIndex",
    "FullyQualifiedName",
    "GetTable",
    "GetTableVariant",
    "Insert",
    "IsDirty",
    "KeyCount",
    "KeyIndex",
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
    "SetBaseLoadFields",
    "SetCurrFieldNo",
    "SetFilterFieldRefValue",
    "SetFilterText",
    "SetFilterVariant",
    "SetPosition",
    "SetRangeFieldRefValue",
    "SetRangeText",
    "SetRangeVariant",
    "SetRangeVariantFieldRefValue",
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

/// Whether a login that calls `id` stays within what is compared. `System.CreateGuid`: equal logins draw equal Guids
/// (`Session::set_time`). Telemetry reaches no AL code.
fn builtin_listed(id: BuiltinId) -> bool {
    let base = id.written_base();
    let (class, _) = base.name().split_once('.').unwrap_or(("", base.name()));
    let method = base.method();
    if crate::effects::plain_builtin(id) || VALUES.contains(&class) || COMPARED.contains(&class) {
        return true;
    }
    match class {
        "Record" | "RecordRef" => ROWS.contains(&method) || crate::effects::PLAIN_RECORD.contains(&method),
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
        "Dialog" => method == "Error",
        "Database" => matches!(
            method,
            "Commit" | "CompanyName" | "SelectLatestVersion" | "SessionId" | "TenantId" | "UserId"
        ),
        "NavApp" => matches!(
            method,
            "GetCallerModuleInfo" | "GetCurrentModuleInfo" | "GetModuleInfo" | "GetResource" | "GetResourceAsText"
        ),
        "Session" => matches!(
            method,
            "BindSubscription"
                | "CurrentClientType"
                | "CurrentExecutionMode"
                | "DefaultClientType"
                | "GetCurrentModuleExecutionContext"
                | "GetExecutionContext"
                | "GetModuleExecutionContext"
                | "LogMessage"
                | "UnbindSubscription"
        ),
        _ => false,
    }
}

/// Whether the rows of `kind` follow the program, the target and the rows of the database only.
fn table_listed(kind: Virtual) -> bool {
    matches!(
        kind,
        Virtual::Integer
            | Virtual::Date
            | Virtual::AllObj
            | Virtual::AllObjWithCaption
            | Virtual::CodeunitMetadata
            | Virtual::TableMetadata
            | Virtual::Field
            | Virtual::Key
            | Virtual::FeatureKey
            | Virtual::PageMetadata
            | Virtual::PageControlField
            | Virtual::WindowsLanguage
            | Virtual::LanguageSelection
            | Virtual::NavAppInstalledApp
            | Virtual::MetadataPermissionSet
            | Virtual::PermissionSet
            | Virtual::PermissionSetAssignable
            | Virtual::AggregatePermissionSet
            | Virtual::MetadataPermission
            | Virtual::ExpandedPermission
            | Virtual::Permission
            | Virtual::ReportMetadata
            | Virtual::TableRelations
    )
}

/// What the login that runs touched and this module does not list. Shared with the platform tables (`EventStats`).
#[derive(Default)]
pub(crate) struct LoginTouched {
    on: Cell<bool>,
    other: RefCell<Option<String>>,
}

impl LoginTouched {
    /// AL code calls `id` (`None`: a DotNet member).
    #[inline]
    pub(crate) fn note_builtin(&self, id: Option<BuiltinId>) {
        if self.on.get() && !id.is_some_and(builtin_listed) {
            self.note(|| id.map_or("a DotNet member".to_string(), |id| id.written_base().name().to_string()));
        }
    }

    /// AL code reads the computed table `kind`.
    #[inline]
    pub(crate) fn note_table(&self, kind: Virtual) {
        if self.on.get() && !table_listed(kind) {
            self.note(|| format!("the platform table {kind:?}"));
        }
    }

    fn note(&self, what: impl FnOnce() -> String) {
        self.other.borrow_mut().get_or_insert_with(what);
    }
}

impl Session {
    /// The login of this session starts: what it touches is noted until [`Session::end_login_touched`].
    pub fn watch_login_touched(&mut self) {
        self.events.event_stats.login_touched.on.set(true);
    }

    pub(crate) fn end_login_touched(&mut self) {
        self.events.event_stats.login_touched.on.set(false);
    }

    /// The first thing this session's login read or changed that is neither compared nor handed on to the next login.
    pub fn login_touched_other(&self) -> Option<String> {
        self.events.event_stats.login_touched.other.borrow().clone()
    }
}

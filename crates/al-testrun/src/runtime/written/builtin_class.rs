//! What a builtin call can change that a later test of the codeunit reads, as a [`Class`] the reach walk
//! (`written.rs`, `Rec::builtin`) turns into tables, globals and session state. The list is closed (al-runner issue
//! 8773): a builtin it does not name is [`Class::Unlisted`], which the walk counts as `state::OTHER` (what the analysis
//! does not follow), and the test `every_builtin_has_a_class` fails for an id of the generated table
//! (`al_builtins::builtin_ids`) that has no class. A new builtin is classified here before it lands; a kind whose arm ends in
//! a catch-all also names the method in `builtin_class/methods.rs`.
//!
//! The tables a builtin writes without a record of that table are the platform tables the VM writes for it:
//! `TaskScheduler` the Scheduled Task table (al-vm `tasks.rs`, pinned by corpus:"W6 TaskScheduler Probe" and
//! corpus:"LT PlT TaskScheduler"), the record link methods the Record Link table (al-vm
//! `platform/links.rs`). `Truncate` deletes every row of its table without triggers or events (al-vm `autoinc.rs`,
//! corpus:"LT P163 Truncate Guards"/P163_Truncate_TableOtherRecordsRead#'rows_after_truncate' `rows_after_truncate`; a table with a delete event subscriber refuses the call,
//! corpus:"Test Record Truncate Guards"/Truncate_TableWithDeleteEventSubscriber_IsRefused).

use super::state;

mod methods;

/// What a builtin call can change, before the walk looks at its receiver and arguments.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Class {
    /// Changes nothing a later test reads: it works on values, reads, or changes only the variable it is called on
    /// (what running a page, report or codeunit variable reaches is in the slot of that variable).
    Neutral,
    /// Reads and writes these bits of session state.
    State { reads: u16, writes: u16 },
    /// A record operation (bits of `ops`) on the receiver's table, with the triggers it runs.
    RecordOp(u8),
    /// `Truncate` on a record: deletes the rows of the receiver's table without triggers or events.
    RecordTruncate,
    /// A `RecordRef` or `FieldRef` method: it may read any table; a record operation (bits of `ops`) may write any.
    RecordRefOp(u8),
    /// `Truncate` on a `RecordRef`: deletes the rows of a table not known statically, without triggers or events.
    RecordRefTruncate,
    /// A `KeyRef` method: it may read any table.
    ReadsAny,
    /// A record link method that changes the Record Link table; `insert` when it can add a row.
    LinkWrite { insert: bool, recordref: bool },
    /// `HasLinks`: reads the Record Link table.
    LinkRead { recordref: bool },
    /// Writes a table not known statically (media import, `DataTransfer`, archive data).
    WritesAnyTable,
    /// `Media.ImportFile` or `MediaSet.ImportFile`: reads a file and writes a table not known statically (the media).
    ImportsFile,
    /// Runs the object of this kind whose id is the first argument; `files` for a report's `SaveAs`, `imports` for an
    /// xmlport.
    RunById {
        kind: al_ir::ObjKind,
        files: bool,
        imports: bool,
    },
    /// A method on a codeunit variable: runs that codeunit.
    CodeunitVar,
    /// A method on a report or xmlport variable; `files` for a `SaveAs`, `imports` for an xmlport.
    ReportOrXmlportVar { files: bool, imports: bool },
    /// `Format`, `StrSubstNo`, `Message` or `Error`: a `DotNet` argument is formatted by a call into the object.
    FormatsArguments,
    /// `ClearAll`: clears every global of the object.
    ClearAll,
    /// `StartSession`: runs the codeunit whose id is the second argument.
    StartSession,
    /// A `TaskScheduler` method: what the analysis does not follow (the task), and the Scheduled Task table it reads
    /// (`write` when it changes it, `insert` when it can add a row).
    Task { write: bool, insert: bool },
    /// Not in this list: counted as what the analysis does not follow.
    Unlisted,
}

/// Kinds whose every method works on values or handles, or on the page, report or test page instance it is called on.
const NEUTRAL_KINDS: &[&str] = &[
    "AgentUtilities",
    "Base64Convert",
    "BigInteger",
    "BigText",
    "Boolean",
    "Byte",
    "CompanyProperty",
    "Cookie",
    "DataSourceContext",
    "Date",
    "DateTime",
    "Debugger",
    "Decimal",
    "Dialog",
    "Dictionary",
    "Duration",
    "Enum",
    "ErrorInfo",
    "FeatureAccessManagement",
    "FilterPageBuilder",
    "Guid",
    "HttpContent",
    "HttpHeaders",
    "HttpRequestMessage",
    "HttpResponseMessage",
    "InStream",
    "Integer",
    "Interface",
    "JsonArray",
    "JsonObject",
    "JsonToken",
    "JsonValue",
    "Label",
    "List",
    "MCPUtilities",
    "ModuleDependencyInfo",
    "ModuleInfo",
    "Notification",
    "OutStream",
    "ProductName",
    "RecordId",
    "RequestPage",
    "SecretText",
    "SessionInformation",
    "TestAction",
    "TestField",
    "TestFilter",
    "TestHandlerContext",
    "TestHttpRequestMessage",
    "TestHttpResponseMessage",
    "TestPage",
    "TestPart",
    "TestRequestPage",
    "Text",
    "TextBuilder",
    "TextConst",
    "Time",
    "Variant",
    "Version",
    "WebServiceActionContext",
    "XmlAttribute",
    "XmlAttributeCollection",
    "XmlCData",
    "XmlComment",
    "XmlDeclaration",
    "XmlDocument",
    "XmlDocumentType",
    "XmlElement",
    "XmlNameTable",
    "XmlNamespaceManager",
    "XmlNode",
    "XmlNodeList",
    "XmlProcessingInstruction",
    "XmlReadOptions",
    "XmlText",
    "XmlWriteOptions",
];

/// Record methods that read the database or change only the record variable they are called on.
const NEUTRAL_RECORD: &[&str] = &[
    "AddLoadFields",
    "AreFieldsLoaded",
    "Ascending",
    "CalcFields",
    "CalcSums",
    "ChangeCompany",
    "ClearMarks",
    "Consistent",
    "Copy",
    "CopyFilter",
    "CopyFilters",
    "Count",
    "CountApprox",
    "CurrentCompany",
    "CurrentKey",
    "CurrFieldNo",
    "FieldActive",
    "FieldCaption",
    "FieldError",
    "FieldErrorComputed",
    "FieldErrorConstant",
    "FieldName",
    "FieldNo",
    "FilterGroup",
    "Find",
    "FindFirst",
    "FindLast",
    "FindSet",
    "FullyQualifiedName",
    "Get",
    "GetAscending",
    "GetBySystemId",
    "GetFilter",
    "GetFilters",
    "GetPosition",
    "GetRangeMax",
    "GetRangeMin",
    "GetView",
    "HasFilter",
    "Init",
    "IsDirty",
    "IsEmpty",
    "IsTemporary",
    "LoadFields",
    "LockTable",
    "Mark",
    "MarkedOnly",
    "Next",
    "ReadConsistency",
    "ReadIsolation",
    "ReadPermission",
    "RecordId",
    "RecordLevelLocking",
    "Relation",
    "Reset",
    "SecurityFiltering",
    "SetAscending",
    "SetAutoCalcFields",
    "SetBaseLoadFields",
    "SetCurrentKey",
    "SetCurrFieldNo",
    "SetFilter",
    "SetFilterVariant",
    "SetLoadFields",
    "SetPermissionFilter",
    "SetPosition",
    "SetRange",
    "SetRangeFieldRefValue",
    "SetRangeVariant",
    "SetRangeVariantFieldRefValue",
    "SetRecFilter",
    "SetView",
    "TableCaption",
    "TableName",
    "TestField",
    "TransferFields",
    "ValidateVariant",
    "WritePermission",
];

/// `System` methods that read their arguments, the clock or the session, or write only a `var` argument.
const NEUTRAL_SYSTEM: &[&str] = &[
    "Abs",
    "AbsFieldValue",
    "ApplicationPath",
    "ArrayLen",
    "AutoFormatWriterGuard",
    "CalcDate",
    "CanLoadType",
    "CaptionClassTranslate",
    "Clear",
    "ClearCollectedErrors",
    "ClearLastError",
    "ClearWithEventsTimer",
    "ClosingDate",
    "CompressArray",
    "CopyArray",
    "CopyStream",
    "CreateDateTime",
    "CreateGuid",
    "CurrentDateTime",
    "Date2DMY",
    "Date2DWY",
    "DaTi2Variant",
    "Decrypt",
    "DMY2Date",
    "DT2Date",
    "DT2Time",
    "DWY2Date",
    "Encrypt",
    "EncryptionEnabled",
    "EncryptionKeyExists",
    "Evaluate",
    "EvaluateBounded",
    "EvaluateDateVariable",
    "EvaluateEnumField",
    "EvaluateEnumVariable",
    "EvaluateIsolationLevelVariable",
    "EvaluateMemberlessVarOption",
    "EvaluateMemberlessVarOptionElement",
    "EvaluateOptionField",
    "EvaluateVariableOption",
    "ExportEncryptionKey",
    "ExportObjects",
    "FormatAutoFormatField",
    "FormatDecimalField",
    "FormatOptionColumn",
    "FormatVariant",
    "FromIsolationLevel",
    "GetCollectedErrors",
    "GetDocumentUrl",
    "GetDotNetType",
    "GetLastErrorCallStack",
    "GetLastErrorCode",
    "GetLastErrorObject",
    "GetLastErrorText",
    "GetUrl",
    "GlobalLanguage",
    "GuiAllowed",
    "HasCollectedErrors",
    "Hyperlink",
    "ImportStreamWithUrlAccess",
    "IsCollectingErrors",
    "IsNull",
    "IsNullGuid",
    "IsServiceTier",
    "NormalDate",
    "OptionCaptionML",
    "Power",
    "Round",
    "RoundDateTime",
    "Sleep",
    "TemporaryPath",
    "TextConstText",
    "Time",
    "Today",
    "TranslatedText",
    "Variant2Date",
    "Variant2Time",
    "WindowsLanguage",
    "WorkDate",
];

/// `System` methods that change what the analysis does not follow (encryption keys, objects, code coverage).
const OTHER_SYSTEM: &[&str] = &[
    "CreateEncryptionKey",
    "DeleteEncryptionKey",
    "ImportEncryptionKey",
    "ImportObjects",
    "CodeCoverageLoad",
    "CodeCoverageLog",
    "CodeCoverageInclude",
    "CodeCoverageRefresh",
];

/// `RecordRef` methods that are no record operation: they read, or bind or change only the RecordRef.
const REF_ONLY_RECORDREF: &[&str] = &[
    "AddLoadFields",
    "AreFieldsLoaded",
    "Ascending",
    "Caption",
    "ChangeCompany",
    "ClearMarks",
    "Close",
    "Copy",
    "Count",
    "CountApprox",
    "CurrentCompany",
    "CurrentKey",
    "CurrentKeyIndex",
    "Duplicate",
    "Field",
    "FieldCount",
    "FieldExist",
    "FieldIndex",
    "FilterGroup",
    "Find",
    "FindFirst",
    "FindLast",
    "FindSet",
    "FullyQualifiedName",
    "Get",
    "GetBySystemId",
    "GetFilters",
    "GetPosition",
    "GetTable",
    "GetTableVariant",
    "GetView",
    "HasFilter",
    "Init",
    "IsDirty",
    "IsEmpty",
    "IsTemporary",
    "KeyCount",
    "KeyIndex",
    "LoadFields",
    "LockTable",
    "Mark",
    "MarkedOnly",
    "Name",
    "Next",
    "Number",
    "Open",
    "ReadConsistency",
    "ReadIsolation",
    "ReadPermission",
    "RecordId",
    "RecordLevelLocking",
    "Reset",
    "SecurityFiltering",
    "SetAutoCalcFields",
    "SetLoadFields",
    "SetPermissionFilter",
    "SetPosition",
    "SetRecFilter",
    "SetTable",
    "SetView",
    "SystemCreatedAtNo",
    "SystemCreatedByNo",
    "SystemIdNo",
    "SystemModifiedAtNo",
    "SystemModifiedByNo",
    "WritePermission",
];

/// `Database` methods that change what the analysis does not follow.
const OTHER_DATABASE: &[&str] = &[
    "ChangeUserPassword",
    "SetUserPassword",
    "CopyCompany",
    "ImportData",
    "ExportData",
    "AlterKey",
    "RegisterTableConnection",
    "UnregisterTableConnection",
    "SetDefaultTableConnection",
];

/// `Database` methods that read the session or the database, or commit (the database is a table fact).
const NEUTRAL_DATABASE: &[&str] = &[
    "CheckLicenseFile",
    "Commit",
    "CompanyName",
    "DataFileInformation",
    "GetDefaultTableConnection",
    "HasTableConnection",
    "IsInWriteTransaction",
    "LastUsedRowVersion",
    "LockTimeoutDuration",
    "MinimumActiveRowVersion",
    "SelectLatestVersion",
    "SerialNumber",
    "ServiceInstanceId",
    "SessionId",
    "SID",
    "TenantId",
    "UserId",
    "UserSecurityId",
];

/// `Session` methods that read the session or send telemetry.
const NEUTRAL_SESSION: &[&str] = &[
    "ApplicationArea",
    "ApplicationIdentifier",
    "CurrentClientType",
    "CurrentExecutionMode",
    "DefaultClientType",
    "EnableVerboseTelemetry",
    "GetCurrentModuleExecutionContext",
    "GetExecutionContext",
    "GetModuleExecutionContext",
    "IsSessionActive",
    "LogAuditMessage",
    "LogMessage",
    "LogSecurityAudit",
    "SendTraceTag",
    "StopSession",
];

/// `NavApp` methods that read the app, its resources or archive.
const NEUTRAL_NAVAPP: &[&str] = &[
    "GetArchiveRecordRef",
    "GetArchiveVersion",
    "GetCallerCallstackModuleInfos",
    "GetCallerModuleInfo",
    "GetCallstackModuleInfos",
    "GetCurrentModuleInfo",
    "GetModuleInfo",
    "GetResource",
    "GetResourceAsJson",
    "GetResourceAsText",
    "IsEntitled",
    "IsInstalling",
    "IsUnlicensed",
    "ListResources",
];

/// Pure builtins, as `(kind, methods)`: each reads and writes only its arguments, the variable it is called on and the
/// rows of that variable's table (which the reach's table facts carry), and no session, environment, clock, user or
/// client state (no language, format region, WorkDate, time zone or captions), but the row's own system audit fields
/// (the time and user of an `Insert`, `Modify`, `ModifyAll` or `Rename`, which match the test's). `SetFilter` and
/// `SetView` are not in it: a Date filter resolves `w` and `t` from WorkDate and the clock. A closed allow-list: the reach walk notes
/// every builtin outside it in `ReachFacts::impure_builtins` (review of PR 9925, round 5).
const PURE: &[(&str, &[&str])] = &[
    ("Codeunit", &["Run"]),
    ("Date", &["Day", "DayOfWeek", "Month", "WeekNo", "Year"]),
    (
        "Dictionary",
        &["Add", "ContainsKey", "Count", "Get", "Keys", "Remove", "Set", "Values"],
    ),
    (
        "List",
        &[
            "Add",
            "AddRange",
            "Contains",
            "Count",
            "Get",
            "GetRange",
            "IndexOf",
            "Insert",
            "LastIndexOf",
            "Remove",
            "RemoveAt",
            "RemoveRange",
            "Reverse",
            "Set",
        ],
    ),
    (
        "Record",
        &[
            "AddLoadFields",
            "AreFieldsLoaded",
            "Ascending",
            "CalcFields",
            "CalcSums",
            "ClearMarks",
            "Copy",
            "CopyFilter",
            "CopyFilters",
            "Count",
            "Delete",
            "DeleteAll",
            "FieldNo",
            "FilterGroup",
            "Find",
            "FindFirst",
            "FindLast",
            "FindSet",
            "Get",
            "GetBySystemId",
            "GetFilter",
            "GetFilters",
            "GetPosition",
            "GetRangeMax",
            "GetRangeMin",
            "GetView",
            "HasFilter",
            "Init",
            "Insert",
            "IsDirty",
            "IsEmpty",
            "IsTemporary",
            "LoadFields",
            "Mark",
            "MarkedOnly",
            "Modify",
            "ModifyAll",
            "Next",
            "RecordId",
            "Rename",
            "Reset",
            "SetAscending",
            "SetAutoCalcFields",
            "SetCurrentKey",
            "SetLoadFields",
            "SetPosition",
            "SetRange",
            "SetRecFilter",
            "TestField",
            "TransferFields",
            "Validate",
        ],
    ),
    (
        "System",
        &[
            "Abs",
            "ArrayLen",
            "Clear",
            "ClosingDate",
            "CompressArray",
            "CopyArray",
            "Date2DMY",
            "Date2DWY",
            "DMY2Date",
            "DWY2Date",
            "IsNull",
            "IsNullGuid",
            "NormalDate",
            "Power",
            "Round",
            "Variant2Date",
            "Variant2Time",
        ],
    ),
    (
        "Text",
        &[
            "Contains",
            "ConvertStr",
            "CopyStr",
            "DelChr",
            "DelStr",
            "EndsWith",
            "IncStr",
            "IndexOf",
            "IndexOfAny",
            "InsStr",
            "LastIndexOf",
            "MaxStrLen",
            "MaxStrLenOfVarParameter",
            "PadLeft",
            "PadRight",
            "PadStr",
            "Remove",
            "Replace",
            "SelectStr",
            "Split",
            "StartsWith",
            "StrCheckSum",
            "StrLen",
            "StrPos",
            "Substring",
            "Trim",
            "TrimEnd",
            "TrimStart",
        ],
    ),
    (
        "TextBuilder",
        &[
            "Append",
            "AppendLine",
            "Capacity",
            "Clear",
            "EnsureCapacity",
            "Insert",
            "Length",
            "MaxCapacity",
            "Remove",
            "Replace",
            "ToText",
        ],
    ),
    ("Time", &["Hour", "Millisecond", "Minute", "Second"]),
];

/// Whether builtin `kind.method` is in [`PURE`].
pub(super) fn pure(kind: &str, method: &str) -> bool {
    PURE.iter().any(|(k, methods)| *k == kind && methods.contains(&method))
}

/// The class of builtin `kind.method`. `has_args`: the call has arguments; `has_receiver`: it is called on a variable.
pub(super) fn class(kind: &str, method: &str, has_args: bool, has_receiver: bool) -> Class {
    use Class::*;
    use state::*;
    let state = |reads: u16, writes: u16| State { reads, writes };
    let listed = |list: &[&str]| list.contains(&method);
    if methods::names(kind, method) == Some(false) {
        return Unlisted;
    }
    match kind {
        _ if NEUTRAL_KINDS.contains(&kind) => Neutral,
        "Record" | "RecordRef" => {
            let recordref = kind == "RecordRef";
            match method {
                "AddLink" | "CopyLinks" => LinkWrite {
                    insert: true,
                    recordref,
                },
                "DeleteLink" | "DeleteLinks" => LinkWrite {
                    insert: false,
                    recordref,
                },
                "HasLinks" => LinkRead { recordref },
                "Truncate" if recordref => RecordRefTruncate,
                "Truncate" => RecordTruncate,
                _ if super::ops::of(method) != 0 && recordref => RecordRefOp(super::ops::of(method)),
                _ if super::ops::of(method) != 0 => RecordOp(super::ops::of(method)),
                _ if recordref && listed(REF_ONLY_RECORDREF) => RecordRefOp(0),
                _ if !recordref && listed(NEUTRAL_RECORD) => Neutral,
                _ => Unlisted,
            }
        }
        "FieldRef" => RecordRefOp(super::ops::of(method)),
        "KeyRef" => ReadsAny,
        // `ExportFile` writes files and `ImportFile` reads one, as `File` does (al-builtins `media.rs` `set_export_file`,
        // `import_file_bytes`; corpus:"LT S Media Files"/Media_ImportFile_ExportFile Media, corpus:"LT S Media Files"/MediaSet_ImportFile_ExportFile MediaSet).
        "Media" | "MediaSet" if method == "ExportFile" => state(FILES, FILES),
        "Media" | "MediaSet" if method == "ImportFile" => ImportsFile,
        "Media" | "MediaSet" if method == "ImportStream" || matches!(method, "Insert" | "Remove") => WritesAnyTable,
        "Media" | "MediaSet" => Neutral,
        "DataTransfer" => WritesAnyTable,
        "NavApp" if matches!(method, "DeleteArchiveData" | "RestoreArchiveData" | "LoadPackageData") => WritesAnyTable,
        "NavApp" if listed(NEUTRAL_NAVAPP) => Neutral,
        "Codeunit" | "Report" | "Page" | "Xmlport" | "Query"
            if !has_receiver
                && (method.starts_with("Run")
                    || method.starts_with("SaveAs")
                    || matches!(method, "Execute" | "Print" | "Import" | "Export" | "Open")) =>
        {
            let kind = match kind {
                "Codeunit" => al_ir::ObjKind::Codeunit,
                "Report" => al_ir::ObjKind::Report,
                "Page" => al_ir::ObjKind::Page,
                "Xmlport" => al_ir::ObjKind::XmlPort,
                _ => al_ir::ObjKind::Query,
            };
            RunById {
                kind,
                files: kind == al_ir::ObjKind::Report && method.starts_with("SaveAs"),
                imports: kind == al_ir::ObjKind::XmlPort,
            }
        }
        "Codeunit" => CodeunitVar,
        "Report" | "Xmlport" => ReportOrXmlportVar {
            files: method.starts_with("SaveAs"),
            imports: kind == "Xmlport",
        },
        // A page or query variable: what it runs or reads is in its slot.
        "Page" | "Query" => Neutral,
        "System" => match method {
            "Randomize" if has_args => state(0, RANDOM | RANDOM_SEED),
            "Random" | "Randomize" => state(0, RANDOM),
            "WorkDate" if has_args => state(0, WORK_DATE),
            "GlobalLanguage" if has_args => state(0, LANGUAGE),
            "Format" | "StrSubstNo" | "Message" | "Error" => FormatsArguments,
            "ClearAll" => ClearAll,
            _ if listed(OTHER_SYSTEM) => state(0, OTHER),
            _ if listed(NEUTRAL_SYSTEM) => Neutral,
            _ => Unlisted,
        },
        "Session" => match method {
            "BindSubscription" | "UnbindSubscription" => state(0, BINDING),
            "StartSession" => StartSession,
            "SetDocumentServiceToken" => state(0, OTHER),
            _ if listed(NEUTRAL_SESSION) => Neutral,
            _ => Unlisted,
        },
        "SessionSettings" if method == "RequestSessionUpdate" => state(0, LANGUAGE),
        "SessionSettings" => Neutral,
        "NumberSequence" if matches!(method, "Exists" | "Current") => state(NUMBER_SEQUENCE, 0),
        "NumberSequence" => state(NUMBER_SEQUENCE, NUMBER_SEQUENCE),
        "IsolatedStorage" if matches!(method, "Get" | "Contains") => state(ISOLATED_STORAGE, 0),
        "IsolatedStorage" => state(ISOLATED_STORAGE, ISOLATED_STORAGE),
        "File" | "FileUpload" => state(FILES, FILES),
        // A Blob's Import reads a file through the host file system and its Export writes one (al-builtins `stream.rs`
        // `blob_import`, corpus:"LT O Blob File"/O_Blob_ExportImport_RoundTrip), as `File` does.
        "Blob" if matches!(method, "Export" | "Import") => state(FILES, FILES),
        "Blob" => Neutral,
        "Database" if listed(OTHER_DATABASE) || method == "LockTimeout" && has_args => state(0, OTHER),
        "Database" if method == "CurrentTransactionType" && has_args => state(0, TRANSACTION_TYPE),
        "Database" if method == "CurrentTransactionType" => state(TRANSACTION_TYPE, 0),
        "Database" if listed(NEUTRAL_DATABASE) || method == "LockTimeout" => Neutral,
        "TaskScheduler" => Task {
            write: matches!(method, "CreateTask" | "CancelTask" | "SetTaskReady"),
            insert: method == "CreateTask",
        },
        "HttpClient" => state(HTTP, HTTP),
        _ => Unlisted,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Every id of the generated builtin table has a class in every call form (al-runner issue 8773). A failure names
    /// the ids: classify each in this file. The gate of `methods.rs` can only answer `Unlisted`, so this test also shows
    /// that every id keeps the class the arms give it.
    #[test]
    fn every_builtin_has_a_class() {
        let mut unlisted: Vec<&str> = al_builtins::builtin_id::BuiltinId::all()
            .filter(|id| {
                let name = id.name();
                let kind = name.split('.').next().unwrap_or("");
                let method = id.method();
                [(false, false), (false, true), (true, false), (true, true)]
                    .into_iter()
                    .any(|(a, r)| class(kind, method, a, r) == Class::Unlisted)
            })
            .map(|id| id.name())
            .collect();
        unlisted.dedup();
        assert!(unlisted.is_empty(), "builtins without a class: {unlisted:?}");
    }

    /// A builtin the list does not name counts as what the analysis does not follow, on every kind of the generated
    /// table and in every call form (Copilot review of PR 9591: `Text`, `Media`, `Page`, `SessionSettings` and `Blob`
    /// classed any method as neutral).
    /// Every name of [`PURE`] is a builtin of the generated table, so a typo cannot hide a method.
    #[test]
    fn every_pure_builtin_exists() {
        let ids: Vec<(&str, &str)> = al_builtins::builtin_id::BuiltinId::all()
            .map(|id| (id.name().split('.').next().unwrap_or(""), id.method()))
            .collect();
        for (kind, methods) in PURE {
            for m in *methods {
                assert!(ids.contains(&(kind, m)), "{kind}.{m}");
            }
        }
    }

    #[test]
    fn an_unknown_builtin_is_unlisted() {
        assert_eq!(class("NoSuchKind", "Run", false, false), Class::Unlisted);
        let mut kinds: Vec<&str> = al_builtins::builtin_id::BuiltinId::all()
            .map(|id| id.name().split('.').next().unwrap_or(""))
            .collect();
        kinds.dedup();
        for kind in kinds {
            for (a, r) in [(false, false), (false, true), (true, false), (true, true)] {
                assert_eq!(class(kind, "NoSuchMethod", a, r), Class::Unlisted, "{kind}");
            }
        }
    }

    fn facts(
        src: &str,
        test: &str,
    ) -> (
        super::super::ReachFacts,
        super::super::ReachFacts,
        al_sema::lower::Lowered,
    ) {
        use super::super::tests::{lowered, routine};
        let l = lowered(src);
        let events = al_vm::events::Registry::build(&l.program);
        let index = super::super::ReachIndex::new(&events, &l);
        let (o, a) = routine(&l, "Tests", test);
        let a = super::super::reach_facts(&events, &l, &index, o, a);
        let b = super::super::reach_facts(&events, &l, &index, o, routine(&l, "Tests", "Reader").1);
        (a, b, l)
    }

    /// The tables (by name) the reach of test `Earlier` writes, and what it changes that test `Reader` reads.
    fn written(earlier: &str, reader: &str) -> (Vec<String>, Option<String>) {
        let src = format!(
            "table 50100 T {{ fields {{ field(1; K; Integer) {{ }} }} }}
            table 2000000068 \"Record Link\" {{ fields {{ field(1; \"Link ID\"; Integer) {{ }} }} }}
            table 2000000175 \"Scheduled Task\" {{ fields {{ field(1; ID; Guid) {{ }} }} }}
            codeunit 50104 Temp {{ }}
            codeunit 50103 Tests {{ Subtype = Test;
                [Test] procedure Earlier() var R: Record T; RR: RecordRef; begin {earlier} end;
                [Test] procedure Reader() {reader} }}"
        );
        let (a, b, l) = facts(&src, "Earlier");
        let objs = &l.program.objects;
        let names = a.writes.iter().map(|&t| objs[t as usize].name.clone()).collect();
        (names, a.changes_read_by(&b, true, false, &Default::default(), &l))
    }

    const READS_T: &str = "var R: Record T; begin R.FindFirst(); end;";

    #[test]
    fn truncate_writes_the_table_of_its_record() {
        let (tables, changed) = written("R.Truncate();", READS_T);
        assert_eq!(tables, ["T"]);
        assert!(changed.is_some());
    }

    #[test]
    fn truncate_through_a_recordref_writes_any_table() {
        let (_, changed) = written("RR.Open(50100); RR.Truncate();", READS_T);
        assert!(changed.is_some());
    }

    #[test]
    fn a_record_link_method_writes_the_record_link_table() {
        let reads_links = "var L: Record \"Record Link\"; begin L.FindFirst(); end;";
        for m in [
            "R.AddLink('x');",
            "R.DeleteLinks();",
            "R.CopyLinks(R);",
            "RR.Open(50100); RR.AddLink('x');",
        ] {
            let (tables, changed) = written(m, reads_links);
            assert_eq!(tables, ["Record Link"], "{m}");
            assert!(changed.is_some(), "{m}");
        }
        // A read of the links writes nothing.
        assert_eq!(written("if R.HasLinks() then;", reads_links), (vec![], None));
    }

    #[test]
    fn a_task_method_that_changes_a_task_writes_the_scheduled_task_table() {
        let (tables, _) = written("TaskScheduler.CreateTask(50104, 0);", READS_T);
        assert_eq!(tables, ["Scheduled Task"]);
        let (tables, _) = written("if TaskScheduler.CanCreateTask() then;", READS_T);
        assert!(tables.is_empty());
    }

    /// Review round 1 (LOW 1): only `CreateTask` can add a row ([`super::super::ReachFacts::inserts`]); `CancelTask` and
    /// `SetTaskReady` change a row that is there.
    #[test]
    fn only_create_task_inserts_a_scheduled_task() {
        let src = |earlier: &str| {
            format!(
                "table 2000000175 \"Scheduled Task\" {{ fields {{ field(1; ID; Guid) {{ }} }} }}
                codeunit 50104 Temp {{ }}
                codeunit 50103 Tests {{ Subtype = Test;
                    [Test] procedure Earlier() var G: Guid; begin {earlier} end;
                    [Test] procedure Reader() begin end; }}"
            )
        };
        let (a, _, _) = facts(&src("TaskScheduler.CreateTask(50104, 0);"), "Earlier");
        assert_eq!((a.writes.len(), a.inserts.len()), (1, 1));
        for m in ["TaskScheduler.CancelTask(G);", "TaskScheduler.SetTaskReady(G);"] {
            let (a, _, _) = facts(&src(m), "Earlier");
            assert_eq!((a.writes.len(), a.inserts.len()), (1, 0), "{m}");
        }
    }

    /// Review round 1 (LOW 2): without the Record Link table in the program the VM refuses every link method (al-vm
    /// `platform/links.rs`), so no store holds a link: a link method notes nothing, as on main.
    #[test]
    fn a_link_method_without_the_record_link_table_notes_nothing() {
        for m in ["R.AddLink('x');", "R.DeleteLinks();", "if R.HasLinks() then;"] {
            let src = format!(
                "table 50100 T {{ fields {{ field(1; K; Integer) {{ }} }} }}
                codeunit 50103 Tests {{ Subtype = Test;
                    [Test] procedure Earlier() var R: Record T; begin {m} end;
                    [Test] procedure Reader() begin end; }}"
            );
            let (a, _, _) = facts(&src, "Earlier");
            assert!(a.writes.is_empty() && !a.writes_any && !a.reads_any, "{m}");
        }
    }

    /// `Blob.Export` and `Blob.Import` compile only in an OnPrem app (al-sema `alcodes.rs`, cases 0563 and 0564), so the
    /// class is checked alone.
    #[test]
    fn a_blob_export_or_import_reads_and_writes_files() {
        for m in ["Export", "Import"] {
            let files = Class::State {
                reads: state::FILES,
                writes: state::FILES,
            };
            assert_eq!(class("Blob", m, true, true), files);
        }
    }

    /// Review round 1 (MED 2): `ExportFile` writes files and `ImportFile` reads one, as `File` and `Blob` do
    /// (corpus:"LT S Media Files"/Media_ImportFile_ExportFile, corpus:"LT S Media Files"/MediaSet_ImportFile_ExportFile). They compile only in an OnPrem app, so the class
    /// is checked alone.
    #[test]
    fn media_file_methods_read_and_write_files() {
        let files = Class::State {
            reads: state::FILES,
            writes: state::FILES,
        };
        for kind in ["Media", "MediaSet"] {
            assert_eq!(class(kind, "ExportFile", true, true), files, "{kind}");
            assert_eq!(class(kind, "ImportFile", true, true), Class::ImportsFile, "{kind}");
            assert_eq!(class(kind, "ImportStream", true, true), Class::WritesAnyTable, "{kind}");
        }
    }
}

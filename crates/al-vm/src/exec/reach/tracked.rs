//! The builtins whose every effect the reach marks follow (ADR-086 step 3, owner decision 2026-12-07), and the refusal
//! for the rest. A builtin is on the list ([`tracked`]) only when all it changes is its result, its receiver's buffer,
//! the places of its `var` arguments, the buffers of the values it takes (`reach.rs` `held`), the rows it writes (they
//! store the write marks) or the AL routines it starts (each instruction of theirs is followed on its own). Every other
//! builtin, and every .NET call, may leave a value where no mark follows it: session or platform state (WorkDate, the
//! random seed, IsolatedStorage, a number sequence, the collected errors, a file), a page, or the absence of the rows
//! a `DeleteAll` removed. A value marked with [`REFUSED_SOURCE`] that reaches one refuses the test ([`refusal`]) when
//! the test itself read a row the assumed install code wrote: main refuses that install code and does not run a test
//! that touches its tables. A test that got the value from an earlier test is one main runs: it is flagged and runs
//! on (`leak.rs` `unfollowed`). The marks of every other source keep what they did before the list (the owner's
//! limits on flagged passes hold); for them the list changes nothing.
//!
//! The list names a builtin by the type and method of its id (`BuiltinId::name`), every overload and every lowering
//! variant of the method with it; the test `every_listed_method_names_a_builtin` keeps the names real.

use al_builtins::assumptions::{Assumption, HitSet};
use al_builtins::builtin_id::BuiltinId;

/// The one source whose marks refuse at an effect that is not followed: the read of User Login in another company,
/// which main refuses (al-vm `companies.rs`).
pub(super) const REFUSED_SOURCE: Assumption = Assumption::InstallUserLoginOtherCompany;

/// The types whose every method changes only its result, its receiver's buffer, its `var` arguments and the buffers
/// it takes: values, the collections, the Json and Xml trees (`cells::cells_of` follows a node to its tree), the
/// header list, a stream on its Blob, a FieldRef and KeyRef on their record.
/// Evidence (the group, not each entry; the per-builtin conformance test of ADR-086 is not built): a collection is
/// one buffer that a `var` parameter shares and a value parameter copies (collections/RefSemantics.al:85-175), a free
/// Json or Xml node is shared with its parent and a node with a parent is copied
/// (json/TestJsonRuntimeContracts.al:218, xml/TestXmlRuntimeContracts.al:136).
const WHOLE_TYPES: &[&str] = &[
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
    "HttpHeaders",
    "InStream",
    "Integer",
    "JsonArray",
    "JsonObject",
    "JsonToken",
    "JsonValue",
    "KeyRef",
    "Label",
    "List",
    "OutStream",
    "RecordId",
    "Text",
    "TextBuilder",
    "TextConst",
    "Time",
    "Variant",
    "Version",
    "XmlAttribute",
    "XmlAttributeCollection",
    "XmlCData",
    "XmlComment",
    "XmlDeclaration",
    "XmlDocument",
    "XmlDocumentType",
    "XmlElement",
    "XmlNode",
    "XmlNodeList",
    "XmlProcessingInstruction",
    "XmlText",
];

/// The methods of a record variable that read, change the variable's own state or write rows. Not here: `Delete`,
/// `DeleteAll`, `Rename` and `Truncate` (a removed row leaves no mark behind), the links, `Consistent` and the locks.
/// Evidence (the group): `Insert`, `Modify` and `ModifyAll` change rows and nothing else
/// (errors/CuTryTests.al:61-67), the filter methods change the variable's view (record/PWFilterGroupOr.al:179).
/// `ModifyAll`, and `Modify` and `Insert` with a used result, also flag their operands (`sinks.rs`
/// `picks_rows_to_write`): the rows they leave alone carry no mark.
const RECORD: &[&str] = &[
    "AddLoadFields",
    "AreFieldsLoaded",
    "Ascending",
    "CalcFields",
    "CalcSums",
    "ChangeCompany",
    "ClearMarks",
    "Copy",
    "CopyFilter",
    "CopyFilters",
    "Count",
    "CountApprox",
    "CurrFieldNo",
    "CurrentCompany",
    "CurrentKey",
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
    "ReadIsolation",
    "ReadPermission",
    "RecordId",
    "Relation",
    "Reset",
    "SecurityFiltering",
    "SetAscending",
    "SetAutoCalcFields",
    "SetBaseLoadFields",
    "SetCurrFieldNo",
    "SetCurrentKey",
    "SetFilter",
    "SetFilterFieldRefValue",
    "SetFilterText",
    "SetFilterVariant",
    "SetLoadFields",
    "SetPermissionFilter",
    "SetPosition",
    "SetRange",
    "SetRangeFieldRefValue",
    "SetRangeText",
    "SetRangeVariant",
    "SetRangeVariantFieldRefValue",
    "SetRecFilter",
    "SetView",
    "TableCaption",
    "TableName",
    "TestField",
    "TransferFields",
    "Validate",
    "ValidateVariant",
    "WritePermission",
];

/// As [`RECORD`], for a RecordRef, with the methods that open, close and hand over its record.
/// Evidence (the group): `SetTable` and `GetTable` hand the record over as a copy
/// (recordref-fieldref/P107RecRefNames.al:176, recordref-fieldref/recordref/TestRecordRefGetSetTableContracts.al:30-60).
const RECORD_REF: &[&str] = &[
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
    "Insert",
    "IsDirty",
    "IsEmpty",
    "IsTemporary",
    "KeyCount",
    "KeyIndex",
    "LoadFields",
    "Mark",
    "MarkedOnly",
    "Modify",
    "Name",
    "Next",
    "Number",
    "Open",
    "ReadIsolation",
    "ReadPermission",
    "RecordId",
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

/// The functions that only compute, convert, copy between their arguments or read the session. Not here: the setters
/// of session state (`WorkDate`, `GlobalLanguage`, `Randomize`), the collected-error and last-error clears, the
/// encryption keys, files and links.
/// Evidence (the group): the session reads give a value and change nothing
/// (codeunits/TableNoBareSystemFunction.al:51-66).
const SYSTEM: &[&str] = &[
    "Abs",
    "AbsFieldValue",
    "ArrayLen",
    "CalcDate",
    "CaptionClassTranslate",
    "Clear",
    "ClearAll",
    "ClosingDate",
    "CompressArray",
    "CopyArray",
    "CopyStream",
    "CreateDateTime",
    "CreateGuid",
    "CurrentDateTime",
    "DMY2Date",
    "DT2Date",
    "DT2Time",
    "DWY2Date",
    "DaTi2Variant",
    "Date2DMY",
    "Date2DWY",
    "Evaluate",
    "EvaluateBounded",
    "EvaluateDateVariable",
    "EvaluateEnumField",
    "EvaluateEnumVariable",
    "EvaluateIsolationLevelVariable",
    "EvaluateLocalVariable",
    "EvaluateMemberlessVarOption",
    "EvaluateMemberlessVarOptionElement",
    "EvaluateOptionField",
    "EvaluateVariableOption",
    "Format",
    "FormatAutoFormatField",
    "FormatDecimalField",
    "FormatOptionColumn",
    "FormatRecordId",
    "FormatVariant",
    "FromIsolationLevel",
    "GetCollectedErrors",
    "GetLastErrorCallStack",
    "GetLastErrorCode",
    "GetLastErrorObject",
    "GetLastErrorText",
    "GuiAllowed",
    "HasCollectedErrors",
    "IsCollectingErrors",
    "IsNull",
    "IsNullGuid",
    "NormalDate",
    "OptionCaptionML",
    "Power",
    "Random",
    "Round",
    "RoundDateTime",
    "TextConstText",
    "Time",
    "Today",
    "TranslatedText",
    "Variant2Date",
    "Variant2Time",
];

/// The reads of the database session, and `Commit` and `SelectLatestVersion`, which change no value (a row keeps its
/// own marks).
/// Evidence: `SelectLatestVersion` twice leaves no error and no value (metadata/platform-tables/PlTDatabase.al:173-182).
const DATABASE: &[&str] = &[
    "Commit",
    "CompanyName",
    "IsInWriteTransaction",
    "SID",
    "SelectLatestVersion",
    "SerialNumber",
    "ServiceInstanceId",
    "SessionId",
    "TenantId",
    "UserId",
    "UserSecurityId",
];

/// The reads of the session, and the telemetry writers: no test can read what they log.
/// Evidence: `Session.LogMessage` returns nothing a test reads (errors/errorinfo/EnTDialogSession.al:214-216).
const SESSION: &[&str] = &[
    "CurrentClientType",
    "CurrentExecutionMode",
    "DefaultClientType",
    "GetCurrentModuleExecutionContext",
    "GetExecutionContext",
    "GetModuleExecutionContext",
    "IsSessionActive",
    "LogAuditMessage",
    "LogMessage",
    "LogSecurityAudit",
    "SendTraceTag",
];

/// A Blob's own state and the streams on it (`cells::cell_of` gives a stream its Blob); not `Export` and `Import`.
/// Evidence: a stream writes the Blob it was made on, and a copied record keeps its own Blob
/// (streams/BlobValueCopyShapes.al:252-275).
const BLOB: &[&str] = &["CreateInStream", "CreateOutStream", "HasValue", "Length", "LengthSign"];

/// `Codeunit.Run`: it starts the codeunit's OnRun, an AL routine, and hands its record back into the `var` place.
/// Evidence: the record comes back changed into the caller's variable (_fixtures/W3Fixtures.al:125-126).
const CODEUNIT: &[&str] = &["Run"];

/// The listed methods per type. The four Http rows hand out the header list of their owner (`cells::cells_of`: the
/// list is the owner's buffer).
/// Evidence for the Http rows: `GetHeaders` hands out the content's own header list (http/AyContentLength.al:15-27).
const METHODS: &[(&str, &[&str])] = &[
    ("HttpClient", &["DefaultRequestHeaders"]),
    ("HttpContent", &["GetHeaders"]),
    ("HttpRequestMessage", &["GetHeaders"]),
    ("HttpResponseMessage", &["Headers"]),
    ("Blob", BLOB),
    ("Codeunit", CODEUNIT),
    ("Database", DATABASE),
    ("Record", RECORD),
    ("RecordRef", RECORD_REF),
    ("Session", SESSION),
    ("System", SYSTEM),
];

/// The state setters whose form without an argument only reads the state. `WorkDate()` gives the session's work date,
/// whose marks the login keeps (`login_marks.rs`): the read carries them into its result and changes nothing.
/// Evidence: `Orig := WorkDate()` before a set and `WorkDate(Orig)` after it restore the date, so the read changed
/// nothing (errors/PnBDateFormat.al:273-277); neighbor rows W1 (read, followed) and W2 (set, refused) of
/// `tests/neighbors/c3-step3-reach-redesign-r1`.
const READS_WITHOUT_ARGUMENT: &[(&str, &str)] = &[("System", "WorkDate")];

/// Whether the marks follow every effect of builtin `id` called with `args` arguments (see the module comment).
pub(super) fn tracked(id: BuiltinId, args: usize) -> bool {
    let Some((ty, _)) = id.name().split_once('.') else {
        return false;
    };
    WHOLE_TYPES.contains(&ty)
        || (args == 0 && READS_WITHOUT_ARGUMENT.contains(&(ty, id.method())))
        || METHODS
            .iter()
            .any(|&(t, methods)| t == ty && methods.contains(&id.method()))
}

/// Whether `m` holds the mark of [`REFUSED_SOURCE`].
pub(super) fn refused(m: HitSet) -> bool {
    !m.is_none() && m.bits().has(REFUSED_SOURCE)
}

/// The refusal for `what`, an effect the marks do not follow: a value marked with [`REFUSED_SOURCE`] reaches it (`m`,
/// what it takes or uses), or it runs after such a value decided the test's course (`decided`). `None` for neither.
pub(super) fn refusal(m: HitSet, decided: HitSet, what: &str) -> Option<String> {
    let how = if refused(m) {
        format!("reaches {what}")
    } else if refused(decided) {
        format!("decided a jump, a check or a raise before {what} ran")
    } else {
        return None;
    };
    Some(format!(
        "a value that comes from the assumed read `{}` {how}, whose effects the assumption marks do not follow (ADR-086 step 3): the tests that read them later would pass without the flag",
        REFUSED_SOURCE.info().id
    ))
}

/// Why the tests after a test run as after a refused step: a value marked with [`REFUSED_SOURCE`] decided its course.
pub(super) fn decision() -> String {
    format!(
        "a value that comes from the assumed read `{}` decided a jump, a check or a raise of an earlier test: what that test wrote or left out after it carries no assumption mark (ADR-086 step 4 is not built)",
        REFUSED_SOURCE.info().id
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Every listed type and method names at least one builtin id, so a renamed or removed builtin cannot leave a
    /// stale name on the list.
    #[test]
    fn every_listed_method_names_a_builtin() {
        let has = |ty: &str, method: Option<&str>| {
            BuiltinId::all().any(|id| {
                id.name().split_once('.').is_some_and(|(t, _)| t == ty) && method.is_none_or(|m| id.method() == m)
            })
        };
        for ty in WHOLE_TYPES {
            assert!(has(ty, None), "no builtin of type {ty}");
        }
        for &(ty, m) in READS_WITHOUT_ARGUMENT {
            assert!(has(ty, Some(m)), "no builtin {ty}.{m}");
        }
        for (ty, methods) in METHODS {
            for m in *methods {
                assert!(has(ty, Some(m)), "no builtin {ty}.{m}");
            }
        }
    }

    /// The state setters and row removers the review of 2026-12-06 found are not on the list.
    #[test]
    fn untracked_effects_are_not_listed() {
        for name in [
            "System.WorkDate#1",
            "System.Randomize#1",
            "System.GlobalLanguage#1",
            "IsolatedStorage.Set#1",
            "NumberSequence.Insert#1",
            "Record.DeleteAll#1",
            "Record.Delete#1",
            "Record.Rename#1",
            "RecordRef.DeleteAll#1",
            "Dialog.Error#1",
            "TestField.SetValue#1",
        ] {
            let id = BuiltinId::of(name).unwrap_or_else(|| panic!("{name} is a builtin id"));
            assert!(!tracked(id, 1), "{name}");
        }
    }
}

//! Which builtin calls are of a kind the insert stretch of the committed-before-failure cells reaches
//! ([`DataAccess::unmeasured_kind_calls`](super::DataAccess::unmeasured_kind_calls), read by al-testrun
//! `isolation/failed_test.rs` `committed_after_insert`). Entry point: `of_measured_kind`.
//!
//! The stretch between `NumberSequence.Insert` and the AL `Commit()` of corpus PR 1647 (open) SqMixedAccess.al MA and of
//! corpus PR 1713 (open) SqEarlierCommit.al EA-EG reaches four kinds beside its Record writes, through
//! tests/al-language-isolation-probe/src/SqMixedAccessFixture.al: a temporary Record (TempRecord :402), session builtins
//! (Builtins :416), a Query read (QueryRead :426) and RecordRef calls (RecordRefExtra :439). A builtin on AL values alone
//! (Format there, text and number functions) reads and writes nothing a transaction holds. A Page or TestPage method is
//! judged by `page_kinds.rs` (TM edits a card between the insert and the Commit()). Corpus PR 1713, commit 73d16905c (not pushed yet),
//! SqCalledCommit.al CL (:880) runs a codeunit by id, unguarded and without a record, between them, its OnRun holding the
//! Commit() (SqCalledCommitFixture.al CommitById; whether the run is still open at the Commit() is read by al-testrun
//! `committed_after_insert` from `DataAccess::runs_begun` and `runs_ended`). Every other builtin, a DotNet call among
//! them, is a kind no cell has between the insert and the Commit() (a Report, XMLport, another Codeunit.Run,
//! IsolatedStorage, HttpClient, ...).

use al_builtins::builtin_id::{BuiltinId, ids};

/// The families whose every method is of a measured kind: Record (writes, the temporary Record), RecordRef, FieldRef,
/// KeyRef, Query, NumberSequence, and the types of AL values alone.
const FAMILIES: &[&str] = &[
    "Record",
    "RecordRef",
    "FieldRef",
    "KeyRef",
    "Query",
    "NumberSequence",
    "Text",
    "TextBuilder",
    "TextConst",
    "Label",
    "Variant",
    "List",
    "Dictionary",
    "JsonArray",
    "JsonObject",
    "JsonValue",
    "JsonToken",
    "Date",
    "Time",
    "DateTime",
    "Decimal",
    "Integer",
    "BigInteger",
    "Boolean",
    "Byte",
    "Duration",
    "Guid",
    "Enum",
    "Version",
    "BigText",
];

/// The `System` builtins on AL values alone.
const SYSTEM_VALUES: &[&str] = &[
    "Abs",
    "ArrayLen",
    "CalcDate",
    "Clear",
    "ClosingDate",
    "CompressArray",
    "CopyArray",
    "CreateDateTime",
    "CreateGuid",
    "DaTi",
    "DMY",
    "DT",
    "DWY",
    "Format",
    "FormatDecimalField",
    "FormatOptionColumn",
    "FormatVariant",
    "IsNull",
    "IsNullGuid",
    "NormalDate",
    "Power",
    "Round",
    "RoundDateTime",
    "TextConstText",
    "Variant",
];

/// Whether a call of builtin `id` with `args` operands, whose value is used (`ret_used`) or not, is of a kind the cells'
/// stretch reaches.
pub(crate) fn of_measured_kind(id: BuiltinId, args: usize, ret_used: bool) -> bool {
    // The session builtins of Builtins (SqMixedAccessFixture.al:420-421), WorkDate and GlobalLanguage as readers only, and
    // the Commit() that ends the stretch.
    let session = match id {
        ids::DATABASE_COMPANYNAME_1
        | ids::DATABASE_USERID_1
        | ids::DATABASE_USERSECURITYID_1
        | ids::DATABASE_SESSIONID_1
        | ids::SYSTEM_GUIALLOWED_1
        | ids::SYSTEM_CURRENTDATETIME_1
        | ids::SESSION_CURRENTCLIENTTYPE_1
        | ids::DATABASE_COMMIT_1 => true,
        ids::SYSTEM_WORKDATE_1 | ids::SYSTEM_GLOBALLANGUAGE_1 => args == 0,
        // CL: `Codeunit.Run(Codeunit::"LT SQC Committer")`, by id, one operand, its value not used.
        ids::CODEUNIT_RUN_3 => (args, ret_used) == (1, false),
        _ => false,
    };
    let name = id.name();
    let (family, method) = name.split_once('.').unwrap_or((name, ""));
    let method = method.split_once('#').map_or(method, |(m, _)| m);
    // A Page or TestPage method: `Session::note_page_call` counts it by `PageCallKind`.
    let page = al_builtins::pagebuiltins::REGISTRY.iter().any(|(n, _)| *n == name);
    session
        || page
        || FAMILIES.contains(&family)
        || (family == "System" && (SYSTEM_VALUES.contains(&method) || method.starts_with("Evaluate")))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_four_kinds_and_values_are_measured_and_the_rest_is_not() {
        let measured = |name: &str, args| of_measured_kind(BuiltinId::of(name).unwrap(), args, false);
        for name in [
            "Record.Insert#1",
            "RecordRef.FieldCount#1",
            "Query.Read#1",
            "Text.CopyStr#1",
            "System.Format#1",
        ] {
            assert!(measured(name, 0), "{name}");
        }
        assert!(measured("System.WorkDate#1", 0));
        assert!(measured("Page.Run#2", 0), "judged by page_kinds");
        assert!(!measured("System.WorkDate#1", 1));
        let run = BuiltinId::of("Codeunit.Run#3").unwrap();
        assert!(of_measured_kind(run, 1, false), "CL: by id, unguarded");
        assert!(!of_measured_kind(run, 2, false), "on a record");
        assert!(!of_measured_kind(run, 1, true), "guarded");
        for name in [
            "IsolatedStorage.Set#1",
            "Codeunit.Run#1",
            "Report.Run#1",
            "System.Sleep#1",
        ] {
            assert!(!measured(name, 0), "{name}");
        }
    }
}

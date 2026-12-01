//! Which builtin calls are of a kind the insert stretch of the committed-before-failure cells reaches
//! ([`DataAccess::unmeasured_kind_calls`](super::DataAccess::unmeasured_kind_calls), read by al-testrun
//! `isolation/failed_test.rs` `committed_after_insert`). Entry point: `of_measured_kind`.
//!
//! The stretch between `NumberSequence.Insert` and the AL `Commit()` of corpus PR 1647 (open) SqMixedAccess.al MA and of
//! corpus PR 1713 (open) SqEarlierCommit.al EA-EG reaches four kinds beside its Record writes, through
//! tests/al-language-isolation-probe/src/SqMixedAccessFixture.al: a temporary Record (TempRecord :402), session builtins
//! (Builtins :416), a Query read (QueryRead :426) and RecordRef calls (RecordRefExtra :439). A builtin on AL values alone
//! (Format there, text and number functions) reads and writes nothing a transaction holds. A Page or TestPage method is
//! judged by `page_kinds.rs` (TM edits a card between the insert and the Commit()). Corpus PR 1713, commit 73d16905c,
//! SqCalledCommit.al CL (:880) runs a codeunit by id, unguarded and without a record, between them, its OnRun holding the
//! Commit() (SqCalledCommitFixture.al CommitById; whether the run is still open at the Commit() is read by al-testrun
//! `committed_after_insert` from `DataAccess::runs_begun` and `runs_ended`). Every other builtin, a DotNet call among
//! them, is a kind no cell has between the insert and the Commit() (a Report, XMLport, another Codeunit.Run,
//! IsolatedStorage, HttpClient, ...).
//!
//! Every test body from that Commit() to the failed test's rollback is a second window with its own, shorter list
//! (`Measured::after_commit`,
//! [`DataAccess::unmeasured_after_commit_kind_calls`](super::DataAccess::unmeasured_after_commit_kind_calls)): the failed
//! tests of SqEarlierCommit.al EC-EF, SqTestPageAfterCommit.al TA-TM and SqCalledCommit.al CA-CR do Record writes, Page and
//! TestPage calls, an unguarded run by id on a record (CJ :710), the failed test's own Commit() (TK, CJ) and an error
//! raised with a text there, and builtins on AL values alone; a test that passes between them (EB :105) runs a codeunit
//! through a codeunit variable, guarded and without a record, then reads and clears the last error text. No session
//! builtin, RecordRef or Query call, DotNet call, other Codeunit.Run, Error of an ErrorInfo or other builtin is measured
//! there, wherever it runs (body, trigger, subscriber or handler).

use al_builtins::builtin_id::{BuiltinId, ids};

/// The families the insert stretch alone reaches (SqMixedAccessFixture.al RecordRefExtra :439, QueryRead :426).
const STRETCH_FAMILIES: &[&str] = &["RecordRef", "FieldRef", "KeyRef", "Query"];

/// The families whose every method is of a measured kind in both stretches: Record (writes, the temporary Record),
/// NumberSequence, and the types of AL values alone.
const FAMILIES: &[&str] = &[
    "Record",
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

/// Where a call of a builtin is of a kind the cells reach: between the sequence's insert and the Commit() (`stretch`), and in
/// every test body from that Commit() to the failed test's rollback (`after_commit`). A call off either list counts into
/// the matching field of [`DataAccess`](super::DataAccess) wherever it runs, in the body, a trigger, a subscriber or a
/// handler.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) struct Measured {
    pub stretch: bool,
    pub after_commit: bool,
}

impl Measured {
    pub(crate) const BOTH: Measured = Measured {
        stretch: true,
        after_commit: true,
    };
    pub(crate) const NONE: Measured = Measured {
        stretch: false,
        after_commit: false,
    };
}

/// Whether a call of builtin `id` with `args` operands, whose value is used (`ret_used`) or not, is of a kind the cells'
/// stretches reach.
pub(crate) fn of_measured_kind(id: BuiltinId, args: usize, ret_used: bool) -> Measured {
    // The session builtins of Builtins (SqMixedAccessFixture.al:420-421), WorkDate and GlobalLanguage as readers only, and
    // the Commit() that ends the stretch: no session builtin in a test body after that Commit() (EC-EF, TA-TM, CA-CR, EB
    // do Record writes, Page and TestPage calls, the runs below, a Commit() and an error there).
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
        _ => false,
    };
    // CL (SqCalledCommit.al :880, SqCalledCommitFixture.al CommitById): `Codeunit.Run(Codeunit::"LT SQC Committer")`, by
    // id, one operand, its value not used (the stretch). After the Commit(): CJ (SqCalledCommit.al :710,
    // SqCalledCommitFixture.al:53) `Codeunit.Run(Codeunit::"LT SQC Poster", Row)`, by id on a record, its value not used;
    // EB (SqEarlierCommit.al :105, EBb :137 through SqMixedAccessFixture.al RunPreview :486-488) `Ok := Engine.Run();`
    // through a codeunit variable, no record, its value used, then `GetLastErrorText()` and `ClearLastError()`.
    let (run_stretch, call_after) = match id {
        ids::CODEUNIT_RUN_3 => ((args, ret_used) == (1, false), (args, ret_used) == (2, false)),
        ids::CODEUNIT_RUN_1 => (false, (args, ret_used) == (0, true)),
        ids::SYSTEM_GETLASTERRORTEXT_1 => (false, (args, ret_used) == (0, true)),
        ids::SYSTEM_CLEARLASTERROR_1 => (false, (args, ret_used) == (0, false)),
        _ => (false, false),
    };
    // The failed tests of EC-EF, TA-TM and CA-CR raise their failure with Error('<text>') (SqEarlierCommit.al EC :226); no
    // cell raises an ErrorInfo.
    let error = matches!(
        id,
        ids::DIALOG_ERROR_2 | ids::DIALOG_ERRORCOMPUTED_1 | ids::DIALOG_ERRORCONSTANT_1 | ids::DIALOG_ERRORNOTLITERAL_1
    );
    let name = id.name();
    let (family, method) = name.split_once('.').unwrap_or((name, ""));
    let method = method.split_once('#').map_or(method, |(m, _)| m);
    // A Page or TestPage method: `Session::note_page_call` counts it by `PageCallKind`.
    let page = al_builtins::pagebuiltins::REGISTRY.iter().any(|(n, _)| *n == name);
    let values = page
        || FAMILIES.contains(&family)
        || (family == "System" && (SYSTEM_VALUES.contains(&method) || method.starts_with("Evaluate")));
    Measured {
        stretch: values || session || run_stretch || STRETCH_FAMILIES.contains(&family),
        // The failed test's own Commit() after the earlier one (SqTestPageAfterCommit.al TK, SqCalledCommit.al CJ).
        after_commit: values || call_after || error || id == ids::DATABASE_COMMIT_1,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn stretch(id: BuiltinId, args: usize, ret_used: bool) -> bool {
        of_measured_kind(id, args, ret_used).stretch
    }

    fn after_commit(id: BuiltinId, args: usize, ret_used: bool) -> bool {
        of_measured_kind(id, args, ret_used).after_commit
    }

    #[test]
    fn the_four_kinds_and_values_are_measured_and_the_rest_is_not() {
        let measured = |name: &str, args| stretch(BuiltinId::of(name).unwrap(), args, false);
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
        assert!(stretch(run, 1, false), "CL: by id, unguarded");
        assert!(!stretch(run, 2, false), "on a record");
        assert!(!stretch(run, 1, true), "guarded");
        for name in [
            "IsolatedStorage.Set#1",
            "Codeunit.Run#1",
            "Report.Run#1",
            "System.Sleep#1",
        ] {
            assert!(!measured(name, 0), "{name}");
        }
    }

    #[test]
    fn after_the_commit_only_records_pages_values_and_the_cells_runs_are_measured() {
        let after = |name: &str, args| after_commit(BuiltinId::of(name).unwrap(), args, false);
        for name in [
            "Record.Insert#1",
            "NumberSequence.Next#1",
            "Text.CopyStr#1",
            "System.Format#1",
            "Page.Run#2",
        ] {
            assert!(after(name, 0), "{name}");
        }
        for name in [
            "IsolatedStorage.Set#1",
            "Database.UserId#1",
            "System.Sleep#1",
            "RecordRef.FieldCount#1",
            "Query.Read#1",
            "System.WorkDate#1",
        ] {
            assert!(!after(name, 0), "{name}");
        }
        let run = BuiltinId::of("Codeunit.Run#3").unwrap();
        assert!(!after_commit(run, 1, true), "by id, guarded, no record: no cell");
        assert!(!after_commit(run, 1, false), "by id, unguarded, no record");
        assert!(after_commit(run, 2, false), "CJ: by id on a record, unguarded");
        assert!(!after_commit(run, 2, true), "by id on a record, guarded");
        let by_variable = BuiltinId::of("Codeunit.Run#1").unwrap();
        assert!(
            after_commit(by_variable, 0, true),
            "EB: through a variable, guarded, no record"
        );
        assert!(
            !after_commit(by_variable, 0, false),
            "through a variable, unguarded, no record"
        );
        assert!(
            !after_commit(by_variable, 1, false),
            "through a variable on a record (F4)"
        );
        assert!(
            !after_commit(by_variable, 1, true),
            "through a variable on a record, guarded"
        );
        let last_error = BuiltinId::of("System.GetLastErrorText#1").unwrap();
        assert!(after_commit(last_error, 0, true), "EB: GetLastErrorText()");
        assert!(!after_commit(
            BuiltinId::of("System.GetLastErrorText#2").unwrap(),
            1,
            true
        ));
        assert!(
            after_commit(BuiltinId::of("System.ClearLastError#1").unwrap(), 0, false),
            "EB: ClearLastError()"
        );
        assert!(
            !after_commit(BuiltinId::of("Dialog.Error#1").unwrap(), 1, false),
            "Error(ErrorInfo): no cell"
        );
        assert!(
            after_commit(BuiltinId::of("Dialog.Error#2").unwrap(), 1, false),
            "Error('<text>')"
        );
        for name in ["Codeunit.Run#1", "System.GetLastErrorText#1", "System.ClearLastError#1"] {
            let id = BuiltinId::of(name).unwrap();
            assert!(
                !stretch(id, 0, true) && !stretch(id, 0, false),
                "{name}: no cell between the insert and the Commit()"
            );
        }
    }
}

BlobCalcFieldsByStoredRow => {
    id: "blob-calcfields-by-stored-row",
    assumed: "CalcFields of a Blob field that already holds a value looks at the row stored under the record's key at that moment: the row's Blob is empty, the value in hand stays; it has content, the record gets it; there is no row, the Blob becomes a new empty one, and a stream opened before keeps the old one. It does not matter how the value came into the record (assignment, stream write, CopyStream, Variant, FieldRef, TransferFields, Validate, any native or AL writer such as XmlAttribute.WriteTo, gzip or Report.SaveAs as XML, or the whole record of another variable by `:=`, RecordRef.SetTable, Copy or TransferFields, or a record of Page.GetRecord), how often, where, or what happened between. A temporary record keeps the value only while the row holds the buffer that `Target.Field := Source` replaced: the record inserted the row with an empty Blob, and no changed key field, failed Insert, failed Codeunit.Run, Init, SetPosition, record assignment, RecordRef.SetTable or read of the row came before the value. When one of them comes after an assigned value, the row keeps that value and a later stream write reaches the record only (al-vm `records/blob_in_hand.rs`). Flagged: a CalcFields whose answer the rule changes. Not served, the answer stays as it was: a Blob the variable's own Insert or Modify saved while another variable emptied the row, also in a record that took it over; a record that a page over a temporary source table gave with GetRecord, or a value parameter whose source had its Blob calculated; a temporary row another variable saved since, or two temporary rows inserted from one record; the assigned value after a Get of the temporary row; a Blob of a report that is not rendered, of a File or of .NET.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2866 (open), tests/al-language/datatypes/record/calcfields/LTBACFLib.Codeunit.al: the 203 tests CalcFields_UnsavedBlob_* and CalcFields_SavedBlob_* of \"LT BACF Neighbors\", each for a target inserted with an empty Blob, read from an empty row, read from a row with content and never inserted, and again for a temporary record. Codeunit \"REC CalcFields Writer Tests\" (branch 11730-calcfields-writers, its own pull request): 49 tests by writer, for a write after a temporary record left its row, for Page.GetRecord and for streams on an empty Blob. All pass on a local BC.",
    awaiting: Awaiting {
        issues: &[11730],
        cases: &[
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_Plain"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_Plain_Temporary"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_ManyWrites"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_AssignedTwice"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_SourceWrittenAfterCalcFields"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_KeyOfNoRow"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_KeyChangedBefore_Temporary"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_FailedRunBefore_Temporary"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_SavedBlob_LoadedThenOtherEmpties"#,
            r#"corpus-pr2866:"LT BACF Neighbors"/CalcFields_UnsavedBlob_CalculatedTemporaryRecord_Assigned"#,
        ],
        since: "2026-12-25",
    },
}

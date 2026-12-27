RenameExtAfterRunsBeforeRelatedRows => {
    id: "rename-ext-after-runs-before-related-rows",
    assumed: "A table extension's `OnAfterRename` runs after the renamed row is written and its record links moved, and before the related rows are rewritten: inside it the new key is stored and a related row still holds the old value. A row it inserts or changes with the old value follows the rename like any other (not measured). Only a `Rename` that rewrites a related row passes through this entry. The other after triggers of a table extension are not measured and run as before.",
    tests: "No Microsoft test. al-runner issue 12232.",
    probe: "Corpus PR 2687 (open), codeunit \"WB7 Rename Cascade Tests\": Triggers_* and ExtOnAfterRename_Stored_*, measured on a local BC on 28 series, minor 5, and on 29.0.",
    awaiting: Awaiting {
        issues: &[12232],
        cases: &[r#"corpus-pr2687:"WB7 Rename Cascade Tests""#],
        since: "2026-12-27",
    },
}

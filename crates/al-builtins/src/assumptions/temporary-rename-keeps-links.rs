TemporaryRenameKeepsLinks => {
    id: "temporary-rename-keeps-links",
    assumed: "`Rename` of a temporary record does not move the Record Link rows that hold its old RecordId, also not after `ChangeCompany` on that record: the rows keep the old RecordId, in every company.",
    tests: "No Microsoft test. Found by an outside suite (issue 6924), al-runner issue 11525.",
    probe: "Corpus PR 2687 (open), codeunit WB6 Rename Company Tests: the cells Rename_HomeTemporary_Links and Rename_OtherCompany_Temporary, measured on a local BC on 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[11525],
        cases: &[r#"corpus-pr2687:"WB6 Rename Company Tests""#],
        since: "2026-12-24",
    },
}

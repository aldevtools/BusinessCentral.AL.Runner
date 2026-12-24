TemporaryRenameKeepsLinks => {
    id: "temporary-rename-keeps-links",
    assumed: "`Rename` of a temporary record (`Record` or `RecordRef`; a record marked temporary, a `TableType = Temporary` table or a page with `SourceTableTemporary`; `DataPerCompany` either way) does not move the Record Link rows that hold its old RecordId, also not after `ChangeCompany` on that record: the rows keep the old RecordId, in every company.",
    tests: "No Microsoft test. Found by an outside suite (issue 6924), al-runner issue 11525.",
    probe: "Corpus PR 2687 (open), codeunit WB6 Rename Company Tests: the cells Rename_HomeTemporary_Links, Rename_OtherCompany_Temporary, Rename_Temporary_Kinds and Rename_TemporaryPage, measured on a local BC on 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[11525],
        cases: &[r#"corpus-pr2687:"WB6 Rename Company Tests""#],
        since: "2026-12-24",
    },
}

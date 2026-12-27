RenameOtherCompanyMovesLinks => {
    id: "rename-other-company-moves-links",
    assumed: "`Rename` of a database record (`Record` or `RecordRef`) that `ChangeCompany` or `RecordRef.Open` moved to another company than the session's, whose old RecordId at least one Record Link row holds (in any company): for a per-company table the rows whose Company is the record's company move to the new RecordId, and the rows of the session's company, of another company and with a blank Company keep the old one; for a `DataPerCompany = false` table every row moves. A temporary record there with a link on its old RecordId is refused; a record with no link on its old RecordId moves nothing and does not use this entry.",
    tests: "No Microsoft test. Found by an outside suite (issue 6924), al-runner issue 11499.",
    probe: "Corpus PR 2687 (open), tests/al-language/record/Wb6RenameLinksOtherCompany.al, codeunit \"WB6 Rename Company Tests\": Rename_OtherCompany_NoLinks, _OneAddedLink, _ManyLinksEveryCompany, _TwoLinksTwice, _OnlyHomeLinks, _NoteLink, _RecordRef and Rename_SharedTable_ChangeCompany, measured on a local BC on 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[11499],
        cases: &[r#"corpus-pr2687:"WB6 Rename Company Tests""#],
        since: "2026-12-27",
    },
}

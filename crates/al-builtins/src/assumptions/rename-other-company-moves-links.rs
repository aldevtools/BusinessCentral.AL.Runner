RenameOtherCompanyMovesLinks => {
    id: "rename-other-company-moves-links",
    assumed: "`Rename` of a database record (`Record` or `RecordRef`) that `ChangeCompany` or `RecordRef.Open` moved to another company than the session's succeeds and, for a per-company table, moves to the new RecordId the Record Link rows of the old one whose Company is the record's company; the rows of the session's company, of another company and with a blank Company keep the old one. For a `DataPerCompany = false` table every row moves. With no row nothing moves. A temporary record there with no link on its old RecordId renames and moves nothing; with one it is refused.",
    tests: "No Microsoft test. Found by an outside suite (issue 6924), al-runner issue 11499.",
    probe: "Corpus PR 2687 (open), tests/al-language/record/Wb6RenameLinksOtherCompany.al, codeunit \"WB6 Rename Company Tests\": Rename_OtherCompany_NoLinks, _OneAddedLink, _ManyLinksEveryCompany, _TwoLinksTwice, _OnlyHomeLinks, _NoteLink, _RecordRef and Rename_SharedTable_ChangeCompany, measured on a local BC on 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[11499],
        cases: &[r#"corpus-pr2687:"WB6 Rename Company Tests""#],
        since: "2026-12-27",
    },
}

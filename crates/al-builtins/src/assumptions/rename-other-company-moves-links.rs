RenameOtherCompanyMovesLinks => {
    id: "rename-other-company-moves-links",
    assumed: "`Rename` of a database record (`Record` or `RecordRef`) that `ChangeCompany` or `RecordRef.Open` moved to another company than the session's succeeds and, for a per-company table, moves to the new RecordId the Record Link rows of the old one whose Company is the record's company; the rows of the session's company, of another company and with a blank Company keep the old one. For a `DataPerCompany = false` table every row moves. With no row nothing moves. The rest of the rename runs as in the session company: the related rows of the record's company and the `DataPerCompany = false` related rows follow the new key, per-company related rows of the session's company stay when the record is in another one (for a `DataPerCompany = false` record see `rename-shared-row-walks-every-company`), and the renamed row's triggers and rename events run once, with `CompanyName()` the session's company and `Rec.CurrentCompany()` the record's. Where a related row would follow and the related table has a subscriber to its modify events (rename events when its key changes), or a table extension of the renamed table has `OnAfterRename`, the rename stays refused: BC raises those events and runs that trigger before the related rows change (issues 12231, 12232). A temporary record there with no link on its old RecordId renames and moves nothing; with one it is refused.",
    tests: "No Microsoft test. Found by an outside suite (issue 6924), al-runner issue 11499.",
    probe: "Corpus PR 2687 (open), tests/al-language/record/Wb6RenameLinksOtherCompany.al, codeunit \"WB6 Rename Company Tests\": Rename_OtherCompany_NoLinks, _OneAddedLink, _ManyLinksEveryCompany, _TwoLinksTwice, _OnlyHomeLinks, _NoteLink, _RecordRef, _Temporary and Rename_SharedTable_ChangeCompany, and codeunit \"WB7 Rename Cascade Tests\": Cascade_ChangeCompany_*, Cascade_RecordRefOpen_* (related rows, triggers and events), measured on a local BC on 28 series, minor 5, the second also on 29.0.",
    awaiting: Awaiting {
        issues: &[11499],
        cases: &[
            r#"corpus-pr2687:"WB6 Rename Company Tests""#,
            r#"corpus-pr2687:"WB7 Rename Cascade Tests""#,
        ],
        since: "2026-12-27",
    },
}

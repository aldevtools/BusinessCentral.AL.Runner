PageCloseRaisesWaitingInsert => {
    id: "page-close-raises-waiting-insert",
    assumed: "A duplicate Insert in a trigger of a page's save, whose error waits, does not fail the save. TestPage.Close() raises it after everything is stored, code TestWrapped: \"One or more errors occurred while closing the page.\", two line breaks, the text of the Insert. (1) The save is the one a call on a part makes (assumption first-part-call-stores-pending-row): the call answers as it would have, later reads, moves and edits of the page go on as after any save, and the page's own reads of the rows of its parts leave the error waiting. A read of the table by the test or by a trigger raises the error before Close, which then raises nothing. An action of the page is refused (BC ends the page with a CLR exception), and so is an Insert whose value its SQL column cannot hold. (2) The save is the one TestPage.Close() of a Card, Document, ListPlus, List or Worksheet makes. Any other page type then, and an error of another kind, keep the earlier behavior.",
    tests: "No Microsoft test. Al-runner issues 11600 and 11696.",
    probe: "Corpus PR 2805 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/pages/parts/PendingRowsAtPartCall.al, codeunit \"PPH Tests\": D_Card_DUP_*, D_List_DUP_OthersValue, D_Card_NewDup_LinesValue, D_Card_SiblingDup_LinesValue, D_Card_DUP_Close, and the same cells with the error caught at Close, E_Card_DUP_*, E_Card_NewDup_LinesValue, E_Card_SiblingDup_LinesValue, E_{Document,ListPlus,List,Worksheet}_DUP_Close (standalone runs on the 28 series, minor 5, 2026-12-25).",
    awaiting: Awaiting {
        issues: &[11600, 11696],
        cases: &[r#"corpus-pr2805:"PPH Tests""#],
        since: "2026-12-25",
    },
}

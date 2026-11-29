ListNewLineExtraCodeCodedOtherRow => {
    id: "list-new-line-extra-code-coded-other-row",
    assumed: "On a List page of the page-with-code shape with other code (list-new-line-extra-code-coded), at the landing of the first SetValue: between the landing control's CurrPage.SaveRecord() and its CurrPage.Update(false), the store took exactly one write, and it modified a row of a table other than the page's that was stored before the page opened (its SystemCreatedAt is not later than the last stamp at the open), with Rec as the save left it, read again with GetBySystemId after the write or not, no row of the page's table written and nothing deleted. The Update(false) then refreshes and the later steps run as after a save with nothing written between it and the Update. An insert of another table's row there, a modify of a row stored after the open, two writes, a delete, a write of the page's table and a field of Rec set keep the refusal.",
    tests: "No Microsoft test: al-runner issue 9605 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1678 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedOtherRowModify.al, the cells :598-622, 2 tests: a codeunit modifies an existing row of another table and reads Rec again with GetBySystemId :598 (the repro of 9605), the page modifies that row only :613; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9605],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedOtherRowModify.al"],
        since: "2026-11-29",
    },
}

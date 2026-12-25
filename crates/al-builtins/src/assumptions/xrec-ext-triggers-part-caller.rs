XRecExtTriggersPartCaller => {
    id: "xrec-ext-triggers-part-caller",
    assumed: "xRec in the OnBeforeInsert, OnInsert and OnAfterInsert triggers of a table extension, and in the page's OnInsertRecord, when a ListPart with a SubPageLink on a Card or Document host inserts its new line (al-vm `pages/part_insert_xrec.rs`, `records/page_insert_xrec.rs`): Rec as it was before the control was typed whose OnValidate runs CurrPage.Update(true) or CurrPage.SaveRecord(); else the row the line was started below, the row the part held for the host row before, or the new line with only its link field, also when the part showed no row for the host row before. OnNewRecord of New() sees a blank xRec in that last case. In those insert triggers a procedure of the extension called on Rec or unqualified reads the same xRec. Its fields and Format read, also in a by-value copy. On a Card host such a part inserts a line only its page code changed, and after CurrPage.Update(true) in the OnValidate of a control it stays on the line it wrote. A List or Worksheet host, a part without SubPageLink, a temporary part and a write to that xRec are not measured and keep the earlier answer. A procedure called on Rec in a modify trigger is not part of this entry.",
    tests: "No Microsoft test. Outside report: al-runner issue 6924.",
    probe: "Corpus PR 2769 (aldevtools/BusinessCentral.AL.Language.Tests), codeunit \"TBL XPK Tests\" (XRecPartKeyLinkTests.al, XRecPartKeyLinkObjects.al), 91 cells on Card hosts. Corpus PR 2803, codeunit \"TBL QXP Tests\": the procedure calls and the Document hosts.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2769:"TBL XPK Tests""#],
        since: "2026-12-25",
    },
}

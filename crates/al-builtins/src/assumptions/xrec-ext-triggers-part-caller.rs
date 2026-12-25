XRecExtTriggersPartCaller => {
    id: "xrec-ext-triggers-part-caller",
    assumed: "xRec in the OnBeforeInsert, OnInsert and OnAfterInsert triggers of a table extension when a ListPart with a SubPageLink on a Card host inserts its new line (al-vm `pages/part_insert_xrec.rs`, `records/page_insert_xrec.rs`): Rec as it was before the control was typed whose OnValidate runs CurrPage.Update(true) or CurrPage.SaveRecord(); else the row the line was started below, the row the part held for the host row before, or the new line with only its link field. Its fields and Format read, in the trigger, in a procedure of the extension it calls unqualified and in a by-value copy. After CurrPage.Update(true) in the OnValidate of a control such a part stays on the line it wrote. A list, Document or Worksheet host, a part without SubPageLink, a temporary part, a write to that xRec and a procedure called on Rec are not measured and keep the earlier answer.",
    tests: "No Microsoft test. Outside report: al-runner issue 6924.",
    probe: "Corpus PR 2769 (aldevtools/BusinessCentral.AL.Language.Tests), codeunit \"TBL XPK Tests\" (XRecPartKeyLinkTests.al, XRecPartKeyLinkObjects.al), 91 cells, the same values on the latest minor of majors 27, 28 and 29.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2769:"TBL XPK Tests""#],
        since: "2026-12-25",
    },
}

HiddenPartUpdate => {
    id: "hidden-part-update",
    assumed: "A direct part without a source table of the top-level host that is hidden when it asks, whether it was shown before or not: its CurrPage.Update(false), Update(true) or Update(), called while an action of the host runs (from the action or from a host row trigger rerun after it), runs no trigger of the part or the host and changes no value (al-vm pages/hidden_part_update.rs `hidden_part_ask`). Served on a host the test opened with OpenView or OpenEdit, or trapped from a Page.Run with a record, without a Provider link, when no measured shape of `sourceless-part-own-update` serves the ask. Refused as before: a part visible at the ask, a Visible expression of the part or of a group around it that calls a procedure, a host CurrPage.Update or SaveRecord in the same action, RunModal, OpenNew, a control's OnValidate.",
    tests: "No Microsoft test. An outside reporter's tests of al-runner issue 10372. Each cell runs one flow with the Update and without it; Business Central's trigger traces are identical in all 26 cells on a local container (C01 to C17, H01 to H09): SetValue and action show and hide before and after the ask, literal false, a hidden group, ListPart, two parts, a part without triggers, row trigger asks, Card, Document, List and Worksheet hosts. The OpenView, OpenEdit and trapped base cells were answered on the three supported majors on corpus PR 3086.",
    probe: "testpage/parts/NoSrcPartOwnUpdate.al (codeunit 62470 TP NSU Own Update Tests), the Hidden_* cells, pages in NoSrcPartOwnUpdateSiblingsPages.al and HiddenNoSrcPartUpdatePages.al. The corpus tests of the cells C04 to C17 and H03 to H07 are pending.",
    awaiting: Awaiting {
        issues: &[10372],
        cases: &[r#"corpus-pr3086:"TP NSU Own Update Tests""#],
        since: "2026-12-30",
    },
}

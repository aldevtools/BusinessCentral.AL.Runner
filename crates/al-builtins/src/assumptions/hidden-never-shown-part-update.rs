HiddenNeverShownPartUpdate => {
    id: "hidden-never-shown-part-update",
    assumed: "A part without a source table that a Visible expression hid as its top-level host opened and that was never shown: its CurrPage.Update(false), Update(true) or Update(), called while an action of the host runs (from the action or from a host row trigger rerun after it), runs no trigger of the part or the host and the part keeps its text (al-vm pages/hidden_part_update.rs `hidden_never_shown_ask`). Served on a host the test opened with OpenView or OpenEdit, or trapped from a Page.Run with a record, without a Provider link, when no measured shape of `sourceless-part-own-update` serves the ask. Refused as before: a host CurrPage.Update or SaveRecord in the same action, a part shown inside the asking action, a part shown before, RunModal, OpenNew, a control's OnValidate.",
    tests: "No Microsoft test. An outside reporter's tests of al-runner issue 10372. The corpus cells were answered on the three supported majors on corpus PR 3086: each cell with the Update runs exactly the triggers of its control cell without one.",
    probe: "testpage/parts/NoSrcPartOwnUpdate.al (codeunit 62470 TP NSU Own Update Tests), the Hidden_* and ShownLater_* cells, pages in NoSrcPartOwnUpdateSiblingsPages.al and HiddenNoSrcPartUpdatePages.al.",
    awaiting: Awaiting {
        issues: &[10372],
        cases: &[r#"corpus-pr3086:"TP NSU Own Update Tests""#],
        since: "2026-12-30",
    },
}

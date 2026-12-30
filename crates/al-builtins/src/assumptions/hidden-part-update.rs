HiddenPartUpdate => {
    id: "hidden-part-update",
    assumed: "A direct part without a source table of the top-level host whose Visible is false when it asks, whether it was shown before (at open or later) or not: its CurrPage.Update(false), Update(true) or Update(), called while an action of the host runs (from the action or from a host row trigger rerun after it), runs no trigger of the part or the host, changes no value, keeps the host Rec's sort direction and leaves nothing a later step reads (al-vm pages/hidden_part_update.rs `hidden_part_update_does_nothing`). Served on a host the test opened with OpenView or OpenEdit, or trapped from a Page.Run with a record, also beside another part that is linked through Provider (shown or hidden, its subform shown or hidden), when no measured shape of `sourceless-part-own-update` serves the ask. Refused as before: a part visible at the ask, a Visible expression of the part or of a group around it that calls a procedure, a host CurrPage.Update or SaveRecord in the same action, RunModal, OpenNew, a control's OnValidate, an asking part that is linked through Provider itself.",
    tests: "No Microsoft test. An outside reporter's tests of al-runner issue 10372. Each cell runs one flow with the Update and without it, and Business Central's trigger traces are identical: C01 to C17 and H01 to H09 (SetValue and action show and hide before and after the ask, literal false, a hidden group, ListPart, two parts, a part without triggers, row trigger asks, Card, Document, List and Worksheet hosts), and on one local container version C101 to C103 (sort direction), C301 to C304 (part visible at open), C401 to C406 (subscriber, page extension, routes) and C505 to C507 (host Next and GoToKey after the ask). The OpenView, OpenEdit and trapped base cells were answered on the three supported majors on corpus PR 3086, as were the cells beside a part linked through Provider (OpenView and the Variant call only where a page extension adds the linked part).",
    probe: "testpage/parts/NoSrcPartOwnUpdate.al (codeunit 62470 TP NSU Own Update Tests), the Hidden_* cells, on corpus PR 3086; datatypes/page/update/HiddenNoSrcPartBesideProvider.al (codeunit 87205 HPV Tests) on corpus PR 3086 for a part linked through Provider; datatypes/page/update/SourcelessPartHostUpdate.al (codeunit 94862 USP Source-less Part Tests) on corpus PR 3098 for the round 1 cells (H02, H04 and H09 included); datatypes/page/update/SourcelessPartHostMove.al (codeunit 94866 USPM Host Move Tests) on corpus PR 3098 for C101 to C103, C301 to C304, C401 to C406 and C505 to C507.",
    awaiting: Awaiting {
        issues: &[10372],
        cases: &[
            r#"corpus-pr3086:"TP NSU Own Update Tests""#,
            r#"corpus-pr3098:"USP Source-less Part Tests""#,
            r#"corpus-pr3086:"HPV Tests""#,
            r#"corpus-pr3098:"USPM Host Move Tests""#,
        ],
        since: "2026-12-30",
    },
}

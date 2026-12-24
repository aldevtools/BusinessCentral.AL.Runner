SourcelessPartOwnUpdate => {
    id: "sourceless-part-own-update",
    assumed: "A part without a source table whose procedure, called while an action or a control's OnValidate of its top-level host runs (also from a host row trigger rerun after the action), runs CurrPage.Update(false), Update(true) or Update() keeps no view (it has no Rec), runs no trigger of the part or the host at that Update, and then shows the page globals the procedure set (al-vm pages/no_source_part_pins.rs `no_source_part_own_update`). Served on the pages of a measured cell, line for line, on the routes and from the actions or the control measured there; and, from an action only, on other pages in the shape the cells agree on (`measured_shape`): a CardPart without parts of its own and with no row or find trigger or subscriber; a host page type, source and opening route the cells measure together; the part shown when the host opened (a part shown later only on a Document after OpenEdit, or with row triggers as below); the host with no OnFindRecord, OnNextRecord or subscriber, no OnAfterGetRecord from a page extension, no OnAfterGetCurrRecord from a page extension unless it is a Document or a Card, and the ask not coming from within the host's own OnAfterGetRecord; the other parts below the host with no row or find trigger or subscriber, except a shown SubPageLink ListPart of the host whose own page declares exactly one of OnAfterGetRecord and OnAfterGetCurrRecord. With such a part, a host OnAfterGetRecord or an extension's OnAfterGetCurrRecord on a Card, served only on a Document after OpenEdit, OpenView or a trapped Page.Run with a record, and on a Card after OpenEdit (the Sib_* cells: the Update adds nothing to any trigger's log). Every other such Update is refused. A part of a part never asks to keep a view (`keep_part_view`) and keeps the path it had before.",
    tests: "No Microsoft test. The repro of al-runner issue 10340, whose evidence is the reporter's run on a Business Central container (the issue's bc-container.txt: the part shows the row's message). The corpus cells below ran green on the three supported majors in the CI of corpus PRs 1980, 2427, 2512 and 2658; in every measured shape the part's own Update logs no trigger.",
    probe: "testpage/parts/NoSrcPartOwnUpdate.al (codeunit 62470 TP NSU Own Update Tests): Update(false), Update(true) and Update() from a host action, a host control's OnValidate and a host row trigger, on List, Card, Document, ListPlus, Worksheet, NavigatePage and PageType-less hosts over a table and on List, Card and PageType-less hosts over no table, over the routes each cell names; the Sib_* cells on a Document and a Card host with row triggers of its own and of its other parts.",
    awaiting: Awaiting {
        issues: &[10340, 10372],
        cases: &[
            r#"corpus-pr1980:"TP NSU Own Update Tests""#,
            r#"corpus-pr2427:"TP NSU Own Update Tests""#,
            r#"corpus-pr2512:"TP NSU Own Update Tests""#,
            r#"corpus-pr2658:"TP NSU Own Update Tests""#,
        ],
        since: "2026-12-05",
    },
}

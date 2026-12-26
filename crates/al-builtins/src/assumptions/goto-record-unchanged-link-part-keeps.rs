GoToRecordUnchangedLinkPartKeeps => {
    id: "goto-record-unchanged-link-part-keeps",
    assumed: "TestPage.GoToRecord of a Document opened with OpenEdit, onto another row, leaves a linked part alone (no read, no trigger) when the one `field()` entry, over a stored host field, of its SubPageLink, over an Integer, Code, Text or Option field, holds the same value on both host rows: a read-only ListPart with one row, no procedures of its own, no filter beside the link and no FlowField, a subform with OnAfterGetRecord or a FactBox with OnAfterGetCurrRecord (al-vm pages/goto_record_same_link.rs). Both pages are over normal tables and declare no property the cells' pages do not, and the part control stands in no group and has `ApplicationArea` and `SubPageLink` alone. Not after an Update of the host or the part, or a save of either that is still pending. Every other move and part reads as before.",
    tests: "No Microsoft test. The corpus cells below printed the same trigger log on every supported major in the CI of corpus PR 2765 (run 51823991648).",
    probe: "datatypes/page/update/NoSrcPartOwnUpdate.al (codeunit 62470 TP NSU Own Update Tests): Lnk_IntS_, Lnk_CodeS_, Lnk_TextS_ and Lnk_OptS_Action_Quiet.",
    awaiting: Awaiting {
        issues: &[11649],
        cases: &[r#"corpus-pr2765:"TP NSU Own Update Tests"/Lnk_IntS_Action_Quiet"#, r#"corpus-pr2765:"TP NSU Own Update Tests"/Lnk_CodeS_Action_Quiet"#, r#"corpus-pr2765:"TP NSU Own Update Tests"/Lnk_TextS_Action_Quiet"#, r#"corpus-pr2765:"TP NSU Own Update Tests"/Lnk_OptS_Action_Quiet"#],
        since: "2026-12-25",
    },
}

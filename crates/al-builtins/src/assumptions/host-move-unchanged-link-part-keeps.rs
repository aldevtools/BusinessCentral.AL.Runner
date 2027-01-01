HostMoveUnchangedLinkPartKeeps => {
    id: "host-move-unchanged-link-part-keeps",
    assumed: "TestPage.Next, or a GoToKey or Filter.SetFilter that goes forward to a later primary key (the GoToKey with no host row read between), on a Document opened with OpenEdit, leaves a linked part alone (no read, no trigger) in the shape of goto-record-unchanged-link-part-keeps, narrowed to one `field()` entry of a Code part field over a Code host field a part control that stands directly in the page and has no Caption, every part of the host of that shape (a Caption aside), and a host in ascending order of a one-field primary key that the test has not written to and has not filtered (a GoToKey or SetFilter may filter that key) (al-vm pages/goto_record_same_link.rs).",
    tests: "No Microsoft test. The corpus cells below printed the same trigger log on all three CI versions of corpus PR 3230 (run 53109119758): 2, 21 and 50 part rows, and 50 with the parts on row 25.",
    probe: "datatypes/page/update/NoSrcPartOwnUpdate.al (codeunit 62470 TP NSU Own Update Tests): Lnk_Next2_, _Next21_, _Next50_, _Next50At25_, _Key2_, _Key21_, _Key50_, _Key50At25_, _Filter2_, _Filter21_, _Filter50_ and _Filter50At25_Quiet.",
    awaiting: Awaiting {
        issues: &[12885],
        cases: &[r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Next2_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Next21_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Next50_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Next50At25_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Key2_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Key21_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Key50_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Key50At25_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Filter2_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Filter21_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Filter50_Quiet"#, r#"corpus-pr3230:"TP NSU Own Update Tests"/Lnk_Filter50At25_Quiet"#],
        since: "2027-01-01",
    },
}

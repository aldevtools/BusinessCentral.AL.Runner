PageextAnchorOnSeparator => {
    id: "pageext-anchor-on-separator",
    assumed: "A page extension's addafter or addbefore in its actions section that names a separator the base page declares in its actions compiles, and the actions it adds sit next to that separator, are members of the TestPage and run on Invoke. The separator itself stays no control of the page. modify, addfirst, addlast, moveafter, movebefore, movefirst and movelast on a separator, a separator a page extension adds, and an addafter or addbefore in the layout section keep their refusal.",
    tests: "No Microsoft test. Outside reporter's measurement (al-runner issue 8078): alc compiles a page extension with addafter on separator Action134 of Base Application's Purchase Return Order and on Action132 of Purchase Credit Memo. SShadowS's real-BC reading in al-runner issue 9625: the added actions run on Invoke.",
    probe: "Corpus PR 1947, pages/extensions/PageExtAnchorOnSeparator.al:107-111 PageExt_AnchorOnSeparator_ActionsRun: addafter on a separator in area(Processing) and addbefore on a separator in a group; the added actions are TestPage members, Visible and Enabled, and run on Invoke; the base actions run too (local BC of each supported major, then the corpus case in corpus CI).",
    awaiting: Awaiting {
        issues: &[8078, 9625],
        cases: &[
            r#"corpus-pr1947:"PAS Anchor Separator Tests"/PageExt_AnchorOnSeparator_ActionsRun"#,
        ],
        since: "2026-12-04",
    },
}

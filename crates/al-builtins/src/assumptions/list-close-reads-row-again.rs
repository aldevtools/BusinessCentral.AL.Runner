ListCloseReadsRowAgain => {
    id: "list-close-reads-row-again",
    assumed: "When the test closes a page by TestPage.Close(), OK or Cancel, the close reads as OK, Cancel or LookupCancel, and the cursor of a List, a ListPart or a Worksheet of the page stands on a stored row while OnAfterGetRecord ran last for another row and the view has a row, that page reads the row it stands on again before OnQueryClosePage: OnAfterGetRecord runs once more. An error of that read at TestPage.Close() of the page itself comes out as an error of OnClosePage does (code TestWrapped). Not covered, nothing is read: a close that reads as LookupOK or as another action, an unsaved value in the page or a part, a page tree on which CurrPage.Update ran or that holds a validation error of a control, a row deleted or changed elsewhere since the page read it, a list whose open stepped back over the rows above its row, two pages of the tree that would both read, a hidden part, a Worksheet after First, Last, Previous and First, a page left open by its handler or closed after its handler's error, a close by the page's code, the end of the test. Refused: an error of that read in a part or at a close by an action.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: r#"Corpus PR 2848 (open), measured on a local BC of the 28 series, minor 5: 299 cells with a close, of corpus-pr2848:"PGE List Tests", corpus-pr2848:"PGE Part Tests" and corpus-pr2848:"PGE Other Tests". A read at a Cancel is measured on a ListPart in corpus PR 2155 (`WD_DayEffectHost_RunModal_NoEffect_AtClose_ByCancel` `R30;XE;`), at a Cancel in lookup mode in corpus:"ELK Empty Lookup Tests"/RunModal0_NonEmpty_NoFilter (`L.AGR` after the handler, before `L.Close`)."#,
    awaiting: Awaiting {
        issues: &[11726],
        cases: &[
            r#"corpus-pr2848:"PGE List Tests"/GEmpty_Next"#,
            r#"corpus-pr2848:"PGE List Tests"/GEmpty_GoToRec"#,
            r#"corpus-pr2848:"PGE List Tests"/GEmpty_SetNext"#,
            r#"corpus-pr2848:"PGE List Tests"/GEmpty_ErrClose"#,
            r#"corpus-pr2848:"PGE List Tests"/GEmpty_Modal"#,
            r#"corpus-pr2848:"PGE List Tests"/GEmpty_Run"#,
            r#"corpus-pr2848:"PGE List Tests"/TempEmpty_Next"#,
            r#"corpus-pr2848:"PGE Part Tests"/ListGEmpty_PartSet"#,
            r#"corpus-pr2848:"PGE Other Tests"/WorksheetGEmpty_GoToRec"#,
            r#"corpus-pr2848:"PGE Other Tests"/WorksheetGEmpty_SetNext"#,
        ],
        since: "2026-12-25",
    },
}

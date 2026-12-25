OpenNewPartRows => {
    id: "open-new-part-rows",
    assumed: "The test's OpenNew of a ListPlus or List page over a stored table whose key is one Code field, still blank after the open's triggers. The page's one part is a ListPart over a stored table, linked by one SubPageLink field entry of a Code field to that key, without a SubPageView, Provider, Visible, Enabled or Editable on the part control, and the part table holds rows with the blank link value. The part shows those rows, the page triggers run as on a Card or Document, and nothing is stored. Measured pages: a ListPlus with the part in the content area or in the FactBoxes and a part page that says nothing about editing, and a ListPlus or List with the part in the FactBoxes and a part page with Editable, InsertAllowed, ModifyAllowed and DeleteAllowed = false. Only the ListPlus page with such a read-only part has page triggers: OnOpenPage, OnNewRecord, OnAfterGetRecord and OnAfterGetCurrRecord on the host, OnOpenPage, OnAfterGetRecord and OnAfterGetCurrRecord on the part. No other property but the caption, no page extension, no event subscriber of the pages. Then Close, Value of a page field, Value of a part field, and First and Visible of the part are served. The first call on a part in the content area inserts the new record (the table's OnInsert); a call on a part in the FactBoxes inserts nothing, and neither does Close. An insert that fails, is vetoed or sets the key, and any other call before Close, is refused.",
    tests: "No Microsoft test: al-runner issue 6924 (a suite of an outside reporter opens such a ListPlus page). The probe ran on a local BC of major 28 with these values.",
    probe: "Corpus pull request 2840, pages/parts/NewHostLinkedPartBlankRows.al, tests NewHost_LPContent_*, NewHost_LPFactBox_*, NewHost_LPFactBoxRO_*, NewHost_LPFactBoxTrace_* and NewHost_ListFactBoxRO_*: OpenNew, one call or none, then Close, with the triggers, the stored hosts and the part rows after each step.",
    awaiting: Awaiting {
        issues: &[11914],
        cases: &[r#"corpus-pr2840:"NHP Tests""#],
        since: "2026-12-25",
    },
}

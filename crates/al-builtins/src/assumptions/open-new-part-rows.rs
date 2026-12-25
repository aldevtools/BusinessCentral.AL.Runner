OpenNewPartRows => {
    id: "open-new-part-rows",
    assumed: "The test's OpenNew of a ListPlus or List page, whose one part is a ListPart linked to the page's primary key by SubPageLink field entries, while the part table holds rows with the blank link value: the part shows those rows, the triggers run as on a Card or Document, and nothing is stored. The part is in the FactBoxes, or on a ListPlus in the content area with a part page that is not made read-only. Then Close, a read of a page field, a read of a part field, and First and Visible of the part are served. The first of these calls on a part in the content area inserts the new record (OnInsertRecord, OnInsert); a part in the FactBoxes inserts nothing, at the call or at Close. An insert that fails or is vetoed, and any other call before Close, is refused.",
    tests: "No Microsoft test: al-runner issue 6924 (a suite of an outside reporter opens such a ListPlus page). The probe ran on a local BC of major 28 with these values.",
    probe: "Corpus pull request 2840, pages/parts/NewHostLinkedPartBlankRows.al, tests NewHost_LPContent_*, NewHost_LPFactBox_*, NewHost_LPFactBoxRO_*, NewHost_LPFactBoxTrace_* and NewHost_ListFactBoxRO_*: OpenNew, one call or none, then Close, with the triggers, the stored hosts and the part rows after each step.",
    awaiting: Awaiting {
        issues: &[11914],
        cases: &[r#"corpus-pr2840:"NHP Tests""#],
        since: "2026-12-25",
    },
}

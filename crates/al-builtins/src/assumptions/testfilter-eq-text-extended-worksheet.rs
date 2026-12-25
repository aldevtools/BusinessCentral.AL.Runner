TestfilterEqTextExtendedWorksheet => {
    id: "testfilter-eq-text-extended-worksheet",
    assumed: "TestPage.Filter.SetFilter with a text that starts with '=' (=0 and =1 on a Boolean field; on an Enum field the texts of testfilter-enum-text-atoms) sets no filter, keeps an earlier filter and lands on the first row of the set also when another app extends the page or its source table, when the source table has table triggers, and when a FactBox of the page has triggers or an extension (al-vm pages/filter_eq_text.rs, eq_text_extended_page). Served only on a Worksheet over a temporary table that the test opened with its own OpenEdit (an Enum field also OpenView); page extension triggers OnOpenPage, OnAfterGetRecord and OnAfterGetCurrRecord; FactBox triggers OnOpenPage, OnFindRecord, OnAfterGetRecord, OnAfterGetCurrRecord and those of a page background task, FactBox extension trigger OnAfterGetCurrRecord; no event subscriber; for the Boolean field also only the properties of the Hist pages of WorksheetOpenEditTemp.al, no own page trigger but OnOpenPage, and before the filter one action Invoke, then First, GoToKey, filter calls and value reads. Every other shape refuses or keeps the earlier answer.",
    tests: "No Microsoft test run on BC for this shape here. The 39 cells of the probe ran on a local BC of the 28 series, minor 5.",
    probe: "Corpus PR 2822 (open), tests/al-language/testpage/filters/ExtendedWorksheetFilterTests.al: hosts Plain, CtlExt, TrigExt, TabExt, TabTrig, Both and PartExt. FactBox triggers: corpus PR 2669 (merged, not in the pin yet), tests/al-language/testpage/filters/WorksheetFactBoxAfterFilterTests.al.",
    awaiting: Awaiting {
        issues: &[8230],
        cases: &[r#"corpus-pr2822:"XA HXF Tests""#, r#"corpus-pr2669:"WGP Tests""#],
        since: "2026-12-25",
    },
}

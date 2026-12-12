HostNoRowSelfFilledPartReads => {
    id: "host-no-row-self-filled-part-reads",
    assumed: "The part of corpus PR 2072's cell reads its rows as on a host that stands on a row when its host shows no row: its unlinked ListPart over a temporary table (layout, triggers, globals and procedures), the part's table and the whole log codeunit its triggers call (its SingleInstance, globals and procedures with their signatures), all line for line as the cell's (any object names); the log in the cell's mode FirstRow, so the part's OnOpenPage inserted R1, R2, R3 and left Rec on R1 by FindFirst; the part landing as the host opens, Rec on the first row of its view in the primary key ascending, no filter, no extension or subscriber (al-vm pages/open/self_filled_part.rs). The host is the test's own OpenView on no row, over a temporary table with a field and the part and no global or procedure: a Card, Document or ListPlus host with no trigger or an empty OnOpenPage (corpus PR 2179 measures that these hosts read alike, and so do a first open, an open after one without the log cleared, a third open, an open after an earlier one that read or called the part or was an OpenEdit switched to view, in its part 67229). Every other part on a host with no row keeps the no-row landing. After the served open the test's calls that only read the host or the part (a read that runs no page code: a value read or AssertEquals; Caption, Editable, Enabled, Visible, HideValue, ShowMandatory, a control's options, the validation errors, IsExpanded; the filter, its GetFilter and CurrentKey; a value read of the part also after a write to the store, its table being temporary), the host's OK and Close, and the next open run as on main; every other call on the host or the part is refused.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2072 (merged into corpus master as e5f2752, not in the pin yet; green on every BC version of its CI run 48528175352), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al: LT OFR Tests :989 HostNoRow_OpenView_PartFirstRow, the host 68779 :480 and the part 68773 :241. Corpus PR 2179 (open; the same on every BC version of its observe run 48940011504, asserted in its round 3 at 43fef357), tests/al-language/pages/onopenpage-moves-rec/NoRowHostCalls.al: LT NRC Tests :1887 CardNoRow_SingleOpenView, :1902 _OpenCloseOpen_NoClear, :1919 _ThirdOpen, :1940 _EarlierOpenReadsPart, :1961 _EarlierOpenCalls, :1990 _EarlierOpenEditThenView, and the same on the Document (:2015), ListPlus (:2143) and empty-OnOpenPage Card (:2271) hosts; corpus PR 2151 (merged into corpus master as 6bf578b), NoRowHostNeighborsMore.al :1729 and :1747 (Document and ListPlus hosts with an empty OnOpenPage).",
    awaiting: Awaiting {
        issues: &[10668],
        cases: &[
            r#"corpus-pr2072:"LT OFR Tests"/HostNoRow_OpenView_PartFirstRow"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_SingleOpenView"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_OpenCloseOpen_NoClear"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_ThirdOpen"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_EarlierOpenReadsPart"#,
            r#"corpus-pr2179:"LT NRC Tests"/CardNoRow_EarlierOpenEditThenView"#,
            r#"corpus-pr2179:"LT NRC Tests"/DocNoRow_SingleOpenView"#,
            r#"corpus-pr2179:"LT NRC Tests"/ListPlusNoRow_SingleOpenView"#,
        ],
        since: "2026-12-10",
    },
}

HostNoRowSelfFilledPartReads => {
    id: "host-no-row-self-filled-part-reads",
    assumed: "A ListPart with no SubPageLink over a temporary table, whose own OnOpenPage left rows in it and Rec on the first row of its view (primary key, ascending, no filter), reads its rows as on a host that stands on a row when its host shows no row: a Card over a temporary table, opened with the test's OpenView, that declares no trigger and whose controls are fields of Rec and that one part. The part declares OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord and no other trigger, its controls are a repeater and fields of Rec, and neither page nor the part's table has an extension or a subscriber (al-vm pages/open/self_filled_part.rs). A part with no row in its view, a linked part, another host type or route keep the no-row landing.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2072 (merged into corpus master as e5f2752, not in the pin yet; green on every BC version of its CI run 48528175352), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al: LT OFR Tests :989 HostNoRow_OpenView_PartFirstRow, the host 68779 :480 and the part 68773 :241.",
    awaiting: Awaiting {
        issues: &[10655],
        cases: &[r#"corpus-pr2072:"LT OFR Tests"/HostNoRow_OpenView_PartFirstRow"#],
        since: "2026-12-10",
    },
}

HostOpenReadPartFindsAgain => {
    id: "host-open-read-part-finds-again",
    assumed: "On the test's own OpenView of a Card over a temporary table on one row, whose OnAfterGetRecord, or the source of one of its fields, calls a procedure of its only part that asks `CurrPage.Update(false)` before the part's first read, the part (an unlinked ListPart over a temporary table with OnFindRecord, OnNextRecord and OnAfterGetRecord, three rows, Rec on the first) reads its whole view a second time after its open read: OnFindRecord('=>'), then the window as its open read reads it, with no OnAfterGetRecord before the find. BC computes such a field as the host reads its row at the open, before the part's first read. Served only for the probe's pages and log procedures line for line, in mode FirstRow (al-vm pages/part_find_again_at_open.rs).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2072 (merged as e5f2752, not yet in the pin), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al, codeunit 68775 \"LT OFR Tests\": HostUpdatesPart_OpenView_PartFirstRow :1046 and HostFieldUpdatesPart_OpenView_PartFirstRow :1167, the same on the three BC majors the corpus runs.",
    awaiting: Awaiting {
        issues: &[10668],
        cases: &[
            r#"corpus-pr2072:"LT OFR Tests"/HostUpdatesPart_OpenView_PartFirstRow"#,
            r#"corpus-pr2072:"LT OFR Tests"/HostFieldUpdatesPart_OpenView_PartFirstRow"#,
        ],
        since: "2026-12-10",
    },
}

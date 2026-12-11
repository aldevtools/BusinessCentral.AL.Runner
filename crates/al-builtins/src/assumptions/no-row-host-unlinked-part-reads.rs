NoRowHostUnlinkedPartReads => {
    id: "no-row-host-unlinked-part-reads",
    assumed: "The unlinked ListParts of corpus PR 2107's cells read their rows as on a host that stands on a row when their host shows no row: the part 68789 over a temporary table whose OnOpenPage inserts R1, R2, R3 through its log and leaves Rec on R1 by FindFirst, on a Document, a ListPlus or a Card host with no trigger, or a Card host whose only trigger is an empty OnOpenPage; and the part 68793 over the stored table, with no OnOpenPage and an OnNewRecord, on a Card host with no trigger, the store holding R1, R2, R3 or no row (no row: OnFindRecord answers No, then OnNewRecord runs and the part shows no row). Each host over a temporary table and opened with the test's OpenView as the variable's second open, right after the test method's own statements OpenView, Close and the log's Clear on that variable, with no other statement between; the hosts and the parts (layout, triggers, globals and procedures), the table and the whole log codeunit line for line as the cells' (any object names); the part landing as the host opens, its Rec in the primary key ascending with no filter, the part's view holding exactly those rows, the self-filled part's Rec on R1; no extension or subscriber (al-vm pages/open/unlinked_part.rs). First, Next and Last on the Card host's part after that open answer as on a host with a row. Every other part on a host with no row keeps the no-row landing. After a served open the test's First, Next or Last on the part of the Card host with no trigger, or its filter, as its one call on the part, are let through; the test's calls that only read the host or the part (a read that runs no page code: a value read or AssertEquals; Caption, Editable, Enabled, Visible, HideValue, ShowMandatory, a control's options, the validation errors, IsExpanded; the filter, its GetFilter and CurrentKey), the host's OK and Close, and the next open run as on main (their answers are main's: no cell measures the property reads of the host or the part after this open yet, probe requested in the review of al-runner PR 10724); every other call on the host or the part, every other sync or landing of the part, and, after a write to the store, every call on the part but those reads are refused (a value read only on a part over a temporary table, whose rows the write cannot change).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2107 (merged into corpus master as 330f396, not in the pin yet; the same on every BC version of its observe run 48557260180 and assert run 48591039393), tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighbors.al: LT NRH Tests :400 DocHostNoRow_OpenView_SelfFilledPart, :418 ListPlusHostNoRow_OpenView_SelfFilledPart, :436 CardHostNoRow_OpenView_SelfFilledPart, :491 CardHostNoRow_OpenView_StoredPartRows, :511 CardHostNoRow_OpenView_StoredPartEmpty, :550 CardHostOpenPageNoRow_OpenView_SelfFilledPart, :594, :618 and :642 CardHostNoRow_OpenView_SelfFilledPart_Then{First,Next,Last}.",
    awaiting: Awaiting {
        issues: &[10682],
        cases: &[
            r#"corpus-pr2107:"LT NRH Tests"/DocHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2107:"LT NRH Tests"/ListPlusHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_StoredPartRows"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_StoredPartEmpty"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostOpenPageNoRow_OpenView_SelfFilledPart"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenFirst"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenNext"#,
            r#"corpus-pr2107:"LT NRH Tests"/CardHostNoRow_OpenView_SelfFilledPart_ThenLast"#,
        ],
        since: "2026-12-11",
    },
}

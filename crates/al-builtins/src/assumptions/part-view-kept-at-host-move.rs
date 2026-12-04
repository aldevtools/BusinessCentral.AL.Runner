PartViewKeptAtHostMove => {
    id: "part-view-kept-at-host-move",
    assumed: "A ListPart's CurrPage.Update(false), run from an OnValidate of a field of its top-level Card host (outside a host move and the open), keeps the filters the part's Rec holds outside the SubPageLink group as its view. When that host declares OnAfterGetCurrRecord and moves (TestPage GoToRecord, GoToKey or Next onto another row), the part's filters outside the link are set back to the kept view after the host's OnAfterGetRecord and OnAfterGetCurrRecord, and the link of the new row applies, its filter read first by the part's Filter.GetFilter: a refill that filtered the part on the old row's key hides the new row's lines (al-vm pages/part_kept_view.rs). Flagged: such a move and what the part shows after it. Only the probe's pages line for line (pages/part_kept_view_pins.rs), a host opened by OpenEdit or by Run of a trapped variable after SetTableView and SetRecord, and the test call sequences of the probe's cells run; every other such move refuses, and so do later calls the cells do not make.",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 10255 saw no row on BC 29 in the same shape (a Card with an empty OnAfterGetCurrRecord over a temporary ListPart its field's OnValidate refilled); the probe measures it on BC 27.5, 28.5 and 29.0.",
    probe: "Corpus PR <PROBE_PR>, tests/al-language/pages/parts/PartRefillCurrRec.al (codeunit 91152 \"PG PRC Tests\"): GoToRecord_CurrRecCard_RefillOnI1_PartFindsNoRow, the part's GoToKey I1 and I2, Last and Filter.GetFilter after the move, Next and GoToKey moves, a part read before the move, the OpenEdit route, a third row and back to the first, a refill again on the new row, the stored table, an empty OnValidate, a refill without Update, a refill that clears its key filter, a host without OnAfterGetCurrRecord, and the logging card's trigger and filter-group log.",
    awaiting: Awaiting {
        issues: &[10255],
        cases: &[r#"corpus-pr<PROBE_PR>:"PG PRC Tests""#],
        since: "2026-12-04",
    },
}

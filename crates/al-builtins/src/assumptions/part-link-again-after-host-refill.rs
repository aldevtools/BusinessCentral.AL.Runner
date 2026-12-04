PartLinkAgainAfterHostRefill => {
    id: "part-link-again-after-host-refill",
    assumed: "A ListPart's CurrPage.Update(false), run at the end of a part procedure that the OnValidate of a field of its top-level Card host called, applies the SubPageLink of the host's current row again (filter group 4) after the procedure's Reset cleared it: the part's code reads that link at its next refill, before any host move (al-vm pages/part_kept_view.rs). Flagged: such a validation, and what the part's code reads after it. It runs only on the probe's logging cards, with and without OnAfterGetCurrRecord, over the logging part and tables, line for line (pages/part_kept_view_pins.rs), on a host opened by Run of a trapped variable after SetTableView and SetRecord that has not moved since, while the test has not filtered or run an action of the part since it opened, nor typed into it after its first keep (a value typed into it before the field's first refill changes nothing); every other page, route or caller (a host action, the part's own code) keeps main's path, where the link stays cleared until the host moves.",
    tests: "No Microsoft test run on BC for this shape here; the probe measures it on every version CI pins.",
    probe: "Corpus PR 1924 (merged) and corpus PR 1953, tests/al-language/pages/parts/PartRefillCurrRec.al (codeunit 91152 \"PG PRC Tests\"): GoToRecord_LogPlainCard_RefillOnI1_LogsLastRefill and GoToRecord_LogCard_RefillOnI1_LogsKeptView (the move's refill reads the link of I1), SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill and SetTwice_LogCard_RefillOnI1_LogsSecondRefill (the second refill from the field reads it, before any move), and the same cells with a value typed into the part first, _PartWriteFirst_ and _PartSameValueFirst_ (the same logs).",
    awaiting: Awaiting {
        issues: &[10260],
        cases: &[r#"corpus-pr1924:"PG PRC Tests""#, r#"corpus-pr1953:"PG PRC Tests""#],
        since: "2026-12-04",
    },
}

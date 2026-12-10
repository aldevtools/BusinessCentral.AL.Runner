PartOpenedViewWithoutUpdate => {
    id: "part-opened-view-without-update",
    assumed: "A temporary ListPart whose refill (Reset, SetRange on the link field, DeleteAll, Insert, SetRange on three Booleans) runs no CurrPage.Update holds, after its top-level Card host's open and after the host's refresh at the end of a host field's OnValidate that refilled it, the filters outside its SubPageLink group (group 4) that it opened with: the refill's own filters are gone, with and without OnAfterGetCurrRecord on the host (al-vm pages/part_kept_view.rs). Flagged: such an open or validation, and what the part's code reads after it. It runs only on the probe's logging cards over the logging part without the Update, and their tables, line for line (pages/part_kept_view_pins.rs), on a host opened by Run of a trapped variable after SetTableView and SetRecord that has not moved since, while the test has not typed into, filtered or run an action of the part since it opened (at the validation); every other page, route or caller keeps main's path, which keeps the refill's filters.",
    tests: "No Microsoft test run on BC for this shape here; the probe measures it on every version CI pins.",
    probe: "Corpus PR 1953 (merged into corpus master as af60b7ab, not yet in the runner's pin), tests/al-language/pages/parts/PartRefillCurrRec.al (codeunit 91152 \"PG PRC Tests\"), pages 91162-91164: SetTwice_QuietLogPlainCard_RefillOnI1_LogsSecondRefill and SetTwice_QuietLogCard_RefillOnI1_LogsSecondRefill (`set:VAL(I1);RF(I1)[g4=I1,g0=]` after the open, `set2:VAL(I1);RF(I1)[g4=I1,g0=]` after the field's first refill). With the part's CurrPage.Update(false) (pages 91149, 91150 and 91153) the card without OnAfterGetCurrRecord keeps the refill's filter: SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill `set:VAL(I1);RF(I1)[g4=I1,g0=I1]`.",
    awaiting: Awaiting {
        issues: &[10328],
        cases: &[r#"corpus-pr1953:"PG PRC Tests""#],
        since: "2026-12-05",
    },
}

PartOpenedViewAtHostOpen => {
    id: "part-opened-view-at-host-open",
    assumed: "A temporary ListPart whose top-level Card host declares OnAfterGetCurrRecord holds, after the host's open, the filters outside its SubPageLink group (group 4) that it opened with, though the host's OnAfterGetRecord refilled it (Reset, SetRange, CurrPage.Update(false)) with filters of its own; and so it does after a TestPage GoToRecord of the host onto another row, where no Update asked from a host field or action kept another view (al-vm pages/part_kept_view.rs). Flagged: such an open or move, and what the part's code reads after it. It runs only on the probe's logging card, part and tables, line for line (pages/part_kept_view_pins.rs), at the open by OpenEdit or by Run of a trapped variable after SetTableView and SetRecord, and at a GoToRecord onto another row on the trapped route, while the test has not typed into, filtered or run an action of the part since it opened (at the move); every other page, route or move keeps main's path, which keeps the refill's filters.",
    tests: "No Microsoft test run on BC for this shape here; the probe measures it on every version CI pins.",
    probe: "Corpus PR 1924 (merged) and corpus PR 1953, tests/al-language/pages/parts/PartRefillCurrRec.al (codeunit 91152 \"PG PRC Tests\"): GoToRecord_LogCard_RefillOnI1_LogsKeptView and GoToRecord_LogCard_NoRefillOnI1_LogsOpenView (the open), OpenEdit_LogCard_SetOnI1_LogsOpenView (the OpenEdit route), GoToRecord_LogCard_NoRefillOnI1_ThenSetOnI2_LogsOpenView (the move), and the card without OnAfterGetCurrRecord, which keeps the refill's filters: GoToRecord_LogPlainCard_RefillOnI1_LogsLastRefill and GoToRecord_LogPlainCard_NoRefillOnI1_ThenSetOnI2_LogsLastRefill.",
    awaiting: Awaiting {
        issues: &[10260],
        cases: &[r#"corpus-pr1924:"PG PRC Tests""#, r#"corpus-pr1953:"PG PRC Tests""#],
        since: "2026-12-04",
    },
}

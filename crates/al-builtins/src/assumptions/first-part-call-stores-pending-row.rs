FirstPartCallStoresPendingRow => {
    id: "first-part-call-stores-pending-row",
    assumed: "The first call on a part of a Card, Document or ListPlus TestPage since it opened, whatever the call is, stores two other pending rows. (1) An edited or new row of another part: its table's OnModify or OnInsert runs at the call, for a called part in the content area or in the FactBoxes. (2) A new host row whose key was typed: it is inserted at the call, for a called part in the content area; a part in the FactBoxes leaves the insert for Close. The path is al-vm pages/part_call_stores_pending.rs `store_pending_at_first_part_call`; `measured_first_part_call` checks the page types, the tables and the link (none, or host fields). Not served: a new host with a field typed before its key, or whose part shows rows of the blank key; a failing save is refused.",
    tests: "No Microsoft test. Al-runner issues 11600 and 11696.",
    probe: "Corpus PR 2805 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/pages/parts/PendingRowsAtPartCall.al, codeunit \"PPH Tests\": D_* (the new host row) and E_* (the row of another part).",
    awaiting: Awaiting {
        issues: &[11600, 11696],
        cases: &[r#"corpus-pr2805:"PPH Tests""#],
        since: "2026-12-25",
    },
}

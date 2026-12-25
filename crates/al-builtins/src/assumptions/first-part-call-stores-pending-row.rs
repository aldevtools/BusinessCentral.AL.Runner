FirstPartCallStoresPendingRow => {
    id: "first-part-call-stores-pending-row",
    assumed: "The first call on a part of a Card, Document or ListPlus TestPage since it opened, whatever the call is but a SetValue, stores two other pending rows, and a row it stored can be held. (1) An edited or new row of another part: its table's OnModify or OnInsert runs at the call, for a called part in the content area or in the FactBoxes. (2) A new host row whose key was typed: it is inserted at the call, for a called part in the content area; a part in the FactBoxes leaves the insert for Close. (3) On a List or Worksheet too: after a part call stored a row of the host or of a part, a later edit in the same control (also on another row) is stored by no part call and, for the host, by no write to a part; Close stores it. An edit in another control, or a write to another page of the tree while the row has no pending edit, ends that. When a held row waits at Close, the host's row is stored before those of its parts, also when the host's save raises; a Close where a part's save raises too is refused. The path is al-vm pages/part_call_stores_pending.rs `store_pending_at_first_part_call`; `measured_first_part_call` checks the page types, the tables and the link (none, or host fields). Not served: a new host with a field typed before its key, or whose part shows rows of the blank key. A failing save has its own entry, `unlinked-part-call-save-failure-swallowed`.",
    tests: "No Microsoft test. Al-runner issues 11600 and 11696.",
    probe: "Corpus PR 2805 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language/pages/parts/PendingRowsAtPartCall.al, codeunit \"PPH Tests\": D_* (the new host row) and E_* (the row of another part), F_*, H_* and C_*_Held* (the held row; standalone runs on the 28 series, minor 5, 2026-12-25).",
    awaiting: Awaiting {
        issues: &[11600, 11696],
        cases: &[r#"corpus-pr2805:"PPH Tests""#],
        since: "2026-12-25",
    },
}

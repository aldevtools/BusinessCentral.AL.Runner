ClearAllSaleTreeView => {
    id: "clear-all-sale-tree-view",
    assumed: "ClearAll() over the wide codeunit tree of clear-all-sale-tree gives the same result when one or more nodes of the tree are view nodes, and the rest of the tree keeps every rule of that entry (the owners, the depth, the one SingleInstance node, the holders, the stack, the RecordRef elements). A view node is a codeunit with no TableNo that is not SingleInstance, lists exactly one interface after implements, and whose globals are each a JsonObject, a JsonArray, a Guid, a Boolean or an Enum (no Label, no codeunit). Each view node is held through codeunit variables of nodes of the tree only: by the SingleInstance node alone, by the SingleInstance node and a node the test owner resets, or by a node at the fourth level. A view node the SingleInstance node alone holds keeps its state on the test's ClearAll; a view node a reset node holds is reset in place and keeps its identity; the session's ClearAll resets every view node it holds. A view node held through an Interface variable, with other globals, two interfaces, SingleInstance, or with a codeunit global refuses.",
    tests: "The neighbor app tests/neighbors/serve-clearall-view-9512 (the tests of the probe files of corpus pull request 1810 the runner serves, without the NextTestReads tests that read the state a flagged test left, issue 9904; one test per refused neighbor).",
    probe: "Corpus pull request 1810 (merged, awaiting pin; commit c524f32d), tests/al-language/codeunits/clear-instance/ClearSharedCodeunitSaleTreeIfaceView.al, ClearSharedCodeunitSaleTreeIfaceViewShared.al and ClearSharedCodeunitSaleTreeIfaceViewDeep.al: the tests pass on a local Business Central of each of the three supported majors with the same messages.",
    awaiting: Awaiting {
        issues: &[9512],
        cases: &[r#"corpus-pr1810:"CSX Tests""#, r#"corpus-pr1810:"CSX1 Tests""#, r#"corpus-pr1810:"CSX3 Tests""#],
        since: "2026-12-02",
    },
}

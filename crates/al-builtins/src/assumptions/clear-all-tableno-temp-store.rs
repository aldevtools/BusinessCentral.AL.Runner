ClearAllTableNoTempStore => {
    id: "clear-all-tableno-temp-store",
    assumed: "ClearAll() in a codeunit with a TableNo or with none (not SingleInstance, no Subtype) resets in place a global codeunit instance that nothing else holds and whose temporary records hold rows, when that store is a plain codeunit with a TableNo, no Subtype, no EventSubscriberInstance = Manual and no interface, and its globals besides Rec are: records (temporary ones of any number of tables, at least one, and records that are not temporary in any state), codeunits, scalars (Integer, BigInteger, Decimal, Boolean, Text, Code, Date, Time, DateTime, Guid, Option, Enum, Duration, Char), Lists of Integer or Text, and Labels (plain, Comment or Locked). A codeunit it holds is held by that global alone, is not SingleInstance, has no Subtype, with or without a TableNo, and its globals are of these kinds (codeunits in turn of this kind). The instance stays in the variable, the rows of its temporary records stay, each temporary record loses its filters, marks, current key, sort order and buffer values, every other global (the codeunits it holds included) goes back to its declared value, and a Label keeps its text. The store is not bound by BindSubscription and no routine of it runs. Every other store with a TableNo that holds temporary rows keeps its refusal.",
    tests: "The neighbor app tests/neighbors/fix-6924-clearall-nested-consistent (one test per shape next to the cells, and the cells themselves). Microsoft's \"Gen. Jnl.-Post Line\" held by \"Sales-Post\" and \"Purch.-Post\" (al-runner issue 6924) is this shape only when its globals are all of the kinds above; any other kind of global refuses. The kinds beyond the cells (scalars, Lists, records in any state, nested kinds, several temporary tables) are the steps of merged corpus PR 1587 (ClearSharedCodeunitGlobalKinds.al :107-122, :137-138), ClearSharedCodeunitStoreShapes.al and ClearSharedCodeunitWhseTree.al (assumption clear-all-store-global-kinds is carried).",
    probe: "Corpus PR 2018 (merged, pin pending), tests/al-language/codeunits/clear-instance/ClearAllTempStoreTableNoStore.al (test codeunit 88043 \"CTO ClearAll TableNo Tests\"), ClearAllTempStoreTableNoNested.al (88048 \"CTN ClearAll Nested Tests\") and ClearAllTempStoreTableNoChain.al (88053 \"CTN ClearAll Chain Tests\"), identical on each BC major of the corpus CI. Not measured: a store another variable shares, a SingleInstance store, owner or nested codeunit, temporary rows inside a nested codeunit, a bound store, a temporary record shared with a record outside, a Variant, Interface, RecordRef, RecordId, Page, List of Code or other kind of global.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2018:"CTO ClearAll TableNo Tests""#,
            r#"corpus-pr2018:"CTN ClearAll Nested Tests""#,
            r#"corpus-pr2018:"CTN ClearAll Chain Tests""#,
        ],
        since: "2026-12-17",
    },
}

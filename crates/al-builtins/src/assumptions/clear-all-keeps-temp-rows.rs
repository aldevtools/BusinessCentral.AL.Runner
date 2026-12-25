ClearAllKeepsTempRows => {
    id: "clear-all-keeps-temp-rows",
    assumed: "ClearAll() in a plain, TableNo, Test, Subtype = Normal or SingleInstance codeunit resets in place a global codeunit instance that nothing else holds and whose temporary table holds rows, and every codeunit instance nested in it, at any depth. The rows of their temporary records stay (arrays of temporary records too); filters, marks, key, sort order and field values are reset. A Label keeps its text (Comment, Locked, MaxLength or none). A nested SingleInstance codeunit is not touched. A RecordRef, FieldRef or KeyRef is closed, alone or in an array. Every other measured global goes back to its declared value: scalars, records, arrays of Integer, Decimal, Boolean, Text, Code, records and codeunits, List of these scalars, Dictionary of [Integer, Text], [Text, Text] and [Integer, List of [Text]], Variant with a scalar, DateFormula, RecordId, ErrorInfo, Json variables, Notification, OutStream, TextBuilder, Dialog, Page and Query. Refused: another variable holds the store, or a codeunit, List, Dictionary, object or Json node in it; a record outside shares a temporary table; a nested codeunit is bound by BindSubscription; a routine of the store runs; any other kind of global.",
    tests: "The clear_all tests of crates/al-vm/tests/language (clear_shared_codeunit*.rs, clear_all_temp_rows_why.rs).",
    probe: "Corpus pull request of branch al-runtime-rs-staging-clearall-test-owner (not opened yet: its number belongs here), codeunits \"CTW A Tests\" to \"CTW M SI Tests\", measured on a local BC 28.5: Labels (CTW C Tests), nested codeunits (D, IN, JC, JD), nested SingleInstance codeunits (E1, E2), Lists and Dictionaries (F), arrays (G), RecordRefs (GR), the other kinds (H), a store with a TableNo (I), the owners (M Plain, M Normal, M TableNo, M SI). Not yet in the runner's corpus pin.",
    awaiting: Awaiting {
        issues: &[11920],
        cases: &[],
        since: "2026-12-25",
    },
}

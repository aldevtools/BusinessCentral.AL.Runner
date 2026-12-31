SubformKeepsShownLine => {
    id: "subform-keeps-shown-line",
    assumed: "A top-level Document, Card or ListPlus page with a ListPart linked to it without a Provider by field() and const() entries that each name one value, over a stored table, and without OnFindRecord and OnNextRecord. The part is in the key and direction its SubPageView and SourceTableView give it, and each of its filters names one value (link, SubPageView, SourceTableView, a filter of its code) or was set by the test. The part has OnAfterGetRecord with or without OnAfterGetCurrRecord, or neither; one in another key than the primary key does not have OnAfterGetRecord alone, and with both triggers it reads its line more often. After a host action the part keeps the line it shows, also when the action changed its sort field, and reads the lines around it. When the action deleted that line it shows the line before it, else the line after it. When the action renamed that line or changed it so that it left the view, it shows the next line in the primary key or sort key, else the one before; in a descending view the line before it, else the line after it. An action that deletes or renames that line and also calls Commit, or both deletes and renames it, is not served: the part reads as main reads it. When the host moves to another record the part lands by Find('=><') from the key it held, inside the new link; a part with OnAfterGetRecord alone that read the lines around its line and was not moved by the test since then lands from the row it read last. A part linked by const() entries alone that stands on a later line keeps it when the host moves and reads nothing. A part with OnAfterGetRecord alone on a later line reads that line before the action runs, also when the test changed a field of the host. Several linked parts, and an unlinked FactBox beside them, each have their own reads. When the action deleted the shown line of a part with both triggers, the part reads the new line between the two reads of the host, also on a host without row triggers or with OnFindRecord. In 13 measured cells (25 lines below the line, 40 or 41 above it, and a sorted view of one line) the reads differ from BC, the line shown does not.",
    tests: "Corpus PR 3123: 34 tests on a Document, Card and ListPlus host, for edit and for view, 14 tests of parts with a view or a filter of their own on a Document host, and 107 tests of the number of lines around the line, dirty hosts, sibling parts, host moves, host shapes and const() links.",
    probe: "Corpus PR 3123, tests/al-language/pages/lt-th-subform-shown-line/.",
    awaiting: Awaiting {
        issues: &[12617],
        cases: &[
            r#"corpus-pr3123:"LT SL Subform Line Tests""#,
            r#"corpus-pr3123:"LT SL View Line Tests""#,
            r#"corpus-pr3123:"LT SL Shape Tests""#,
        ],
        since: "2026-12-31",
    },
}

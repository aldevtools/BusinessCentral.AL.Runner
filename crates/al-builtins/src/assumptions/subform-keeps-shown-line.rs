SubformKeepsShownLine => {
    id: "subform-keeps-shown-line",
    assumed: "A top-level Document, Card or ListPlus page with a ListPart linked to it without a Provider by field() and const() entries that each name one value, over a stored table in its ascending primary key, with no filter but the link, and without OnFindRecord and OnNextRecord. The part has OnAfterGetRecord with or without OnAfterGetCurrRecord, or neither. After a host action the part keeps the line it shows and reads the lines around it; when the action deleted that line it shows the line before it, else the line after it. When the host moves to another record the part lands by Find('=><') from the key it held, inside the new link. A part with OnAfterGetRecord alone on a later line reads that line before the action runs.",
    tests: "Corpus PR 3123: 34 tests on a Document, Card and ListPlus host, for edit and for view.",
    probe: "Corpus PR 3123, tests/al-language/pages/lt-th-subform-shown-line/.",
    awaiting: Awaiting {
        issues: &[12617],
        cases: &[r#"corpus-pr3123:"LT SL Subform Line Tests""#],
        since: "2026-12-31",
    },
}

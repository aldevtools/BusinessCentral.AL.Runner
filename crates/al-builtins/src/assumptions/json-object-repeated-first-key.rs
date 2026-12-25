JsonObjectRepeatedFirstKey => {
    id: "json-object-repeated-first-key",
    assumed: "An object read by `JsonObject.ReadFrom(Text)` or `NavApp.GetResourceAsJson` whose first key comes again after other members keeps the place of the first one and the value of the last one, where both values are whole numbers: `{\"a\":1,\"b\":2,\"a\":3}` gives `{\"a\":3,\"b\":2}` (al-builtins `json/parse.rs`, `Tolerated::RepeatedFirstKey`). A key that comes again directly is `Tolerated::RepeatedLastKey`, which is pinned for ReadFrom. One repeat is measured, with one member between; more members between have no cell. Refused: a second repeat of any key after it, another key than the first, another kind of value, a nested object, and every other reader and type.",
    tests: "No Microsoft test. al-runner issue 10870.",
    probe: "Corpus PR 2300 (merged, not in the pin), codeunit 93056 \"Resource Json Tests\", file j09 read by both calls.",
    awaiting: Awaiting {
        issues: &[10870],
        cases: &[
            r#"corpus-pr2300:"Resource Json Tests"/Equivalence_02"#,
            r#"corpus-pr2300:"Resource Json Tests"/Equivalence_06"#,
        ],
        since: "2026-12-25",
    },
}

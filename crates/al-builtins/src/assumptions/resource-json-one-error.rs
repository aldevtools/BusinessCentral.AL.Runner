ResourceJsonOneError => {
    id: "resource-json-one-error",
    assumed: "NavApp.GetResourceAsJson raises one error, InvalidJsonData \"The data does not represent a valid JSON token.\", for every text that is no JSON object: an array, a scalar, an object behind a comment or a byte order mark, blanks only, text that is no JSON (al-builtins `json/resource.rs`). `ReadFrom` of the same text gives another error for JSON of another kind. The probe measures an array, an integer, a string, a Boolean, null and a comment as the first token, with and without text, blanks or a comment behind them. Without a cell, taken from the rule al-runner issue 10870 states for every failure: a number with a fraction, an empty array, and text outside ASCII that does not start an object. ASCII text that is no JSON is pinned and carries no mark (corpus:\"W5 NavApp Resource Tests\"/GetResourceAsJson_NotJson). Refused: a text with a zero byte outside a string (BC reads a UTF-16 file as an object), another white space than blank, tab and line end before the first token, a text that starts with `{`, does not read and is not ASCII, and the reads that a named encoding refuses before the text is known.",
    tests: "No Microsoft test. al-runner issues 9817 and 10870.",
    probe: "Corpus PR 2300 (merged, not in the pin), codeunit 93056 \"Resource Json Tests\", Equivalence_01 to Equivalence_15: 40 resource files read by GetResourceAsJson and by ReadFrom of GetResourceAsText, on each of the three tested majors.",
    awaiting: Awaiting {
        issues: &[9817, 10870],
        cases: &[r#"corpus-pr2300:"Resource Json Tests""#],
        since: "2026-12-25",
    },
}

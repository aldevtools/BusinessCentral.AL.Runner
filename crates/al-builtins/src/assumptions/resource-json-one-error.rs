ResourceJsonOneError => {
    id: "resource-json-one-error",
    assumed: "NavApp.GetResourceAsJson raises one error, InvalidJsonData \"The data does not represent a valid JSON token.\", for every text that is no JSON object: an array, a scalar, an object behind a comment or a byte order mark, blanks only, text that is no JSON (al-builtins `json/resource.rs`). `ReadFrom` of the same text gives another error for JSON of another kind. A text of printable ASCII, tabs and line ends that is no JSON at all is pinned and carries no mark (corpus:\"W5 NavApp Resource Tests\"/GetResourceAsJson_NotJson); an array, a number and an object behind a byte order mark are pinned in a test that also reads objects (corpus:\"LT NRS Resource Tests\"/GetResourceAsJson_Values_TestSession). A zero byte in a text that starts no object raises too. Refused: an object that `ReadFrom` of the same text refuses (`json-read-from-alike`), and the reads that a named encoding refuses before the text is known.",
    tests: "No Microsoft test. al-runner issues 9817 and 10870.",
    probe: "Corpus PR 2300 (merged, not in the pin), codeunit 93056 \"Resource Json Tests\", Equivalence_01 to Equivalence_15: 40 resource files read by GetResourceAsJson and by ReadFrom of GetResourceAsText, on each of the three tested majors. Corpus PR 2797, the same codeunit, GetResourceAsJson_WhiteSpace_*, _ZeroByte_*, _NoObject_OtherTexts, _BrokenObject_NonAscii and _Utf16_EvenNumberOfBytes: white space and zero bytes, a fraction, an empty array, and characters outside ASCII.",
    awaiting: Awaiting {
        issues: &[9817, 10870],
        cases: &[
            r#"corpus-pr2300:"Resource Json Tests""#,
            r#"corpus-pr2797:"Resource Json Tests""#,
        ],
        since: "2026-12-25",
    },
}

JsonReadFromAlike => {
    id: "json-read-from-alike",
    assumed: "`ReadFrom` of JsonObject, JsonArray, JsonToken and JsonValue reads a text alike from a Text and from an InStream, and as `NavApp.GetResourceAsJson` reads an object (al-builtins `json/tolerant.rs`). A repeated key keeps its first place and takes the last value, at any depth. Every white space character is a blank between the tokens, and so is a zero byte of a Text. A key without quotes may start with a digit and hold `$`. A whole number with a leading zero and no sign is octal (`010` is 8, `08` is not JSON); `01.5`, `01e2` and `01.` are not JSON, `-01.5` and `-01e2` are; `.5`, `-.5`, `5.`, `5.e1`, `0x10` up to 64 bits, `1e400`, `-1e400`, `undefined`, `Infinity`, `-Infinity` and an empty array element read as a member value, an element and the whole text. Refused: letters and digits outside ASCII in a key without quotes, a `//` comment where the pinned corpus has none, a zero byte in a string of a Text or anywhere outside a string of an InStream, a capital `E` behind a leading zero or a trailing point, an octal number beyond a BigInteger, and more text behind such a number or word that is the whole text.",
    tests: "No Microsoft test. al-runner issues 9817 and 10870.",
    probe: "Corpus PR 2797, codeunit 80504 \"LT AY Json ReadFrom Tolerant\", ReadFrom_RepeatedKey_* to ReadFrom_BrokenObject_*: 244 texts read by the type and by JsonToken, from a Text and from an InStream; codeunit 93056 \"Resource Json Tests\", GetResourceAsJson_ZeroByte_*.",
    awaiting: Awaiting {
        issues: &[9817, 10870],
        cases: &[
            r#"corpus-pr2797:"LT AY Json ReadFrom Tolerant""#,
            r#"corpus-pr2797:"Resource Json Tests""#,
        ],
        since: "2026-12-25",
    },
}

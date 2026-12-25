JsonReadFromAlike => {
    id: "json-read-from-alike",
    assumed: "`ReadFrom` of JsonObject, JsonArray, JsonToken and JsonValue reads a text alike from a Text and from an InStream, and as `NavApp.GetResourceAsJson` reads an object (al-builtins `json/tolerant.rs`). A repeated key keeps its first place and takes the last value, at any depth. Every white space character is a blank between the tokens, and so is a zero byte of a Text. A key without quotes may start with a digit and hold `$`. A whole number with a leading zero and no sign is octal (`010` is 8, `08` is not JSON); with a point or an exponent behind it it is not JSON (`01.5`, `01e2`, `01.`), and behind `-` leading zeros change nothing (`-01.5`, `-01e2`, `-01.`); `e` and `E` read alike; `.5`, `-.5`, `5.`, `5.e1`, `0x10` up to 64 bits, `1e400`, `-1e400`, `undefined`, `Infinity`, `-Infinity` and an empty array element read as a member value, an element and the whole text. Refused: letters and digits outside ASCII in a key without quotes, a `//` comment where the pinned corpus has none, a zero byte in a string of a Text, an octal number beyond a BigInteger, and more text behind such a number or word that is the whole text. An InStream that holds a zero byte is not read by these rules but by those of `json-stream-zero-byte`.",
    tests: "No Microsoft test. al-runner issues 9817 and 10870.",
    probe: "Corpus PR 2797, codeunit 80504 \"LT AY Json ReadFrom Tolerant\", ReadFrom_RepeatedKey_* to ReadFrom_BrokenObject_*: 244 texts read by the type and by JsonToken, from a Text and from an InStream; codeunit 93056 \"Resource Json Tests\", GetResourceAsJson_ZeroByte_*. Corpus PR 2810, codeunit 72505 \"LT JsT ReadFrom\", ReadFrom_NumberForms_*: every sign, leading zero, point, fraction and exponent as one grid of 647 texts.",
    awaiting: Awaiting {
        issues: &[9817, 10870],
        cases: &[
            r#"corpus-pr2797:"LT AY Json ReadFrom Tolerant""#,
            r#"corpus-pr2797:"Resource Json Tests""#,
            r#"corpus-pr2810:"LT JsT ReadFrom"/ReadFrom_NumberForms_NoSign"#,
            r#"corpus-pr2810:"LT JsT ReadFrom"/ReadFrom_NumberForms_Minus"#,
            r#"corpus-pr2810:"LT JsT ReadFrom"/ReadFrom_NumberForms_Plus"#,
        ],
        since: "2026-12-25",
    },
}

ListSearchJson => {
    id: "list-search-json",
    assumed: "`List.Contains`, `IndexOf`, `LastIndexOf` and `Remove` on a List of JsonObject, JsonArray, JsonValue or JsonToken: an answer that does not look at a value of a kind the pinned corpus does not find (al-builtins `json/search_eq.rs`, `Compared::skipped`): a number with a fraction or a point, a Boolean, or a date, time or other value that AL set, at any depth of either side, or a Text that holds unknown characters such as a call stack. Three such answers: a variable searched by itself, or by another name or handle of the same content, is found (a Boolean true that is the whole element is pinned); two objects with other keys are not equal, also inside an object or array; and in a List of JsonToken an object is not equal to an array or null, an array not equal to null or an integer number, and an integer number not equal to an array. The same answers beside integer numbers, texts and null are pinned. Refused, as before: a pair of scalars no cell compares (two Decimals, two Booleans inside a container, a number read from text against null), an array longer than the one searched, an undefined, raw or infinite number at any depth, and a JsonToken that was never assigned or that a method used before its first `ReadFrom`.",
    tests: "No Microsoft test. al-runner issue 8173.",
    probe: "Follows corpus PR 1742 (codeunits 87295 and 87296, pinned), whose cases do not find these kinds. Corpus PR 2849, codeunit 87296 \"List Json Search Neighbors\": 50 contents read from text, each against every other one in all four list types, as the member of an object and as an element of an array, and each variable searched by itself; measured on a local BC, version in the pull request.",
    awaiting: Awaiting {
        issues: &[8173],
        cases: &[
            r#"corpus-pr2849:"List Json Search Neighbors"/JsonToken_EveryPairOfContents_FindsTheSameContent"#,
            r#"corpus-pr2849:"List Json Search Neighbors"/JsonObject_EveryPairOfContents_FindsTheSameContent"#,
            r#"corpus-pr2849:"List Json Search Neighbors"/JsonToken_EveryPairOfMembers_FindsTheSameContent"#,
            r#"corpus-pr2849:"List Json Search Neighbors"/JsonToken_EveryPairOfElements_FindsTheSameContent"#,
            r#"corpus-pr2849:"List Json Search Neighbors"/JsonToken_SameVariable_EveryContent_Found"#,
            r#"corpus-pr2849:"List Json Search Neighbors"/JsonValueArrayObject_SameVariable_EveryContent_Found"#,
            r#"corpus-pr2849:"List Json Search Neighbors"/JsonValue_SetByType_EveryPair_Search"#,
            r#"corpus-pr2849:"List Json Search Neighbors"/JsonValue_SetByType_SameVariable_Found"#,
        ],
        since: "2026-12-25",
    },
}

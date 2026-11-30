ListSearchJson => {
    id: "list-search-json",
    assumed: "`List.Contains`, `IndexOf`, `LastIndexOf` and `Remove` on a List of JsonObject, JsonArray, JsonValue or JsonToken compare the searched value with each element by content, not by handle (al-builtins `json::list_search_equal`, called by `collections::search_eq`): the same handle is equal; two objects are equal when they have the same keys (case counts, order does not) with equal values, and not equal when the key sets differ; two arrays of the same length are equal element by element in order; of scalars (the element first) an Integer or a number ReadFrom read without a fraction equals another of the same number, a Text equals the same Text (case and blanks count), null equals null, and an integer number is not equal to a Text, a number with a fraction or null, nor a Boolean to a Text. Runs only for these pairs; a List of JsonToken only for tokens of objects. Refused, as before: every other pair of scalars (a Decimal, a Boolean, a Code, a date or time value, a BigInteger against an Integer the other way round, an undefined or infinite value), arrays of different lengths, an object against an array or a scalar, and a token of a scalar or an array.",
    tests: "No Microsoft test. Lost passes of a partner suite (al-runner issue 9783); the partner suite is not evidence.",
    probe: "Corpus PR 1742 (open), collections/ListSearchJson.al, codeunits 87295 and 87296: the same handle, equal content, copies, clones, changes after Add, key order, read-back handles, the add-if-missing loop and content that differs a little, measured on the three majors of the corpus CI matrix with identical results.",
    awaiting: Awaiting {
        issues: &[9783],
        cases: &[r#"corpus-pr1742:"List Json Search""#, r#"corpus-pr1742:"List Json Search Neighbors""#],
        since: "2026-11-30",
    },
}

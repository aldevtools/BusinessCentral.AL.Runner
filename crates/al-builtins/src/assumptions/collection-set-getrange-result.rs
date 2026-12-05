CollectionSetGetRangeResult => {
    id: "collection-set-getrange-result",
    assumed: "The Boolean result of `Dictionary.Set(Key, Value, var OldValue)`, `List.Set(Index, Value)`, `List.Set(Index, Value, var OldValue)` and `List.GetRange(Index, Count, var Result)` when AL code uses it (al-builtins `collections/used_result.rs`). Dictionary.Set answers true when the key was present and false when it added the key, for a Text, Integer or Code key and an Integer, Text or Decimal value. List.Set and List.GetRange answer true in range, also GetRange of no items from the index Count + 1; out of range (an index below 1 or past the end, a negative count, a range past the end) they answer false without raising and leave OldValue and Result as they were. The last error after a false answer is 'An invalid argument was passed to a 'List' data type method.' with code ArgumentOutOfRange for `Set(Index, Value, var OldValue)` at index 0 and Count + 1, for `Set(Index, Value)` at Count + 1 and for `GetRange(0, 1, Result)`; after every other false answer it is an error whose text and code are not pinned. Served for a List of Text or Integer (`Set(.., var OldValue)`, GetRange) and a List of Text (`Set(Index, Value)`), with Integer index and count. Other item, key and value kinds, a non-Integer index or count, and the lists of Enum.Names and Enum.Ordinals keep main's answer (refused, and the two-argument List.Set raising out of range). The statement forms are unchanged.",
    tests: "No Microsoft test. Measured by the probe below on BC on Linux, majors 27, 28 and 29 (standalone extension, then the corpus file).",
    probe: "Corpus PR 1889, collections/CollSetResult.al (\"LT Coll Set Result\" :23-:379), al-runner issue 10181.",
    awaiting: Awaiting {
        issues: &[10181],
        cases: &[r#"corpus-pr1889:"LT Coll Set Result""#],
        since: "2026-12-03",
    },
}

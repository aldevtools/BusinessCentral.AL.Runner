ListReadOnlyChange => {
    id: "list-read-only-change",
    assumed: "Insert, Set, RemoveAt or RemoveRange on the read-only list of Enum.Names() or Enum.Ordinals() raises NotSupportedOperation also with an index or a range outside the list; Set with an old value then raises ArgumentOutOfRange instead. With the result used, these calls answer false and leave that error as the last error. (The statement with arguments inside the list is pinned.)",
    tests: "No Microsoft test.",
    probe: "corpus PR 2770",
}

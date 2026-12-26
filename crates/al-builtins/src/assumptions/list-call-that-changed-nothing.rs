ListCallThatChangedNothing => {
    id: "list-call-that-changed-nothing",
    assumed: "Inside a foreach over a list, a List call that changes nothing leaves the loop running: an Insert, RemoveAt, RemoveRange or Set with an index or a range past the end of the list that raises or answers false, a Remove of a value the list does not hold, AddRange of an empty list and RemoveRange of 0 items. (A List.Set that raises is measured by corpus PR 2491, merged and not pinned yet.)",
    tests: "No Microsoft test.",
    probe: "corpus PR 2770",
}

HttpGetValuesTarget => {
    id: "http-get-values-target",
    assumed: "HttpHeaders.GetValues as a statement adds the values at the end of a List that already holds items, and raises the CopyArray length error for more values than an array holds. It blanks the elements of an array after the values. More values than the array holds answer false and leave a filled array; a reader of the last error then finds the CopyArray length error (ArrayLengthMismatch), also over an earlier error. For the name '' that is not there on request, response and client headers, a reader of the last error after a used result finds InvalidHeader, and on response headers a statement raises it. Into the read-only List of Enum.Names() a used result answers false and leaves it, and a statement raises NotSupportedOperation; a used result there leaves that error as the last error. (A used result appending to a List and answering false for a blank array are pinned.)",
    tests: "No Microsoft test.",
    probe: "corpus PR 2770",
}

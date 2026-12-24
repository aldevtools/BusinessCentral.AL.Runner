HiddenPartTypedRowSaved => {
    id: "hidden-part-typed-row-saved",
    assumed: "A row a test typed into a part that a Visible expression of its control or of a group around it hid as the page opened is saved where a shown part's typed row is: at the host's Close and OK, before a host action, before a host SetValue and before a write into another part. This holds whether the expression has turned true since or is still false.",
    tests: "Tests that type into a part whose Visible is bound to a variable that a page trigger sets, then close the page or step on the host without moving in the part.",
    probe: "The corpus:\"LT Part Hidden Save Tests\" probe.",
}

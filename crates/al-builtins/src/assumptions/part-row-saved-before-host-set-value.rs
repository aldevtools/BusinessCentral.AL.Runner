PartRowSavedBeforeHostSetValue => {
    id: "part-row-saved-before-host-set-value",
    assumed: "A SetValue on a control of a host page that is not a Document page, while a part holds a typed row that is not saved (a new row or an edited one), saves that row first (Insert or Modify with its triggers), as on a Document host (corpus:\"LT QI SP Tests\"/QI_PartNewRow_ThenHostSetValue QI_PartNewRow_ThenHostSetValue, corpus:\"LT QI SP Tests\"/QI_PartEditedRow_ThenHostSetValue QI_PartEditedRow_ThenHostSetValue); then the host field validates.",
    tests: "Microsoft tests that type a line into a subform of a host other than a Document page, then set a host field; and the corpus cases that do the same on a Card host.",
    probe: "The corpus:\"LT QI SP Tests\" probe (QI_PartNewRow_ThenHostSetValue, QI_PartEditedRow_ThenHostSetValue) on a Card host.",
}

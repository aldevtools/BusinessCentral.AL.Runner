LookupMoveErrorDropsRefresh => {
    id: "lookup-move-error-drops-refresh",
    assumed: "A host Next from the first row of the view, or a host First from its last row, that is the first call after a TestField.Lookup left the refresh of the OnValidate's CurrPage.Update(false) for later, and whose own OnAfterGetCurrRecord raises an error that closes the TestPage, drops that refresh: the same variable opens again as a fresh page and its next move reads once. Measured on every Business Central major the probe runs on, on the Y15LookupThreeFieldLink.al host shape. A move error that leaves the page open keeps the refresh as before. Refused when an error closes the page in a move that carries the refresh in any other shape: Previous, Last, Next from another row, First from another row, a later call after the Lookup, or an error raised elsewhere than OnAfterGetCurrRecord. On the probe's host page (a top-level List page with OnModifyRecord and OnAfterGetCurrRecord and without OnAfterGetRecord, one ListPart linked by three fields), a TestField.Lookup on the page's own control bound to a field of a page's global record outside the repeater, with an OnValidate, whose OnLookup returns true while the cursor is on a stored row the test typed into, saves that row before the control takes the picked value: OnModifyRecord runs, then the table's OnModify when it answered true, then the control's OnValidate; a row OnModifyRecord denied is not saved by a later move either. A save that raises an error is refused; every other page keeps main's path.",
    tests: "No Microsoft test: al-runner issue 8503.",
    probe: "Corpus pull request 1467 (merged, not pinned yet), tests/al-language/testpage/LookupLeftMoveStops.al:368 (Next_MoveReadFails), :450 (First_MoveReadFails); the save before the Lookup's value: the same file at corpus fbf82892, :582 (Next_SaveDenied) and :613 (Next_SaveWorks), on every supported major.",
    awaiting: Awaiting {
        issues: &[8503],
        cases: &[r#"corpus-pr1467:"LLM Lookup Move Stops""#],
        since: "2026-11-20",
    },
}

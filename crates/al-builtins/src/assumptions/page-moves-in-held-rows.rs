PageMovesInHeldRows => {
    id: "page-moves-in-held-rows",
    assumed: "TestPage First, Last, Next and Previous, and Filter.SetFilter (a text or an empty one), on a page with a repeater that the test opened itself with OpenEdit or OpenView: a Worksheet or a List of its own, or the only part of a Card or Document, a ListPart linked by fields without a Provider. The page declares one of the measured row trigger sets (OnFindRecord; OnFindRecord and OnNextRecord; OnFindRecord, OnAfterGetRecord and OnAfterGetCurrRecord; all four; OnAfterGetRecord and OnAfterGetCurrRecord) and no OnNewRecord, OnInsertRecord or OnDeleteRecord, has no page extension, subscriber, SourceTableView or tree, reads in its primary key, ascending, and holds its whole view inside one load of rows. A move goes to a row the page holds and never asks OnFindRecord('-') or ('+') or OnNextRecord; First on the first row, changed or not, and First without a row run and save nothing; Last on a page with the blank line runs the blank line once before it reads the last row, twice from the last row, and twice without a row, where it answers No; Next from the last row onto the blank line runs that line only; First and Last off the untouched blank line insert nothing. A test filter saves a changed row, asks OnFindRecord('-') and lands on the first row of the new view without OnNextRecord(-1). A page with OnFindRecord and no row trigger is not asked OnFindRecord('=') for the row a move goes to.",
    tests: "No Microsoft test: al-runner issue 11770 (the reporter's repro on real Business Central) and the walks of the probe on a local OnPrem w1 BC of major 28 minor 5.",
    probe: "tests/al-language/testpage/moves/HeldRowMoves.al (corpus pull request PENDING): 133 walks of 1,917 steps on 23 pages, each step with its answer, the row shown and the triggers that ran.",
    awaiting: Awaiting {
        issues: &[11770],
        cases: &[r#"corpus-prPENDING:"TP HRM Held Row Moves""#],
        since: "2026-12-25",
    },
}

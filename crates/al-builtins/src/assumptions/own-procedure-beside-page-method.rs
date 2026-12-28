OwnProcedureBesidePageMethod => {
    id: "own-procedure-beside-page-method",
    assumed: "A procedure named like a platform page method does not hide it from `CurrPage` in the code of the page or of a page extension. `SaveRecord`, `Update`, `SetSelectionFilter`, `ObjectId`, `Run` and `RunModal` reach the platform method from both; `Close`, `SetTableView`, `SetRecord`, `GetRecord` and `Activate` from page extension code only (page code runs the own procedure). The own procedure may be declared in the page or the extension with any access modifier, have attributes, another return value or further procedures of the name (measured with two, three and five, with or without one that takes no parameter), and for the record methods take a `var Record` of any table, temporary or not. The argumentless methods but `Activate` do so without parentheses too. `Update` with one argument reaches the platform method where no own `Update` takes one argument, and so does the bare `Update(false)` in page code beside one own `local` `Update()`; beside an own `Update(Integer)` or `Update(Text)` the argument type picks (`local` or public in page code, `local` in the calling extension). The page type changes none of these answers. `Run` and `RunModal` reach the platform method, where the runner refuses to run a page that is already open. `SetSelectionFilter` into a record of another table than the page's raises 'The table IDs do not match.'. One form differs: `CurrPage.SaveRecord()` in page code beside an own `internal` `SaveRecord` is pinned on a ListPart and carries no mark, runs the platform method on a CardPart, and keeps the refusal on every other page type, where no cell measured it. Every other form keeps the procedure lookup; so `CurrPage.Update()` beside own `Update` procedures that all take parameters is not run, although BC runs the platform method there too.",
    tests: "No Microsoft test. An outside report has a page that declares a procedure named like a CurrPage method.",
    probe: "Corpus PR 3022, codeunit 54741 \"OPM Own Method Tests\", codeunit 65317 \"OPM2 Own Method Tests\" and codeunit 65710 \"OPM3 Own Method Count Tests\": measured on a local container with standalone apps.",
    awaiting: Awaiting {
        issues: &[12339],
        cases: &[
            r#"corpus-pr3022:"OPM Own Method Tests""#,
            r#"corpus-pr3022:"OPM2 Own Method Tests""#,
            r#"corpus-pr3022:"OPM3 Own Method Count Tests""#,
        ],
        since: "2026-12-28",
    },
}

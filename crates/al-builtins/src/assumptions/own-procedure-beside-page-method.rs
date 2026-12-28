OwnProcedureBesidePageMethod => {
    id: "own-procedure-beside-page-method",
    assumed: "A page or page extension that sees exactly one procedure of a platform page method's name, with that method's signature (no parameters and no return value; `ObjectId` returns Text; `SetSelectionFilter` takes one `var Record`), still calls the platform method from `CurrPage`. In page code with the procedure in the page (any access modifier): `SaveRecord`, `Update`, `SetSelectionFilter`, `ObjectId`, `Run`, `RunModal`; `SaveRecord`, `Update` and `ObjectId` also without parentheses. In page extension code with the procedure `local` in that extension: `SaveRecord`, `Update`, `Close`, `SetSelectionFilter`, `ObjectId`, `Run`; with the procedure `protected` in the extended page: `SaveRecord`, `Update`, `Close`. Beside a `local` or public `Update(Integer)` in page code, `Update` with a Boolean, bare or on `CurrPage`, calls the platform method. Beside an own `Update()` without parameters, `CurrPage.Update` with one argument also calls the platform method (page code with the procedure in the page, extension code with it `local` there), and so does the bare `Update(false)` in page code when the procedure is `local`. The page type changes none of these answers. `Run` and `RunModal` reach the platform method, where the runner refuses to run a page that is already open. Every other form keeps the procedure lookup. `CurrPage.SaveRecord()` on a ListPart beside an internal procedure is pinned and carries no mark.",
    tests: "No Microsoft test. An outside report (al-runner issue 12339) has a page that declares a procedure named like a CurrPage method.",
    probe: "Corpus PR 3022, codeunit 54741 \"OPM Own Method Tests\": measured on a local container with a standalone app, with Card, CardPart, List, Document, Worksheet, NavigatePage and hosted ListPart pages.",
    awaiting: Awaiting {
        issues: &[12339],
        cases: &[r#"corpus-pr3022:"OPM Own Method Tests""#],
        since: "2026-12-28",
    },
}

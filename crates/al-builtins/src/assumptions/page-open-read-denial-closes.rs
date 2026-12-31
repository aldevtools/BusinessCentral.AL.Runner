PageOpenReadDenialCloses => {
    id: "page-open-read-denial-closes",
    assumed: "A read denial (code DB:ClientReadDenied) raised by the page's own OnAfterGetRecord while the page opens its first row, caught by an `asserterror` in an AL frame above the one that opened the page, is `Page <Caption, else name> has to close.` with the code FormAbort:Permission. The `asserterror` in the opening frame itself reads the denial; for OpenEdit that answer is this assumption too. Every fact by equality: a List over a stored table, opened by OpenView, OpenEdit, or a Trap()-taken `Page.Run(Page::X)` or page variable `Run()` with no built-in method call on the variable before it (procedures of the page may have run, leaving Rec's fields blank); or a Card only by such a variable `Run()`. The page declares no property but PageType, SourceTable, Caption and UsageCategory, no trigger but OnAfterGetRecord, OnQueryClosePage and OnClosePage, and no control but a repeater and fields, bound to a stored field of Rec, that set only ApplicationArea and have no trigger. No page extension and no subscriber to the page, no record handed to the page, not from a RunObject action, and opened by codeunit code with no other object's code on the call stack. A TryFunction or a Codeunit.Run with its result used catching it, Page.RunModal without a variable, OpenNew, a page handler on a non-modal open, another trigger, another page type, a CaptionML without Caption, a load during which another page open started, and every other page keep the earlier behavior. A page variable's RunModal of such a List without OnQueryClosePage and OnClosePage, with no other call on the variable and its ModalPageHandler declared, its result used or not, is for an `asserterror` in any frame the denial text with the code ClientPageAbort:FormAbort; OpenEdit stays refused for every catcher but `asserterror`.",
    tests: "No Microsoft test. Al-runner issues 12432, 12574 and 12618.",
    probe: "Corpus PR 3037 (merged, not pinned yet) and, for a used RunModal result and a page procedure before Run, corpus PR 3124 (open), codeunit \"PERM PageOpen Read Denial\", measured on every supported BC version.",
    awaiting: Awaiting {
        issues: &[12432, 12574, 12618],
        cases: &[
            r#"corpus-pr3037:"PERM PageOpen Read Denial""#,
            r#"corpus-pr3124:"PERM PageOpen Read Denial""#,
        ],
        since: "2026-12-30",
    },
}

PageOpenReadDenialCloses => {
    id: "page-open-read-denial-closes",
    assumed: "A read denial (code DB:ClientReadDenied) raised by the page's own OnAfterGetRecord while the page opens its first row, caught by an `asserterror` in an AL frame above the one that opened the page, is `Page <Caption, else name> has to close.` with the code FormAbort:Permission. The `asserterror` in the opening frame itself reads the denial, as before. Every fact by equality: a List or Card over a stored table, no page extension and no subscriber to the page, opened by OpenView, OpenEdit or a page run (static or through a page variable) that a Trap() takes, with no record handed to the page. A TryFunction or a Codeunit.Run with its result used catching it, RunModal, OpenNew, a page handler, another trigger, another page type, a CaptionML without Caption and every other page keep the earlier behavior.",
    tests: "No Microsoft test. Al-runner issue 12432.",
    probe: "Corpus PR 3037 (open), codeunit \"PERM PageOpen Read Denial\", measured on every supported BC version.",
    awaiting: Awaiting {
        issues: &[12432],
        cases: &[r#"corpus-pr3037:"PERM PageOpen Read Denial""#],
        since: "2026-12-30",
    },
}

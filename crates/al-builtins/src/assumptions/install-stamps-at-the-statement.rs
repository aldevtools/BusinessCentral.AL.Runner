InstallStampsAtTheStatement => {
    id: "install-stamps-at-the-statement",
    assumed: "A row install code wrote holds, in SystemCreatedAt and SystemModifiedAt, the time the statement that wrote it ran: an insert, a later change, and DataTransfer.CopyRows, whose rows of one call hold one time. So the stamps of the rows of several install routines of one app follow the order the routines ran in. A read, outside install code, of such a stamp of a row of a table that an app with two or more install routines in one part writes, or that install code copied rows into.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2697, tests/al-language-install-session/IsoInstallStampTests.al, codeunit 75437 \"LT ISO Install Stamp Tests\" (ADR-046 amendment 11). Only the corpus bump that pins it deletes this entry.",
    awaiting: Awaiting {
        issues: &[11009],
        cases: &[r#"corpus-pr2697:"LT ISO Install Stamp Tests""#],
        since: "2026-12-24",
    },
}

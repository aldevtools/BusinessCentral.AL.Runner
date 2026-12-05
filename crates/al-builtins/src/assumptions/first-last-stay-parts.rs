FirstLastStayParts => {
    id: "first-last-stay-parts",
    assumed: "TestPage First() on a top-level List, Worksheet, Card, Document or ListPlus host with parts, and Last() on such a List or Worksheet host, that lands on the row the host already stands on runs no trigger and no OnAfterGetCurrRecordEvent subscriber of any part, and every part keeps the row it stands on; the host runs what the call runs for it. Served when the host stood on a stored row it had not changed (on the Card host also after a SetValue: it saves the row), no part waits for a refresh, the host did not read the row of its unlinked ListPart, the host's triggers changed no value a link reads, and every part not removed by its AccessByPermission is a CardPart or ListPart, open, unchanged, holding no parts, not on a new line, untouched by the test since it opened but for moves and reads, with no kept view of its own Update, no OnFindRecord or OnNextRecord, and a link of field and const terms only, without Provider (no link, a SubPageView, a SourceTableView of its own, a Visible expression and an empty part are measured). Every other stay refuses: Last on a Card, Document or ListPlus host (a second Last there answers No), other host or part page types, a stay after a SetValue on a host other than the Card host, a new row, a part a test changed, filtered or moved onto a new line, a filter, field(filter(...)) or provider link.",
    tests: "No Microsoft test: al-runner issue 10369 (the reporter's repro on BC 29.1, a sourceless FactBox and a linked ListPart of a List host re-ran on a First that stayed).",
    probe: "tests/al-language/testpage/parts/FirstStayParts.al (corpus pull request PENDING): 35 cells on List, Card, Document, ListPlus and Worksheet hosts, observed on a BC 29.1 service tier; First and Last on the current row (cells 1-9, 20-21, 24-35), after part moves (18-19), an action with CurrPage.Update(false) (14-15) and a SetValue (22-23).",
    awaiting: Awaiting {
        issues: &[10369],
        cases: &[r#"corpus-prPENDING:"TP FSP First Stay Tests""#],
        since: "2026-12-05",
    },
}

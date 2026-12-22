ByValueSubscriberView => {
    id: "by-value-subscriber-view",
    assumed: "A record a subscriber of a codeunit's or a table's event takes by value (custom or platform event, the publisher's parameter by value or `var`) is a new record variable with the publisher record's field values, loaded fields and temporary-ness on a fresh view: filter group 0, the primary key ascending, no filters, no marks, no page link, no SetAutoCalcFields, ReadIsolation Default, the session company. A filter in filter group 1 stays, because the session holds it for the table. Nothing the subscriber changes on the copy's view reaches the publisher.",
    tests: "Corpus PR 2500 (aldevtools/BusinessCentral.AL.Language.Tests, merged, not yet pinned), record/filters/ByValueSubscriberViewTests.al and the files beside it (ByValueSubscriberCompanyTests.al, ByValueSubscriberFieldsTests.al, ByValueSubscriberGroup1Tests.al, ByValueSubscriberPageLinkTests.al, ByValueSubscriberTemporaryTests.al, ByValueSubscriberTempToPlainTests.al), measured on a local Business Central.",
    probe: "Corpus PR 2500 (merged, not yet pinned), its cells. Still to measure: a subscriber of a page's or a report's event, a CRM table, a table extension's event, the sender a table's event hands by value.",
    awaiting: Awaiting {
        issues: &[10586],
        cases: &[r#"corpus-pr2500:"BVM Fresh View Tests""#],
        since: "2026-12-22",
    },
}

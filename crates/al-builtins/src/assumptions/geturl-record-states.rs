GetUrlRecordStates => {
    id: "geturl-record-states",
    assumed: "GetUrl(ClientType::Web, Default or Windows, Company, ObjectType::Page, Id, Record | RecordRef [, UseFilters [, Layout]]) with a positive page id answers for a temporary record, a RecordRef opened temporary, a marked record, marked only and marked only without a mark what it answers for a stored record: with 5 arguments or UseFilters false the bookmark of the key at the current position (a temporary record gives the bookmark of its own key), a mark does not change it; with UseFilters true no bookmark and the plain page address. Every value is identical on the three BC majors of the probe's CI run. Each state is served alone and without a filter: a temporary record with a filter, a mark or marked only, marked only with a filter, and a marked record with a filter and UseFilters true keep main's refusal. Measured for page 21, a record of one table with a primary key of one Code[20] field, and the Web, Windows and Default client types; any other page or key keeps main's refusal; the Phone, Tablet and Desktop client types keep main's answer.",
    tests: "A partner suite sends GetUrl links of record variables in many states (al-runner issue 6924); no Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2365, tests/al-language/metadata/platform-tables/GetUrlRecordStates.al: page 21 with a stored record, a record that is not inserted, a temporary record, RecordRef.Open(.., true), a filter on the key, a filter on another field, marked, marked only and marked only without marks, for a Record and a RecordRef, with 5 arguments, UseFilters false and true, on the Web, Windows and Default client types.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2365:"GUR GetUrl Matrix""#],
        since: "2026-12-17",
    },
}

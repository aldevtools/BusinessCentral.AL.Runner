GetUrlPageRecordFiveArguments => {
    id: "geturl-page-record-five-arguments",
    assumed: "GetUrl(ClientType::Default or Windows, Company, ObjectType::Page, Id, Record | RecordRef) without UseFilters (5 arguments) answers what UseFilters false answers: the company as a path segment (none for the empty company) and `runpage?page=<Id>&bookmark=<position of the record>`, no filter; page 0 with a RecordRef gives the empty text. GetUrl(ClientType::Default, Windows or Web, Company, Report, Table, Codeunit, Query or XMLport, Id, RecordRef) with 5 arguments gives the empty text, and so does the same call of ClientType::Default or Windows with Report or Table and UseFilters false. Web with a Report, Codeunit, Query or XMLport and a RecordRef (5 arguments) gives the empty text. Every value is identical on the three BC majors of the probe's CI run. Refused: a Record (not a RecordRef) with Report, Table, Codeunit, Query or XMLport and 5 arguments for the three client types, UseFilters true for these types with Default and Windows, a closed RecordRef.",
    tests: "A partner suite stores a link in a Record Link with GetUrl(ClientType::Windows, CompanyName(), ObjectType::Page, PageId, RecRef) (al-runner issue 6924). 9 tests of that suite use it; no Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2098, tests/al-language/metadata/platform-tables/GetUrlPageRecordClients.al: SixForms (Default, Windows, Web, 5 arguments against UseFilters false and true, Record and RecordRef), CompanyForms (session company, a name with a space, the empty company), FilterForms (key range, non key field, both), BaseRecords_RecordRef_FiveArguments (Customer, Purchase Order, Warehouse Pick), KeyValues (blank, one character, full length, special characters, lower case, digits), ObjectTypes (page 21, page 0, an unknown page, Report, Table, Codeunit, Query, XMLport).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2098:"GUP GetUrl Page Record""#],
        since: "2026-12-10",
    },
}

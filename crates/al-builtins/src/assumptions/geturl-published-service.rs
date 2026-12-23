GetUrlPublishedService => {
    id: "geturl-published-service",
    assumed: "GetUrl for SOAP, OData, ODataV4 and Api of a codeunit, page or query that a published web service row names, without a record. The row is a published Tenant Web Service row for an object of the program, or the Web Service row of a fresh tenant for a page or codeunit. SOAP gives <server>/WS/<company>/{Codeunit|Page}/<service> for a codeunit and a page and the empty text for a query. OData and ODataV4 give <server>/ODataV4/Company('<company>')/<service> for a page and a query and the empty text for a codeunit. Api gives the empty text. The service name is written with blanks, the minus sign, the full stop and the underscore as an underscore and the ampersand as _x0026_; letters and digits stay, and the name starts with a letter. For a Tenant Web Service row the company is the session company for all four types, the empty text for SOAP and ODataV4 (no company part), or a company that does not exist for SOAP (written as given); for a fresh tenant's row it is the session company. Unpublished rows do not count: a codeunit whose rows are all unpublished gives the empty text, and a codeunit or page with several Tenant Web Service rows gives the address of the published one that is first by service name, ignoring case, whatever was inserted or published first. With a record, such a page gives the pinned record form with the name of that service.",
    tests: "An outside repro asks the SOAP address of a codeunit it publishes itself (al-runner issue 10004).",
    probe: "Corpus PR 2593, tests/al-language/session-system/session/GetUrlPublishedOwnObject.al (codeunit \"OC Ws Url Tests\"), observed equal on all three majors. The fresh tenant's page 42 and codeunit 1801: tests/al-language-geturl-service-objects/GetUrlServiceObjects.al on the corpus default branch (P42Published_NoRecord, Cu1801Published_NoRecord), not yet in the pinned corpus.",
    awaiting: Awaiting {
        issues: &[10004],
        cases: &[r#"corpus-pr2593:"OC Ws Url Tests""#],
        since: "2026-12-23",
    },
}

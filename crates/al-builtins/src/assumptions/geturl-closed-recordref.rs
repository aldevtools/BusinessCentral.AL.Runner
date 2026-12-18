GetUrlClosedRecordRef => {
    id: "geturl-closed-recordref",
    assumed: "GetUrl(ClientType, Company, ObjectType, Id, RecordRef [, UseFilters]) with a RecordRef that is not open (never opened, or opened and closed), an object type of Page, Report or Table with a positive id, and a client type of Web, Default, Windows, Current, SOAP, OData, ODataV4, Api, Phone, Tablet or Desktop, in a test-client session: GetUrl returns the empty text and raises no error (a TryFunction around it returns true). Right after the call GetLastErrorCode is RecordNotOpened and GetLastErrorText is `The record is not open.`. With the four public base address settings the empty text is measured for the 11 client types (Page 21, 5 arguments); GetLastErrorCode and GetLastErrorText are not measured there and are served as on the tier without the settings. Not covered, and left as before: an id of 0 or less, another object type, the 7-argument form with a layout, a web-service session.",
    tests: "No Microsoft test. A partner suite calls GetUrl with a RecordRef (al-runner issue 6924); the main corpus pins the Web form with a page and 5 arguments (P109_GetUrl_Overload3_ClosedRecordRef).",
    probe: "Written, not pushed while corpus pushes are on hold: tests/al-language/metadata/platform-tables/GetUrlMissingIdsAndStates.al, codeunit GUM Closed RecordRef (local corpus commit d65e697d0 on the probe branch of corpus PR 2365; the three current BC majors: both states, 11 client types, forms 5 arguments, false and true, Page 21, Page 99999, Report 6, Table 18), and tests/al-language-https-geturl-shapes-a, codeunit LT HS Closed RecordRef (local corpus commit 7c0bdce02, branch probe-10703-geturl-https-shapes: Closed_5Args_Default_To_Web, _SOAP_To_Api, _Current_To_Desktop). Needed beyond them: GetLastErrorCode after the call on a tier with public base addresses.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &["no-open-probe:GetUrlMissingIdsAndStates"],
        since: "2026-12-18",
    },
}

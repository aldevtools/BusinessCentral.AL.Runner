QueryOverVirtualTable => {
    id: "query-over-virtual-table",
    assumed: "Query.Open of a query with a data item over a table that BC computes raises 'A query cannot be based on a virtual table. Please contact your system administrator.' (code DB:Ok), with its result used or not; the trigger OnBeforeOpen runs first, on every Open, and an error of the trigger comes instead. Install code gets the same error, so the install fails (a query over CodeUnit Metadata in OnInstallAppPerCompany). Measured for 78 platform tables (`platform::computed_by_bc`), for a query with one data item, filters, a DataItemTableFilter, TopNumberOfRows or a Count column, and for a data item joined to an app's table on either side (inner, left, right, full and cross join). SaveAsXml, SaveAsCsv and SaveAsJson of a variable, and the static Query.SaveAsXml and Query.SaveAsCsv, run the trigger once and write the file of a query without rows (XML: the empty document; CSV: the header line; JSON: the opening bracket only), then raise the same error when their result is dropped and answer No, with that error as the last error, when it is used. A platform table that BC stores (Active Session, Server Instance, NAV App Installed App, Installed Application, Published Application, Application Object Metadata, Tenant Media, Tenant Media Set, Media) does not raise. A platform table outside the measured ones keeps the runner's answer.",
    tests: "No Microsoft test: the queries of the System Application read only the stored tables User, Device and Web Service.",
    probe: "Corpus pull request 2777, codeunits \"Query Over Virtual Table\" and \"Query Over Virtual Table OnPr\"",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2777:"Query Over Virtual Table""#, r#"corpus-pr2777:"Query Over Virtual Table OnPr""#],
        since: "2026-12-24",
    },
}

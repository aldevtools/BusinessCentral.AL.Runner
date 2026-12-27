ObjectIdRequired => {
    id: "object-id-required",
    assumed: "An object of the kinds table, table extension, page, page extension, codeunit, report, report extension, query, xmlport, enum, enum extension, permission set and permission set extension that is declared without an id is AL0114 (al-sema `alcodes/object_id.rs`). A compile refusal ends before any test runs, so it carries no flagged-pass mark.",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2362 (merged, not pinned yet), https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2362: must-not-compile 5510 to 5522, one case per kind.",
    awaiting: Awaiting {
        issues: &[10944],
        cases: &["must-not-compile:5510-table-without-id", "must-not-compile:5511-tableextension-without-id", "must-not-compile:5512-page-without-id", "must-not-compile:5513-pageextension-without-id", "must-not-compile:5514-codeunit-without-id", "must-not-compile:5515-report-without-id", "must-not-compile:5516-reportextension-without-id", "must-not-compile:5517-query-without-id", "must-not-compile:5518-xmlport-without-id", "must-not-compile:5519-enum-without-id", "must-not-compile:5520-enumextension-without-id", "must-not-compile:5521-permissionset-without-id", "must-not-compile:5522-permissionsetextension-without-id"],
        since: "2026-12-27",
    },
}

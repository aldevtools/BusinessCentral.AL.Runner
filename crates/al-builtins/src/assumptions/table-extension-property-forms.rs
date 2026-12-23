TableExtensionPropertyForms => {
    id: "table-extension-property-forms",
    assumed: "AL0404 (`Property '<name as written>' is not allowed on a table extension.`) at `Clustered` or `Unique` on a key and at `AutoIncrement` or `SqlTimestamp` on a field that a table extension adds, in the forms the pinned cases (must-not-compile 1415, 1491 and 1498, each `true` in the usual letter case) do not hold: the value `false`; another letter case of the name or the value; a disabled or Removed key, a key on a field of the base table or on a system field, two of them on one key and one of them twice; AutoIncrement on a Text field, a FlowFilter and a Removed field, SqlTimestamp on an Integer field; a base table that is temporary or of another app. No AL0404 for a value that is no boolean literal (the compiler gives AL0220) nor in an app in which member order (al-sema `alcodes/member_order.rs`) finds an error: measured for a property after the keys section, whose AL0104 and AL0198 are the only errors; the app as the scope is a choice (al-sema `alcodes/table_extension_properties.rs`). A compile refusal ends before any test runs, so it carries no flagged-pass mark.",
    tests: "No Microsoft test. The AL compilers 16.2, 17.0, 18.0 and 30.0, each with the symbols of its BC major, give the same codes for every form above.",
    probe: "Corpus pull request 2640 (open), https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2640: must-not-compile 5413 (the forms of a key), 5414 (the forms of a field), 5415 (a base table of another app), 5416 (a property after the keys section) and 5417 (a value that is no boolean literal). Not awaited: 5417, whose AL0220 the front end does not decide.",
    awaiting: Awaiting {
        issues: &[11264],
        cases: &["must-not-compile:5413-tableext-key-clustered-unique-forms", "must-not-compile:5414-tableext-field-autoincrement-sqltimestamp-forms", "must-not-compile:5415-tableext-of-dependency-table-key-and-field-properties", "must-not-compile:5416-tableext-key-unique-then-property-after-keys"],
        since: "2026-12-23",
    },
}

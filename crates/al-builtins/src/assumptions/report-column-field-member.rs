ReportColumnFieldMember => {
    id: "report-column-field-member",
    assumed: "AL0132 ('<Type>' does not contain a definition for '<Member>') for a report column whose source is `<item>.<field>.<member>`, or that with `()` in a column without property, where `<item>` is the column's own data item or one it is nested in, or the data item a reportextension's `add` names and holds the column, `<field>` is a Decimal or Integer field the item's table declares, and `<member>` is no method of that type: in any letter case, quoted or not, with or without blanks around the dots, whatever the data item name, with a Caption on the field or the column (al-sema `reports/column_source.rs`). A compile refusal ends before any test runs, so it carries no flagged-pass mark.",
    tests: "Corpus must-not-compile 3840 pins the Decimal shape of al-runner issue 10928. The other shapes: the AL compilers 16.2.28.57946, 17.0.34.45391 and 18.0.39.10160 give the same AL0132 for each case of the probe.",
    probe: "Corpus pull request 2738 (open), https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2738: must-not-compile 6200-6214.",
    awaiting: Awaiting {
        issues: &[10928],
        cases: &["must-not-compile:6200-report-column-member-undotted", "must-not-compile:6201-report-column-member-dot-only", "must-not-compile:6202-report-column-member-blank-only", "must-not-compile:6203-report-column-member-field-caption", "must-not-compile:6204-report-column-member-column-caption", "must-not-compile:6205-report-column-member-quoted-field", "must-not-compile:6206-report-column-member-quoted-member", "must-not-compile:6207-report-column-member-other-case", "must-not-compile:6208-report-column-member-blanks-around-dots", "must-not-compile:6209-report-column-member-call", "must-not-compile:6210-report-column-member-integer", "must-not-compile:6211-report-column-member-nested-own", "must-not-compile:6212-report-column-member-nested-parent", "must-not-compile:6213-report-column-member-reportextension", "must-not-compile:6214-report-column-member-namespaced-table"],
        since: "2026-12-24",
    },
}

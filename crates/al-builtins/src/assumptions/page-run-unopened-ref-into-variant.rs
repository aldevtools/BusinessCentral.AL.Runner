PageRunUnopenedRefIntoVariant => {
    id: "page-run-unopened-ref-into-variant",
    assumed: "`Page.Run(Card, V)` with a Variant that holds a RecordRef that is not open raises the pinned Conversion error (corpus:\"LT RUO Page Run Tests\"/Card_NeverOpened and the four other states there) also when the RecordRef came into the Variant another way than `V := R`: passed directly to a by-value Variant parameter, returned by a function (as a RecordRef or as a Variant), read from an array of RecordRef or of Variant, or copied from another Variant; and when the RecordRef was closed on another table than the page's. A RecordRef bound to a `var` Variant parameter refuses, as on main: BC does not compile that call.",
    tests: "No Microsoft test (al-runner issue 10647, review of PR 11682).",
    probe: "Written: corpus PR 2757 (open), tests/al-language/datatypes/recordref/data-type/LTRUOProbe.Codeunit.al, 9 tests of 6 states each, green on a local Business Central 28 container; its CI measures every supported major. Must-not-compile case 6216 there: a RecordRef passed to a `var` Variant parameter (AL0133).",
    awaiting: Awaiting {
        issues: &[10647],
        cases: &[
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_Assigned"#,
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_PassedByValue"#,
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_PassedByValueTwice"#,
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_PassedAfterAssign"#,
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_ReturnedRecordRef"#,
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_ReturnedVariant"#,
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_ArrayOfRecordRef"#,
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_ArrayOfVariant"#,
            r#"corpus-pr2757:"LT RUO Page Run Tests"/Card_NotOpen_VariantCopied"#,
        ],
        since: "2026-12-24",
    },
}

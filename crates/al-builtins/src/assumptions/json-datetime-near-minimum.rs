JsonDatetimeNearMinimum => {
    id: "json-datetime-near-minimum",
    assumed: "AsDateTime and GetDateTime of a JSON text, by the UTC instant of the text: 0001-01-01 00:00 is 0DT; an instant before it, by at most 14 hours, is that time of day on 0001-01-01; 0001-01-02 00:00 is 0000-01-01 00:00. Every other instant is itself. A text in the exact form 0001-01-01T00:00:00Z is pinned and does not run through this entry.",
    tests: "No Microsoft test run on BC for this shape here. An outside suite (al-runner issue 6924) inserts such a value.",
    probe: "Corpus PR 2690 (merged, not yet in the pin), tests/al-language/json/json/JsonBlankDateTimeText.al; corpus PR 2709 (open), tests/al-language/json/json/JsonDateTimeNearMinimumText.al: offsets, decimals and the second day.",
    awaiting: Awaiting {
        issues: &[11507],
        cases: &[
            r#"corpus-pr2690:"JSON BlankDateTime Tests""#,
            r#"corpus-pr2709:"JSON DateTime NearMin Tests""#,
        ],
        since: "2026-12-24",
    },
}

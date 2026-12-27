FilterTextMemberCaption => {
    id: "filter-text-member-captions",
    assumed: "In a filter text the value of an Enum or Option field is its caption, or the member name of an Option without a caption. The caption stands in single quotes, inner single quotes doubled, when it holds one of `( ) & | < > =` or `..`, or starts with a single quote; a blank at an end does not quote it, and a caption of blanks alone keeps the quotes it had. This is the text of GetFilter, GetFilters, FieldRef.GetFilter, GetView and a FilterPageBuilder's GetView with field names, and of a record that received the filter by CopyFilter or SetView. CopyFilter from an Enum or Option field to a Text field raises BC's type error. SetFilter reads back a caption BC writes: an Option caption, and an Enum caption that starts with `%` or `@`. An error text, a request page or TestPage filter and a query keep the unquoted caption. Marked only where the answer is not the one the runner gave before.",
    tests: "No Microsoft test: al-runner issue 12212 (a user's repro, GetFilter of an Enum caption with parentheses, on BC 27.5 and 29.2).",
    probe: "Corpus pull request 2963 (open, held): tests/al-language/datatypes/record/setfilter/FilterTextEnumCaption.al, FilterTextEnumWays.al and FilterTextEnumReads.al, on local Business Central 28.5 and 29.0 containers. The text of the CopyFilter error past its first sentence is from a standalone app on a local BC 28.5 container.",
    awaiting: Awaiting {
        issues: &[12212],
        cases: &[r#"corpus-pr2963:"PKF GetFilter Enum Caption""#, r#"corpus-pr2963:"PKF GetFilter Option Caption""#, r#"corpus-pr2963:"PKF GetFilter Ways""#, r#"corpus-pr2963:"PKF GetFilter Reads""#],
        since: "2026-12-27",
    },
}

FilterGroupAbove255 => {
    id: "filter-group-above-255",
    assumed: "A filter set while FilterGroup is 256 or higher is dropped: it filters no row, GetFilters, GetFilter, GetView and HasFilter do not show it, ModifyAll and DeleteAll reach every row, and FilterGroup() returns the number. The filters of the other groups stay in force. CopyFilters from a record in such a group into a record in filter group 0 sets the target's current group to that number.",
    tests: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2825 (open, not yet pinned). record/filters/FilterGroupHighNumbers.al, codeunit BV2 Filter Groups: SetRange in groups 0 to 10, 254 to 258, 265, 266, 511, 512, 1000 and 65536; SetFilter, SetView, SetRecFilter, CopyFilters, a FieldRef of a RecordRef and a FlowFilter field in group 256.",
    probe: "Pin corpus PR 2825 with the next corpus bump. Not measured, main's answer kept: the current group of the target after CopyFilters from a group below 256 or into a target outside group 0.",
    awaiting: Awaiting {
        issues: &[11354],
        cases: &[r#"corpus-pr2825:"BV2 Filter Groups""#],
        since: "2026-12-25",
    },
}

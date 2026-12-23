CopyFiltersFilterGroup => {
    id: "copy-filters-filter-group",
    assumed: "Target.CopyFilters(Source) on two Record variables of a database table, not both temporary, also puts the target into the source's current filter group. The group the target stood in is not kept. This holds whatever the two groups are, and whether the source holds filters and a set of another variable stands in filter group 1 or not. Not measured, the target keeps its group as before: two temporary records.",
    tests: "No Microsoft test. al-runner issue 10646: the reporter's repro calls CopyFilters from a variable that stands in filter group 1.",
    probe: "Corpus pull request 2583 (open), the CopyFilters_* cases (object names \"REC FG1 CG <cell>\"): the target's filter group and the filters of groups 0, 1 and 2 after CopyFilters.",
    awaiting: Awaiting {
        issues: &[10646],
        cases: &[
            r#"corpus-pr2583:"REC FG1 CG SetSrcG1"/CopyFilters_SetSrcG1"#,
        ],
        since: "2026-12-23",
    },
}

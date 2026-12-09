SessionCultureDeViewText => {
    id: "session-culture-de-view-text",
    assumed: "In a session whose culture is de-DE (`--culture de-DE`, ADR-012 amendment 2026-12-08), the view and filter-list text of one filter shape is served: a filter on a Decimal field written with `>` and one value. A view writes that value with a point (`VERSION(1) SORTING(Cell) WHERE(Dec=FILTER(>20.5))` from `GetView`), while `GetFilter` and `GetFilters` of that field write the culture text (`GetFilter` = `>20,5`, `GetFilters` = `Dec: >20,5`). `SetView` accepts exactly the view text `GetView` writes for this shape and stores the filter so `GetFilter` reads `>20,5`; `CopyFilter` copies it. A Record serves GetView, GetFilters, SetView and CopyFilter through this shape only, a RecordRef serves GetView, GetFilters and SetView (al-vm `views.rs` `culture_filters_measured`, `culture_view_text_measured`); every other filter expression, every filter on another field type, an ORDER clause, a view without WHERE and every other view text refuse through `crate::culture`.",
    tests: "No Microsoft test. A real de-DE Business Central session (BC 27.5, probe app 51100) measured on 2026-12-09 produced, after `RecordRef.Field(3).SetFilter('>20,5')` on a Decimal field named `Dec`, `RecordRef.GetView` = `VERSION(1) SORTING(Cell) WHERE(Dec=FILTER(>20.5))` and `GetFilter` = `>20,5`. The customer test NAVTest `TestGetFilterViewByVariant` sets that `GetView` text back with `SetView` and asserts `GetFilter` = `>20,5`.",
    probe: "A corpus case run in a de-DE session: SetFilter `>20,5` on a Decimal field, GetView, GetFilters, GetFilter, the same view text back through SetView, and a refused view text outside the shape.",
    awaiting: Awaiting {
        issues: &[10444, 10456],
        cases: &["no-open-probe:SessionCultureProbe"],
        since: "2026-12-09",
    },
}

RunPageViewOrderWithoutSorting => {
    id: "run-page-view-order-without-sorting",
    assumed: "An action whose `RunPageView` has `order()` and no `sorting()` opens its page in the order the page itself has: the `order()` is ignored, its `where()` applies. Measured with `RunPageMode = Create` and `Edit`. Flagged: such a run.",
    tests: "No Microsoft test.",
    probe: "Corpus PR @NEW@ (open), \"LT POM Tests\".",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr@NEW@:"LT POM Tests""#],
        since: "2026-12-22",
    },
}

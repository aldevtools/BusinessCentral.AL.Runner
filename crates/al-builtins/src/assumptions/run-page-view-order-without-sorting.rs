RunPageViewOrderWithoutSorting => {
    id: "run-page-view-order-without-sorting",
    assumed: "An action whose `RunPageView` has `order()` and no `sorting()` opens its page in the order the page itself has: the `order()` is ignored, its `where()` applies. Measured with `RunPageMode = Create` and `Edit`. Flagged: such a run.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMb ByPageType\".",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr2511:"PAG OMb ByPageType""#],
        since: "2026-12-22",
    },
}

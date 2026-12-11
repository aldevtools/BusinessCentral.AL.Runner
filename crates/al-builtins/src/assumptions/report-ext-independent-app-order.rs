ReportExtIndependentAppOrder => {
    id: "report-ext-independent-app-order",
    assumed: "The report extensions of two apps with no dependency path between them, at least one of the apps holding several report extensions of the report, apply app by app, the app whose id sorts first (and whose name sorts the same way) first, each app's extensions in object id order (dataset, triggers, Report.WordXmlPart). Not the labels of such a report and not its request page (both stay refused). One extension in each of two or more such apps is measured and needs no assumption: the order is the app id text, ascending, whatever the names (reports/extensions/IndependentAppsOrderRule.al, apps E B D F).",
    tests: "No Microsoft test. An outside report: two report extensions from apps that do not depend on each other, reached through Report.WordXmlPart, pass on real BC (one extension in each app).",
    probe: "Not written yet: a report of app A extended by two extensions of app B and one of app D (and the same with the app names in the other order), whose dataset column order tells whether the apps apply by app id with each app's extensions in object id order. Tracked in al-runner issue 10582.",
    awaiting: Awaiting {
        issues: &[10582],
        cases: &["no-open-probe:IndependentAppsSeveralExtensionsRule"],
        since: "2026-12-11",
    },
}

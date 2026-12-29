ReportExtIndependentAppOrder => {
    id: "report-ext-independent-app-order",
    assumed: "The report extensions of apps with no dependency path between them, at least one of the apps holding several report extensions of the report (two, three or four such apps, one to three extensions each), apply app by app, the app whose id (text, ascending) sorts first first, whatever the names, each app's extensions in object id order. Apps on one dependency path apply dependency first, whatever the object ids, so one app that holds the report's extensions and that the other apps depend on, those not depending on each other, applies first and the others follow in app id order. Three or more apps on one path chain that step pair by pair. Where the object ids give the same order, where the extensions change only OnPreRendering and for the pinned consumer and owner pair, the order along a path needs no assumption. Where some pairs of the extending apps have a path and others have none, the same rule holds: the extending apps in app id order, and before each app the extending apps among its dependencies, also in app id order, walked through apps that do not extend the report too, each app once. Dataset columns and data items, every trigger kind (each kind through all extensions before the next), Report.WordXmlPart and request page fields and triggers follow that one order. The labels follow it too, for one app or any number of apps, where every extension that adds labels declares exactly one label and no caption label. Two labelled extensions of one app (object id order) and of two apps on one path are measured; more apps on one path chain those steps. Any other two extensions that add labels are refused when the dataset is written. An extension without an object id is refused. One extension in each of two or more apps without a path is measured and needs no assumption: the order is the app id text, ascending, whatever the names (reports/extensions/IndependentAppsOrderRule.al, apps E B D F).",
    tests: "No Microsoft test. An outside report: two report extensions from apps that do not depend on each other, reached through Report.WordXmlPart, pass on real BC (one extension in each app). A second outside report: on a dependency path with falling ids the dependency's extension applies first (al-runner issue 10582).",
    probe: "Corpus pull request 2134 (branch probe-10582-several-report-ext, head 4249242de; closed, its commits merged on the corpus default branch), reports/extensions/SeveralExtensionsOrder.al: TwoApps_* from :96, ThreeApps_* :276, FourApps_* :456, DependencyPath_A2B1_* :492, DependencyPath_A2B2D1_* :528 (ids falling along the path, triggers in both), measured on the latest minor of majors 27, 28 and 29 (39 of 39 cells). Corpus pull request 2717 (head 3040969e4), RMIModifyAddedDataItems.Codeunit.al, extensions 68753 to 68755 against the Base Application extensions of reports 302 and 35; corpus pull request 2736, codeunit \"RLI Lower Id Tests\" (measured locally on the 28 series, minor 5). Tracked in al-runner issue 10582.",
    awaiting: Awaiting {
        issues: &[10582],
        cases: &[
            r#"corpus-pr2134:"RPT SV Order Tests"/TwoApps_M2B1_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/ThreeApps_M2B1D1_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/FourApps_M2B3D1F2_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/DependencyPath_A2B1_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/DependencyPath_A2B2D1_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/DependencyPath_A2B2D1_Labels"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/DependencyPath_A2B2D1_RequestPage"#,
            r#"corpus-pr2736:"RLI Lower Id Tests"/LowerIdInTheDependentApp_NoItemInCommon_SaveAsXml"#,
        ],
        since: "2026-12-11",
    },
}

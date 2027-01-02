ReportExtIndependentAppOrder => {
    id: "report-ext-independent-app-order",
    assumed: "The report extensions of apps with no dependency path between them, at least one of the apps holding several report extensions of the report (two, three or four such apps, one to three extensions each), apply app by app, the app whose id (text, ascending) sorts first first, whatever the names, each app's extensions in object id order. The same for one app that holds the report's extensions and that the other apps depend on, those not depending on each other: that app's extensions apply first, the others in app id order, also where a dependent app's extension has an object id below one of the holder's, but only where the order of those two extensions cannot be seen: no data item that both modify, add columns to or place their own data items at, and not report triggers in both, nor a request page section in both, nor labels in both. Any other extension of a dependent app with a lower id than one of the holder's is refused (its order is not measured). Dataset columns and data items, every trigger kind (each kind through all extensions before the next), Report.WordXmlPart, labels and request page fields and triggers follow that one order. One extension in each of two or more such apps is measured and needs no assumption: the order is the app id text, ascending, whatever the names (reports/extensions/IndependentAppsOrderRule.al, apps E B D F).",
    tests: "No Microsoft test. An outside report: two report extensions from apps that do not depend on each other, reached through Report.WordXmlPart, pass on real BC (one extension in each app).",
    probe: "Corpus branch probe-10582-several-report-ext (head 4249242de, corpus pull request 2134), reports/extensions/SeveralExtensionsOrder.al: TwoApps_* from :96, ThreeApps_* :276, FourApps_* :456, DependencyPath_A2B1_* :492, DependencyPath_A2B2D1_* :528, measured on the latest minor of majors 27, 28 and 29 (39 of 39 cells). A dependent app's extension with a lower id: corpus pull request 2717 (head 3040969e4), RMIModifyAddedDataItems.Codeunit.al, where extensions 68753 to 68755 modify or add columns to data items of the Base Application extensions 99000858 and 99000965 of reports 302 and 35; its extensions always name an added data item, and the case where neither names an item of the other is corpus pull request 2736, codeunit \"RLI Lower Id Tests\" (measured locally on the 28 series, minor 5). Tracked in al-runner issue 10582.",
    awaiting: Awaiting {
        issues: &[10582],
        cases: &[
            r#"corpus-pr2134:"RPT SV Order Tests"/TwoApps_M2B1_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/ThreeApps_M2B1D1_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/FourApps_M2B3D1F2_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/DependencyPath_A2B1_DatasetAndTriggers"#,
            r#"corpus-pr2134:"RPT SV Order Tests"/DependencyPath_A2B2D1_DatasetAndTriggers"#,
            r#"corpus-pr2736:"RLI Lower Id Tests"/LowerIdInTheDependentApp_NoItemInCommon_SaveAsXml"#,
        ],
        since: "2026-12-11",
    },
}

ReportDependencySiblingItems => {
    id: "report-dependency-sibling-items",
    assumed: "A report extension may modify (one or more of the six data item triggers, no property) and add columns to a data item that a report extension of an app it directly depends on adds with addbefore or addafter of a nested data item of the report. The triggers run kind by kind, each kind through the extensions in the order they apply, around the item's own trigger. The extensions of the depended-on app apply first, also with a higher object id, where the order of the two cannot be seen. In a run that writes no dataset, CurrReport.Break in OnBeforePreDataItem or OnAfterPreDataItem leaves the item without rows, and CurrReport.Skip in OnBeforeAfterGetRecord or OnAfterAfterGetRecord, on an item with no item nested in it, changes nothing: the item's own trigger and every later trigger still run. These starts run: Report.SaveAs by id to an XML stream; SaveAs to an XML stream on a report variable, for added columns only; RunModal of a report variable with its request page, also with a request page field of the extension; Run of a report variable with its request page closed by Cancel, by an error in the handler or by a handler that ends without an action (BC closes that page as Cancel does). Run closed by OK and every other start are refused.",
    tests: "No Microsoft test. An outside report: al-runner issue 10582.",
    probe: "Corpus pull request 2717 (head 3040969e4), RMIModifyAddedDataItems.Codeunit.al: ten cells on report 302 (RunModal with its request page) and two on report 35 (SaveAs to XML on a report variable). Codeunit 67569 \"Rpt Multi-Line DataItem View\" runs report 302 with Run, closed by Cancel and by an error in the handler. Codeunit \"LT Y42 Rq Left Open\" pins that a request page its handler leaves open closes as Cancel and the report does not run. Corpus pull request 2727, codeunit 68756 \"RMI Run Added DataItems\": Run closed by OK, refused until it is green on every version.",
    awaiting: Awaiting {
        issues: &[10582],
        cases: &[
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_DemandAll_EveryTriggerKindRunsThroughBothExtensionsInObjectIdOrder"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_DemandSalesOrders_ServiceAndAssemblyItemsBreakButTheirPrePostTriggersRun"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_DemandAssemblyComponents_SalesAndServiceItemsBreakButTheirPrePostTriggersRun"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_ZeroRemainingQuantity_NoRowTriggerForTheLineButPreAndPostTriggersRun"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_BreakInOnBeforePreDataItem_TheTestLineIsNotReadAndLaterTriggersStillRun"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_BreakInOnAfterPreDataItem_TheTestLineIsNotReadAndLaterTriggersStillRun"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_SkipInOnBeforeAfterGetRecord_DoesNotStopTheRowOrTheOtherTriggers"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_SkipInOnAfterAfterGetRecord_DoesNotStopTheOtherTriggers"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_RowWrittenInTheTriggers_OwnTriggerSeesTheOnBeforeWriteNotTheOnAfterWrite"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_RequestPageFieldOfTheExtension_TriggersReadTheValueSetInTheHandler"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ColumnOnAddedDataItem_ServiceLedgerEntry_DatasetHoldsOneValuePerRow"#,
            r#"corpus-pr2717:"RMI Modify Added DataItems"/ColumnOnAddedDataItem_CapacityLedgerEntry_DatasetHoldsOneValuePerRow"#,
        ],
        since: "2026-12-24",
    },
}

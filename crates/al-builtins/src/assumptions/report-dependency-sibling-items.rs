ReportDependencySiblingItems => {
    id: "report-dependency-sibling-items",
    assumed: "A report extension may use a data item that a report extension of its own app, or of an app it depends on directly or through other apps, adds at any place (addfirst, addlast, addbefore, addafter, or nested in an added item), also a temporary one, where the item's name is unique for the consumer: modify it with one or more of the six data item triggers and no property other than RequestFilterFields (which sets no filter on the item), add columns to it, or place or nest its own items at it. An added item may link with DataItemLinkReference to a data item of the report above its parent. The triggers run kind by kind, each kind through the extensions in the order they apply, around the item's own trigger. CurrReport.Break in OnBeforePreDataItem or OnAfterPreDataItem leaves the item without rows; CurrReport.Skip in OnBeforeAfterGetRecord or OnAfterAfterGetRecord leaves the row out of the dataset, and the items nested in the item do not run for it. The item's own trigger and every later trigger still run. These starts run: Report.SaveAs by id to an XML stream with empty parameters, also with a RecordRef; SaveAs to an XML stream with empty parameters on a report variable; Run and RunModal of a report variable from outside the report, and Report.Run and Report.RunModal by id, without the request page or with it closed by OK or Cancel (also closed by an error of the handler or by a handler that ends without an action); Report.Execute by id with empty parameters; SaveAsXml in the handler of a RunModal. No [ReportHandler] takes a served Run or RunModal. Refused: Print, WordXmlPart, RunRequestPage, Execute with a parameters text or a RecordRef or of a variable, a SaveAs in another format or with parameters or of a variable with a RecordRef, SaveAsPdf and SaveAsExcel from the handler, and SaveAsXml closing a Run that is not modal.",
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

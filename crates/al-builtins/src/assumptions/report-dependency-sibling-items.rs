ReportDependencySiblingItems => {
    id: "report-dependency-sibling-items",
    assumed: "A report extension may modify (one or more of the six data item triggers, no property) and add columns to a data item that a report extension of an app it directly depends on adds with addbefore or addafter of a nested data item of the report. The triggers run kind by kind, each kind through the extensions in the order they apply, around the item's own trigger. The extensions of the depended-on app apply first, also with a higher object id, where the order of the two cannot be seen.",
    tests: "No Microsoft test. An outside report: al-runner issue 10582.",
    probe: "Corpus pull request 2717 (head 3040969e4), RMIModifyAddedDataItems.Codeunit.al: ten cells on report 302 (RunModal with its request page) and two on report 35 (SaveAs to XML on a report variable).",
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

//! A FlowFiltered record handed by value to a ListPart page's procedure (al-runner issue 13037): the copy has the view of
//! a fresh record in the shapes corpus PR 3333 (record/filters/ByValuePagePartProcedureView.al, merged, not pinned yet) and corpus PR 3348 (open) measure, flagged by
//! `by-value-page-flowfilter`. Every neighbor shape keeps the refusal.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};

const SRC: &str = include_str!("../fixtures/13037-by-value-page-flowfilter/ByValuePageFlowFilter.al");

#[test]
fn a_flowfiltered_record_handed_to_a_part_page_procedure_gets_a_fresh_view_in_the_measured_shapes() {
    let o = run(SRC, "FFP S Served");
    let want = [
        "Served_ProcedureOfOnAfterGetRecord",
        "Served_ProcedureOfOnAfterGetRecord_WithNo",
        "Served_LocalRecordFromProcedure",
        "Served_ProcedureOfOnValidate",
        "Served_OnValidateDirect",
        "Served_TestMethodToPageVariable",
    ]
    .map(|name| (name, PASS, true));
    check(&o, &want);
    let o = run(SRC, "FFP S Follow Up");
    let want = ["Served_NoOnlyFromOnValidate", "Served_ObsoleteCalleeFromATestMethod"].map(|name| (name, PASS, true));
    check(&o, &want);
}

/// Each neighbor runs in a test codeunit of its own: a test after a refused one of the same codeunit is not trusted.
#[test]
fn the_flowfiltered_hand_offs_no_cell_measures_keep_the_refusal() {
    let neighbors = [
        ("FFP N Other Page Type", "CalleeOtherPageType_Refused"),
        ("FFP N Other Key", "OtherKey_Refused"),
        ("FFP N Group 2", "FlowFilterInGroup2_Refused"),
        ("FFP N Marks", "Marked_Refused"),
        ("FFP N Load Fields", "LoadFieldsAfterRead_Refused"),
        ("FFP N Try Callee", "TryFunctionCallee_Refused"),
        ("FFP N Table Callee", "TableCallee_Refused"),
        ("FFP N DrillDown", "FromOnDrillDown_Refused"),
        ("FFP N List Caller", "FromAListPage_Refused"),
        ("FFP N Helper", "FromACodeunitProcedure_Refused"),
        ("FFP N Handler Attribute", "FromATestWithHandlers_Refused"),
        ("FFP N Global", "Global_Refused"),
        ("FFP N Stored Part", "PartNotTemporary_Refused"),
        ("FFP N Two Params", "TwoParameters_Refused"),
        ("FFP N Test Global", "GlobalFromATestMethod_Refused"),
        ("FFP N Other Filter", "FilterOffThePrimaryKey_Refused"),
        ("FFP N Three Filters", "ThreeFlowFilters_Refused"),
        ("FFP N Card Variable", "PageVariableOfACard_Refused"),
        ("FFP N Attribute", "CardProcedureWithAnAttribute_Refused"),
        ("FFP N Isolation", "ReadIsolation_Refused"),
        ("FFP N OnValidate Local", "LocalFromOnValidate_Refused"),
        ("FFP N Obsolete Card", "ObsoleteCalleeFromACard_Refused"),
        ("FFP N Pending Load", "PendingLoadFields_Refused"),
        ("FFP N Stored From Test", "StoredPartFromATest_Refused"),
        ("FFP N Card From Test", "CardCalleeFromATest_Refused"),
        ("FFP N Try From Test", "TryFunctionFromATest_Refused"),
        ("FFP N Plain Codeunit", "PlainCodeunitProcedure_Refused"),
    ];
    for (codeunit, test) in neighbors {
        check(&run(SRC, codeunit), &[(test, VIEW_REFUSED, false)]);
    }
    // The xRec itself runs through `xrec-rec-one-view`, as on main.
    check(&run(SRC, "FFP N XRec"), &[("XRec_Refused", VIEW_REFUSED, true)]);
}

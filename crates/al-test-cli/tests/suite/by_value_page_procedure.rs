//! A record handed by value from a Card to a procedure of its ListPart or of the Card itself (al-runner issue 9839):
//! the copy has the view of a fresh record in the shapes corpus PR 1780 (record/filters/ByValuePagePartProcedureView.al,
//! open) measures, flagged by `by-value-page-procedure`. The shapes it does not measure keep main's refusal. The AL is the
//! neighbor app's (tests/neighbors/9839-byvalue-page-procedure), one copy.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};

const SRC: &str = include_str!("../../../../tests/neighbors/9839-byvalue-page-procedure/src/ByValuePageProcedure.al");

#[test]
fn a_record_handed_from_a_card_to_a_page_procedure_gets_a_fresh_view_in_the_measured_shapes() {
    let o = run(SRC, "BVPP N Probe Cells");
    // No filter (nothing to drop) and the codeunit control (pinned by corpus:"BVV By Value View Tests") are not flagged.
    let want = [
        (
            "ByValue_HostRecToPartProc_FromOnAfterGetRecord_HostOpenedWithoutFilter",
            PASS,
            false,
        ),
        (
            "ByValue_HostRecToPartProc_FromOnAfterGetRecord_HostOpenedWithRangeOnNo",
            PASS,
            true,
        ),
        (
            "ByValue_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger",
            PASS,
            true,
        ),
        ("ByValue_HostRecToPartProc_FromOnAction", PASS, true),
        ("ByValue_PageLocalRecToOwnProc", PASS, true),
        ("ByValue_PageGlobalRecToOwnProc", PASS, true),
        ("ByValue_PageLocalRecToPartProc", PASS, true),
        ("ByValue_PageLocalRecToCodeunitProc_Control", PASS, false),
        ("ByValue_HostRecToPartProc_FromOnOpenPage", PASS, true),
        ("ByValue_PageLocalRecToOwnProc_FromOnOpenPage", PASS, true),
        (
            "ByValue_Route_OpenView_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger",
            PASS,
            true,
        ),
        (
            "ByValue_Route_OpenEdit_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger",
            PASS,
            true,
        ),
        (
            "ByValue_Route_RunModal_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger",
            PASS,
            true,
        ),
        (
            "ByValue_Route_RunPageHandler_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger",
            PASS,
            true,
        ),
        (
            "ByValue_Route_OpenView_PageLocalRecToOwnProc_FromOnOpenPage",
            PASS,
            true,
        ),
        (
            "ByValue_Route_OpenEdit_PageLocalRecToOwnProc_FromOnOpenPage",
            PASS,
            true,
        ),
        (
            "ByValue_Route_RunModal_PageLocalRecToOwnProc_FromOnOpenPage",
            PASS,
            true,
        ),
        (
            "ByValue_Route_RunPageHandler_PageLocalRecToOwnProc_FromOnOpenPage",
            PASS,
            true,
        ),
        ("ByValue_Route2_OpenView_HostRecToPartProc_FromOnAction", PASS, false),
        ("ByValue_Route2_OpenEdit_HostRecToPartProc_FromOnAction", PASS, false),
        ("ByValue_Route2_RunModal_HostRecToPartProc_FromOnAction", PASS, true),
        (
            "ByValue_Route2_RunPageHandler_HostRecToPartProc_FromOnAction",
            PASS,
            true,
        ),
        ("ByValue_Route2_OpenView_PageLocalRecToOwnProc", PASS, true),
        ("ByValue_Route2_OpenEdit_PageLocalRecToOwnProc", PASS, true),
        ("ByValue_Route2_RunModal_PageLocalRecToOwnProc", PASS, true),
        ("ByValue_Route2_RunPageHandler_PageLocalRecToOwnProc", PASS, true),
        ("ByValue_Route2_OpenView_PageGlobalRecToOwnProc", PASS, true),
        ("ByValue_Route2_OpenEdit_PageGlobalRecToOwnProc", PASS, true),
        ("ByValue_Route2_RunModal_PageGlobalRecToOwnProc", PASS, true),
        ("ByValue_Route2_RunPageHandler_PageGlobalRecToOwnProc", PASS, true),
        ("ByValue_Route2_OpenView_PageLocalRecToPartProc", PASS, true),
        ("ByValue_Route2_OpenEdit_PageLocalRecToPartProc", PASS, true),
        ("ByValue_Route2_RunModal_PageLocalRecToPartProc", PASS, true),
        ("ByValue_Route2_RunPageHandler_PageLocalRecToPartProc", PASS, true),
        ("ByValue_Route2_OpenView_HostRecToPartProc_FromOnOpenPage", PASS, false),
        ("ByValue_Route2_OpenEdit_HostRecToPartProc_FromOnOpenPage", PASS, false),
        ("ByValue_Route2_RunModal_HostRecToPartProc_FromOnOpenPage", PASS, true),
        (
            "ByValue_Route2_RunPageHandler_HostRecToPartProc_FromOnOpenPage",
            PASS,
            true,
        ),
        (
            "ByValue_Route2_OpenView_HostRecToPartProc_FromOnAfterGetRecord_AfterNext",
            PASS,
            true,
        ),
        ("ByValue_Global_RunTrap_LocalToGlobalOwnProc_FromOnAction", PASS, true),
        ("ByValue_Global_OpenView_LocalToGlobalOwnProc_FromOnAction", PASS, true),
        ("ByValue_Global_OpenEdit_LocalToGlobalOwnProc_FromOnAction", PASS, true),
        ("ByValue_Global_RunModal_LocalToGlobalOwnProc_FromOnAction", PASS, true),
        (
            "ByValue_Global_RunPageHandler_LocalToGlobalOwnProc_FromOnAction",
            PASS,
            true,
        ),
        ("ByValue_Global_RunTrap_LocalToGlobalOwnProc_FromOnOpenPage", PASS, true),
        (
            "ByValue_Global_OpenView_LocalToGlobalOwnProc_FromOnOpenPage",
            PASS,
            true,
        ),
        (
            "ByValue_Global_OpenEdit_LocalToGlobalOwnProc_FromOnOpenPage",
            PASS,
            true,
        ),
        (
            "ByValue_Global_RunModal_LocalToGlobalOwnProc_FromOnOpenPage",
            PASS,
            true,
        ),
        (
            "ByValue_Global_RunPageHandler_LocalToGlobalOwnProc_FromOnOpenPage",
            PASS,
            true,
        ),
    ];
    check(&o, &want);
}

/// Each neighbor runs in a test codeunit of its own: a test after a refused one of the same codeunit is not trusted.
#[test]
fn the_page_procedure_shapes_no_cell_measures_keep_the_refusal() {
    let neighbors = [
        ("BVPP N Rec To Own", "RecToOwnProc_Refused"),
        ("BVPP N Open Page Global", "GlobalToOwnProc_FromOnOpenPage_Refused"),
        ("BVPP N Group 2", "Group2FilterToOwnProc_Refused"),
        ("BVPP N Secondary Key", "SecondaryKeyToOwnProc_Refused"),
        ("BVPP N Two Params", "OwnProcWithTwoParams_Refused"),
        ("BVPP N Other Page", "ProcOfAPageThatIsNoPart_Refused"),
        ("BVPP N XRec", "XRecToOwnProc_Refused"),
        ("BVPP N Array", "GlobalArrayElementToOwnProc_Refused"),
        ("BVPP N Other Table", "GlobalOfAnotherTableToOwnProc_Refused"),
        (
            "BVPP N Get Record Local",
            "LocalToPartProc_FromOnAfterGetRecord_Refused",
        ),
        ("BVPP N New Record", "LocalToOwnProc_FromOnNewRecord_Refused"),
        ("BVPP N Validate", "LocalToOwnProc_FromFieldOnValidate_Refused"),
        ("BVPP N Open New", "LocalToOwnProc_FromOnOpenPage_OpenNew_Refused"),
        ("BVPP N Stored Part", "RecToStoredListPartProc_Refused"),
        ("BVPP N Same Table Part", "RecToListPartOfTheCardsTableProc_Refused"),
        ("BVPP N FactBox", "RecToFactBoxPartProc_Refused"),
        ("BVPP N View", "LocalToOwnProc_CardWithSourceTableView_Refused"),
        ("BVPP N List Page", "LocalToOwnProc_FromAListPage_Refused"),
        (
            "BVPP N Run Modal Used",
            "LocalToOwnProc_RunModalWithItsResultUsed_Refused",
        ),
        (
            "BVPP N Table View Run",
            "LocalToOwnProc_PageVariableSetTableViewThenRun_Refused",
        ),
        (
            "BVPP N Set Record Modal",
            "LocalToOwnProc_PageVariableSetRecordThenRunModal_Refused",
        ),
        ("BVPP N Lookup Mode", "LocalToOwnProc_PageVariableLookupMode_Refused"),
        ("BVPP N New Then View", "LocalToOwnProc_OpenNewThenView_Refused"),
        ("BVPP N View Then Edit", "LocalToOwnProc_OpenViewThenEdit_Refused"),
        ("BVPP N Lookup", "LocalToOwnProc_LookupModeInOnOpenPage_Refused"),
        ("BVPP N Try Own", "LocalToATryFunctionOwnProc_Refused"),
        ("BVPP N Global To Global", "GlobalRecToAGlobalOwnProc_Refused"),
        (
            "BVPP N Next Then First",
            "RecToPartProc_OnAfterGetRecordAfterNextThenFirst_Refused",
        ),
        ("BVPP N Last", "RecToPartProc_OnAfterGetRecordAfterLast_Refused"),
        ("BVPP N Previous", "RecToPartProc_OnAfterGetRecordAfterPrevious_Refused"),
        ("BVPP N GoToKey", "RecToPartProc_OnAfterGetRecordAfterGoToKey_Refused"),
        (
            "BVPP N Filter",
            "RecToPartProc_OnAfterGetRecordAfterTestPageFilter_Refused",
        ),
        (
            "BVPP N Update",
            "RecToPartProc_OnAfterGetRecordAfterCurrPageUpdate_Refused",
        ),
    ];
    let outcomes: Vec<_> = neighbors.iter().flat_map(|(codeunit, _)| run(SRC, codeunit)).collect();
    // XRecToOwnProc is also flagged: the card's OnOpenPage hands out Rec and xRec with one view (`xrec-rec-one-view`,
    // corpus PR 2490), and the action writes xRec's view before it passes xRec. A refused test is no pass.
    let want: Vec<_> = neighbors
        .iter()
        .map(|&(codeunit, test)| (test, VIEW_REFUSED, codeunit == "BVPP N XRec"))
        .collect();
    check(&outcomes, &want);
}

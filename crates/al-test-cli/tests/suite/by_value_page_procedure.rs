//! A record handed by value from a Card page to a procedure of its ListPart or of the Card itself (al-runner issue 9839):
//! the copy has the view of a fresh record in the shapes corpus PR 1780 (record/filters/ByValuePagePartProcedureView.al,
//! open) measures, flagged by `by-value-page-procedure`. The shapes it does not measure keep main's refusal. The AL is the
//! neighbor app's (tests/neighbors/9839-byvalue-page-procedure), one copy.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};

const SRC: &str = include_str!("../../../../tests/neighbors/9839-byvalue-page-procedure/src/ByValuePageProcedure.al");

#[test]
fn a_record_handed_from_a_card_to_a_page_procedure_gets_a_fresh_view_in_the_measured_shapes() {
    let o = run(SRC, "BVPP N Probe Cells");
    let want = [
        // No filter: nothing to drop, main's answer, not flagged.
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
        ("ByValue_HostRecToPartProc_FromOnOpenPage", PASS, true),
        ("ByValue_PageLocalRecToOwnProc_FromOnOpenPage", PASS, true),
        // A codeunit callee is pinned (record/filters/ByValueRecordView.al).
        ("ByValue_PageLocalRecToCodeunitProc_Control", PASS, false),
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
    ];
    let outcomes: Vec<_> = neighbors.iter().flat_map(|(codeunit, _)| run(SRC, codeunit)).collect();
    let want: Vec<_> = neighbors.iter().map(|&(_, test)| (test, VIEW_REFUSED, false)).collect();
    check(&outcomes, &want);
}

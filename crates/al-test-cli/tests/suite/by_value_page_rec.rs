//! A page's `Rec` handed by value from the page's own code (al-runner issue 8596, shapes 1 and 3), and a temporary record with
//! an ad hoc key handed by value to a parameter that is not temporary (al-runner issue 9662). The copy has the view of a fresh
//! record in the shapes corpus PR 1691 (record/filters/ByValuePageProcedureView.al, open) measures, flagged by
//! `by-value-page-rec` and `by-value-temporary-adhoc-key`. The shapes it does not measure keep main's answer. The AL is the
//! neighbor app's (tests/neighbors/byvalue-page-callee), one copy: objects after the probe's, a log table in place of its
//! SingleInstance log.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};

const SRC: &str = include_str!("../../../../tests/neighbors/byvalue-page-callee/src/ByValuePageRec.al");

#[test]
fn a_page_rec_handed_from_its_page_code_gets_a_fresh_view_in_the_measured_shapes() {
    let o = run(SRC, "BVPG Tests");
    let want = [
        ("CardPart_OwnLocalProc_Flagged", PASS, true),
        ("ListPart_FieldOnValidate_OwnLocalProc_Flagged", PASS, true),
        ("CardPart_ViaPageProc_FactboxShape", PASS, true),
        ("List_SecondaryKeyGroup0_OwnLocalProc_Flagged", PASS, true),
        ("Worksheet_RowProcRow_Group2_Flagged", PASS, true),
        ("Worksheet_RowProcRow_NewLine_Flagged", PASS, true),
        ("Worksheet_Action_RowProcRow_Flagged", PASS, true),
        ("Worksheet_RowProcRowIntParam_Flagged", PASS, true),
        ("Worksheet_RowProcRowSecondKeyField_Flagged", PASS, true),
    ];
    check(&o, &want);
}

/// Each neighbor that keeps main's refusal runs in a test codeunit of its own: a test after a refused one of the same
/// codeunit is not trusted, which would hide whether its own shape refuses.
#[test]
fn the_page_rec_shapes_no_cell_measures_keep_the_refusal() {
    let neighbors = [
        ("BVPG N Card Proc", "Card_OwnLocalProc_Refused", false),
        ("BVPG N Card RowProc", "Card_RowProcRow_Refused", false),
        ("BVPG N List PK", "List_PrimaryKeyGroup0_OwnLocalProc_Refused", false),
        ("BVPG N Action G0", "Worksheet_Action_Group0_RowProcRow_Refused", false),
        ("BVPG N Action Via", "Worksheet_ActionViaPageProc_Refused", false),
        ("BVPG N Local Rec", "Worksheet_LocalRecord_Refused", false),
        ("BVPG N Two Params", "Worksheet_RowProcRowTwoParams_Refused", false),
        (
            "BVPG N Line Filter G0",
            "Worksheet_RowProcRowSecondKeyFieldGroup0_Refused",
            false,
        ),
        ("BVPG N Three Params", "Worksheet_RowProcRowThreeParams_Refused", false),
    ];
    let outcomes: Vec<_> = neighbors.iter().flat_map(|(codeunit, ..)| run(SRC, codeunit)).collect();
    let want: Vec<_> = neighbors
        .iter()
        .map(|&(_, name, flagged)| (name, VIEW_REFUSED, flagged))
        .collect();
    check(&outcomes, &want);
}

#[test]
fn a_temporary_record_with_an_ad_hoc_key_gives_a_stored_parameter_the_primary_key() {
    let o = run(SRC, "BVPG Tests");
    let want = [
        ("TemporaryAdHocKey_ToStoredParameter_Flagged", PASS, true),
        ("TemporaryAdHocKeyFiltered_ToStoredParameter_Flagged", PASS, true),
        ("TemporaryAdHocKey_CodeunitOwnLocal_KeepsMain", PASS, false),
        ("TemporaryAdHocKeyTwoFilters_ToStoredParameter_KeepsMain", PASS, false),
        ("TemporaryAdHocKeyGroup2Filter_ToStoredParameter_KeepsMain", PASS, false),
        ("TemporaryAdHocKeyNonKeyFilter_ToStoredParameter_Flagged", PASS, true),
        (
            "TemporaryAdHocKeyOtherFieldFilter_ToStoredParameter_KeepsMain",
            PASS,
            false,
        ),
        ("TemporaryDeclaredKey_ToStoredParameter_KeepsMain", PASS, false),
        ("TemporaryAdHocKey_TestCodeunitOwnLocal_KeepsMain", PASS, false),
        ("TemporaryAdHocKeyHeadNoFilter_ToStoredParameter_KeepsMain", PASS, false),
        ("TemporaryAdHocKeyOnKeyField_ToStoredParameter_KeepsMain", PASS, false),
    ];
    check(&o, &want);
}

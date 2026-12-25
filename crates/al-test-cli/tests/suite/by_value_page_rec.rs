//! A page's `Rec` handed by value from the page's own code (al-runner issue 8596, shapes 1 and 3), and a temporary record with
//! an ad hoc key handed by value to a parameter that is not temporary (al-runner issue 9662). The copy has the view of a fresh
//! record in the shapes corpus PR 1691 (record/filters/ByValuePageProcedureView.al, open) measures, flagged by
//! `by-value-page-rec` (a page's `Rec`) and `by-value-record-copy`. The expected results are what Business Central of the
//! 27 and 28 series showed. The AL is the
//! neighbor app's (byvalue-page-callee of runner PR 9683), one copy: objects after the probe's, a log table in place of its
//! SingleInstance log.
//!
//! A test name that ends in `_Refused` or `_KeepsMain` is older than the measurement. The expected value is what counts.

use crate::record_copy_reports::{PASS, check, run};

const SRC: &str = include_str!("../fixtures/byvalue-page-callee/ByValuePageRec.al");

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

/// Each neighbor runs in a test codeunit of its own. Main refused each one; assumption `by-value-record-copy` serves it, and
/// its expected failure is what Business Central of the 27 and 28 series showed.
#[test]
fn the_page_rec_neighbor_shapes_give_business_centrals_failure() {
    let neighbors = [
        (
            "BVPG N Card Proc",
            "Card_OwnLocalProc_Refused",
            r#"Fail("grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
        (
            "BVPG N Card RowProc",
            "Card_RowProcRow_Refused",
            r#"Fail("grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
        (
            "BVPG N List PK",
            "List_PrimaryKeyGroup0_OwnLocalProc_Refused",
            r#"Fail("grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
        (
            "BVPG N Action G0",
            "Worksheet_Action_Group0_RowProcRow_Refused",
            r#"Fail("grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
        (
            "BVPG N Action Via",
            "Worksheet_ActionViaPageProc_Refused",
            r#"Fail("grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
        (
            "BVPG N Local Rec",
            "Worksheet_LocalRecord_Refused",
            r#"Fail("grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
        (
            "BVPG N Two Params",
            "Worksheet_RowProcRowTwoParams_Refused",
            r#"Fail("xgrp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
        (
            "BVPG N Line Filter G0",
            "Worksheet_RowProcRowSecondKeyFieldGroup0_Refused",
            r#"Fail("grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
        (
            "BVPG N Three Params",
            "Worksheet_RowProcRowThreeParams_Refused",
            r#"Fail("8grp=0 key=Head No.,Line No. f={} g2={} g4={} n=3")"#,
        ),
    ];
    let outcomes: Vec<_> = neighbors.iter().flat_map(|(codeunit, ..)| run(SRC, codeunit)).collect();
    let want: Vec<_> = neighbors
        .iter()
        .map(|&(_, name, outcome)| (name, outcome, true))
        .collect();
    check(&outcomes, &want);
}

#[test]
fn a_temporary_record_with_an_ad_hoc_key_gives_a_stored_parameter_the_primary_key() {
    let o = run(SRC, "BVPG Tests");
    let want = [
        ("TemporaryAdHocKey_ToStoredParameter_Flagged", PASS, true),
        ("TemporaryAdHocKeyFiltered_ToStoredParameter_Flagged", PASS, true),
        (
            "TemporaryAdHocKey_CodeunitOwnLocal_KeepsMain",
            r#"Fail("temp=No key=Head No.,Line No. view=VERSION(1) SORTING(Head No.,Line No.)")"#,
            true,
        ),
        (
            "TemporaryAdHocKeyTwoFilters_ToStoredParameter_KeepsMain",
            r#"Fail("temp=No key=Head No.,Line No. f={} view=VERSION(1) SORTING(Head No.,Line No.)")"#,
            true,
        ),
        (
            "TemporaryAdHocKeyGroup2Filter_ToStoredParameter_KeepsMain",
            r#"Fail("temp=No key=Head No.,Line No. f={} view=VERSION(1) SORTING(Head No.,Line No.)")"#,
            true,
        ),
        ("TemporaryAdHocKeyNonKeyFilter_ToStoredParameter_Flagged", PASS, true),
        (
            "TemporaryAdHocKeyOtherFieldFilter_ToStoredParameter_KeepsMain",
            r#"Fail("temp=No key=Head No.,Line No. f={} view=VERSION(1) SORTING(Head No.,Line No.)")"#,
            true,
        ),
        (
            "TemporaryDeclaredKey_ToStoredParameter_KeepsMain",
            r#"Fail("temp=No key=Head No.,Line No. view=VERSION(1) SORTING(Head No.,Line No.)")"#,
            true,
        ),
        (
            "TemporaryAdHocKey_TestCodeunitOwnLocal_KeepsMain",
            r#"Fail("temp=No key=Head No.,Line No. view=VERSION(1) SORTING(Head No.,Line No.)")"#,
            true,
        ),
        ("TemporaryAdHocKeyHeadNoFilter_ToStoredParameter_Flagged", PASS, true),
        (
            "TemporaryAdHocKeyOnKeyField_ToStoredParameter_KeepsMain",
            r#"Fail("temp=No key=Head No.,Line No. view=VERSION(1) SORTING(Head No.,Line No.)")"#,
            true,
        ),
    ];
    check(&o, &want);
}

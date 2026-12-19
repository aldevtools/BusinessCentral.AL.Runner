//! An error in a report column's source expression is wrapped: "The SourceExpr for report control '<column>' is not valid. The
//! following error occurred: <error>", code ReportSourceExpression (corpus:"LT QW Tern Column Tests"/QW_TernaryColumn_IntegerOrDecimal, corpus:"LT QW Tern Column Tests"/QW_TernaryColumn_BooleanOptionEnum,
//! a ternary column whose Integer true branch makes a Decimal 12.5 false branch overflow). Any other error with a message in a
//! column's source expression is wrapped the same way, through the assumption `report-column-source-error` (corpus pull
//! request 2404 and its follow-up cells; `reports/column_source_error.rs`); the cells themselves are the corpus' (run with
//! tools/run-corpus-pr.sh). The tests below are the plumbing: an error of a procedure, of an operator, and a refusal.

use al_testkit::text;

fn src(column: &str) -> String {
    format!(
        "table 50110 T {{ fields {{ field(1; Id; Integer) {{ }} field(2; Flag; Boolean) {{ }} field(3; Amount; Decimal) {{ }} field(4; Data; Blob) {{ }} }} keys {{ key(PK; Id) {{ }} }} }} \
    report 50111 R {{ ProcessingOnly = false; DefaultLayout = RDLC; UseRequestPage = false; dataset {{ dataitem(Row; T) {{ \
      column(Id; Row.Id) {{ }} column(IntOrDec; {column}) {{ }} }} }} \
      local procedure Fail(): Integer var Boom: Label 'boom %1'; begin Error(Boom, 1); end; }} \
    codeunit 50110 C {{ procedure F(): Text var Row: Record T; Buf: Record T; OutStr: OutStream; \
      begin Row.Id := 1; Row.Amount := 12.5; Row.Insert(); \
      Buf.Data.CreateOutStream(OutStr); if TrySave(OutStr) then exit('ok'); exit(GetLastErrorText() + '|' + GetLastErrorCode()); end; \
      [TryFunction] local procedure TrySave(var OutStr: OutStream) begin Report.SaveAs(Report::R, '', ReportFormat::Xml, OutStr); end; }}"
    )
}

#[test]
fn a_conversion_error_in_a_column_is_wrapped_with_the_column_name() {
    assert_eq!(
        text(al_testkit::run_in(&src("Row.Flag ? 7 : Row.Amount"), "C", "F")),
        "The SourceExpr for report control 'IntOrDec' is not valid. The following error occurred: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 12.5 to System.Int32.|ReportSourceExpression"
    );
}

#[test]
fn an_error_of_a_called_procedure_is_wrapped_and_flagged() {
    assert_eq!(
        text(al_testkit::run_in(&src("Fail()"), "C", "F")),
        "The SourceExpr for report control 'IntOrDec' is not valid. The following error occurred: boom 1|ReportSourceExpression"
    );
}

#[test]
fn an_error_of_an_operator_source_is_refused() {
    // ColumnSourceErrorsMore.al, Inline_DivZero_*: BC 27.5 leaves it unwrapped (AL:DivideByZero), 28.5 and 29.0 wrap it.
    match al_testkit::run_in(&src("1 div (Row.Id - Row.Id)"), "C", "F") {
        Err(al_builtins::native::Signal::Unsupported(why)) => assert!(why.contains("IntOrDec"), "{why}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

#[test]
fn a_report_with_a_word_layout_saved_as_pdf_keeps_main_s_refusal() {
    // ColumnSourceErrorsMore.al measures a Word layout as Xml only (its Pdf cells ran into ReportNoLayout).
    let word = src("Fail()")
        .replace("DefaultLayout = RDLC;", "WordLayout = 'x.docx';")
        .replace("ReportFormat::Xml", "ReportFormat::Pdf");
    match al_testkit::run_in(&word, "C", "F") {
        Err(al_builtins::native::Signal::Unsupported(_)) => {}
        other => assert_eq!(text(other), "refused"),
    }
}

//! An error in a report column's source expression is wrapped: "The SourceExpr for report control '<column>' is not valid. The
//! following error occurred: <error>", code ReportSourceExpression (corpus:"LT QW Tern Column Tests"/QW_TernaryColumn_IntegerOrDecimal, corpus:"LT QW Tern Column Tests"/QW_TernaryColumn_BooleanOptionEnum,
//! a ternary column whose Integer true branch makes a Decimal 12.5 false branch overflow). Any other error in a column's source
//! expression runs only through the assumption `report-column-source-error` (corpus pull request 2404), for a source that is
//! a call of a procedure and a SaveAs in one TryFunction (`reports/column_source_error.rs`); the cells themselves are the
//! corpus' (run with tools/run-corpus-pr.sh). Every other shape is refused: the tests below.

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

fn refused(app: &str) {
    match al_testkit::run_in(app, "C", "F") {
        Err(al_builtins::native::Signal::Unsupported(why)) => assert!(why.contains("IntOrDec"), "{why}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

#[test]
fn an_error_of_a_called_procedure_is_wrapped_and_flagged() {
    assert_eq!(
        text(al_testkit::run_in(&src("Fail()"), "C", "F")),
        "The SourceExpr for report control 'IntOrDec' is not valid. The following error occurred: boom 1|ReportSourceExpression"
    );
}

#[test]
fn an_error_of_a_source_that_is_no_call_is_refused() {
    // The cells' sources are calls of a procedure; an operator raising the same kind is not measured.
    refused(&src("1 div (Row.Id - Row.Id)"));
}

#[test]
fn an_error_of_a_call_outside_a_try_function_is_refused() {
    let outside = src("Fail()").replace(
        "if TrySave(OutStr) then exit('ok');",
        "Report.SaveAs(Report::R, '', ReportFormat::Xml, OutStr); exit('ok'); if TrySave(OutStr) then exit('ok');",
    );
    refused(&outside);
}

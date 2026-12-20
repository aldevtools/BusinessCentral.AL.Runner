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

/// `Fail()` of `src` with `body` as the called procedure's statements.
fn failing(body: &str) -> String {
    src("Fail()").replace(
        "var Boom: Label 'boom %1'; begin Error(Boom, 1);",
        &format!("var Zero: Integer; Dec: Decimal; Info: ErrorInfo; begin {body}"),
    )
}

fn refused(source: &str) {
    match al_testkit::run_in(source, "C", "F") {
        Err(al_builtins::native::Signal::Unsupported(_)) => {}
        other => assert_eq!(text(other), "refused"),
    }
}

// Only Integer div by a zero Integer is measured (ColumnSourceErrorsArgs.al `Arg_*_Op`); the same code and text of mod, of a
// Decimal quotient and of an overflow keep main's refusal (the cells still to measure are listed in the entry `report-column-source-error`).
#[test]
fn an_integer_div_by_zero_in_the_called_procedure_is_wrapped() {
    assert_eq!(
        text(al_testkit::run_in(&failing("Dec := 5 div Zero;"), "C", "F")),
        "The SourceExpr for report control 'IntOrDec' is not valid. The following error occurred: Attempted to divide by zero.|ReportSourceExpression"
    );
}

#[test]
fn every_other_arithmetic_error_in_the_called_procedure_is_refused() {
    refused(&failing("Dec := 5 mod Zero;"));
    refused(&failing("Dec := 5 / Zero;"));
    refused(&failing("Dec := 5.5 div Zero;"));
    refused(&failing("Zero := 2147483647; Zero := Zero + Zero;"));
}

// ColumnSourceErrorsArgs.al `Info_*` measures a collectible ErrorInfo with no Message only.
#[test]
fn a_collectible_error_info_with_a_message_is_refused() {
    refused(&failing("Info.Message := 'm'; Info.Collectible := true; Error(Info);"));
    assert_eq!(
        text(al_testkit::run_in(
            &failing("Info.Message := ''; Info.Collectible := true; Error(Info);"),
            "C",
            "F"
        )),
        "The SourceExpr for report control 'IntOrDec' is not valid. The following error occurred: Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.|ReportSourceExpression"
    );
}

#[test]
fn an_error_that_left_an_error_behavior_collect_procedure_is_refused() {
    let scoped = src("Fail()")
        .replace(
            "local procedure Fail(): Integer var Boom: Label 'boom %1'; begin Error(Boom, 1); end;",
            "local procedure Fail(): Integer begin Scope(); end; [ErrorBehavior(ErrorBehavior::Collect)] local procedure Scope() var Info: ErrorInfo; begin Info.Message := 'm'; Info.Collectible := true; Error(Info); end;",
        );
    refused(&scoped);
}

// A raise site that no cell lists is refused, whatever its code and text (`measured_source`): Error with a computed text and with an
// Internal ErrorInfo here; the neighbor app tests/neighbors/report-column-errors-6924-review-r4 holds TestField and FieldError
// with an ErrorInfo, Modify, FindFirst and a temporary record.
#[test]
fn an_error_raised_where_no_cell_measures_it_is_refused() {
    refused(&failing("Error('a' + Format(Zero));"));
    refused(&failing(
        "Info.Message := 'm'; Info.ErrorType := ErrorType::Internal; Error(Info);",
    ));
}

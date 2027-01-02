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
fn an_error_of_an_operator_source_is_wrapped() {
    // ColumnSourceErrorsMore.al, Inline_DivZero_*: 28.5 and 29.0 wrap it. Served for a top-level data item's column
    // (`reports/late_columns.rs`).
    assert_eq!(
        text(al_testkit::run_in(&src("1 div (Row.Id - Row.Id)"), "C", "F")),
        "The SourceExpr for report control 'IntOrDec' is not valid. The following error occurred: Attempted to divide by zero.|ReportSourceExpression"
    );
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
        &format!("var Zero: Integer; Dec: Decimal; Info: ErrorInfo; Row2: Record T; begin {body}"),
    )
}

fn refused(source: &str) {
    match al_testkit::run_in(source, "C", "F") {
        Err(al_builtins::native::Signal::Unsupported(_)) => {}
        other => assert_eq!(text(other), "refused"),
    }
}

const WRAP: &str = "The SourceExpr for report control 'IntOrDec' is not valid. The following error occurred: ";

// ColumnSourceErrorsRaise.al `Rep_IntDiv`, `Rep_IntMod`, `Rep_DecSlash`, `Rep_DecDiv`, `Rep_IntOverflow`: every operator and overflow
// error of the called procedure is wrapped (corpus cells on BC 27.5, 28.5 and 29.0), not only Integer div.
#[test]
fn every_operator_and_overflow_error_in_the_called_procedure_is_wrapped() {
    for (body, text_of_error) in [
        ("Dec := 5 div Zero;", "Attempted to divide by zero."),
        ("Dec := 5 mod Zero;", "Attempted to divide by zero."),
        ("Dec := 5 / Zero;", "Attempted to divide by zero."),
        ("Dec := 5.5 div Zero;", "Attempted to divide by zero."),
        (
            "Zero := 2147483647; Zero := Zero + Zero;",
            "Arithmetic operation resulted in an overflow.",
        ),
    ] {
        assert_eq!(
            text(al_testkit::run_in(&failing(body), "C", "F")),
            format!("{WRAP}{text_of_error}|ReportSourceExpression"),
            "{body}"
        );
    }
}

// ColumnSourceErrorsRaise.al `Rep_EiColl`, `Rep_EiCollEmpty`, `Rep_EiInternal`, `Rep_Error_Local` (Error with a computed text): wrapped.
#[test]
fn an_error_info_and_a_computed_text_are_wrapped() {
    assert_eq!(
        text(al_testkit::run_in(
            &failing("Info.Message := 'm'; Info.Collectible := true; Error(Info);"),
            "C",
            "F"
        )),
        format!("{WRAP}m|ReportSourceExpression")
    );
    assert_eq!(
        text(al_testkit::run_in(
            &failing("Info.Message := ''; Info.Collectible := true; Error(Info);"),
            "C",
            "F"
        )),
        format!(
            "{WRAP}Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.|ReportSourceExpression"
        )
    );
    assert_eq!(
        text(al_testkit::run_in(&failing("Error('a' + Format(Zero));"), "C", "F")),
        format!("{WRAP}a0|ReportSourceExpression")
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

// A `DB:` error that no cell measures, raised inside the call, keeps main's refusal: here the duplicate key of a Rename. (The
// duplicate key of an Insert is queued by BC and raised after the column's call, `Rep_InsertExisting`: it does not pass here.)
// The neighbor app report-column-errors-6924-review-r5 of runner PR 11000 holds the others.
#[test]
fn a_database_error_no_cell_measures_is_refused() {
    refused(&failing("Row2.Id := 2; Row2.Insert(); Row2.Rename(1);"));
}

// The test framework's errors keep main's refusal: no cell measures what BC makes of a Message, Confirm, StrMenu or Page.RunModal
// with no handler (MissingUIHandler), or of an error a handler raises (TestWrapped:<code>), in a procedure of the report, of a table or
// of a codeunit. They are not in `WRAPPED_CODES`.
#[test]
fn an_unhandled_dialog_in_the_called_procedure_is_refused() {
    for body in ["Message('m');", "if Confirm('q') then;", "Zero := StrMenu('a,b');"] {
        refused(&failing(body));
    }
}

// A refusal reached inside an AutoFormatExpression procedure leaves the save (CLAUDE.md rule 4): the procedure has inserted its
// row and stopped halfway, so the run may not go on. Here the refused statement is a RecordRef write in a used TryFunction.
#[test]
fn a_refusal_inside_a_format_expression_procedure_refuses_the_save() {
    let source = src("Row.Amount")
        .replace(
            "column(IntOrDec; Row.Amount) { }",
            "column(IntOrDec; Row.Amount) { AutoFormatType = 1; AutoFormatExpression = Cur(); }",
        )
        .replace(
            "local procedure Fail(): Integer",
            "local procedure Cur(): Code[10] var Row2: Record T; begin Row2.Id := 2; Row2.Insert(); if TryWrite() then; end; \
             [TryFunction] local procedure TryWrite() var Ref: RecordRef; begin Ref.Open(Database::T); Ref.FindFirst(); Ref.Modify(); end; \
             local procedure Fail(): Integer",
        );
    match al_testkit::run_in(&source, "C", "F") {
        Err(al_builtins::native::Signal::Unsupported(why)) => assert!(why.contains("RecordRef.Modify"), "{why}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

// An array index and a CopyStr position out of range are wrapped like the other measured codes (cells `BadIndex`, `BadCopy` of the
// assumption `report-column-format-procedure`, BC 28.5).
#[test]
fn an_index_and_a_position_out_of_range_are_wrapped() {
    for body in ["Dec := Curs[Zero];", "Info.Message := CopyStr('abc', Zero, 3);"] {
        let source = failing(body).replace("var Zero: Integer;", "var Curs: array[2] of Integer; Zero: Integer;");
        let got = text(al_testkit::run_in(&source, "C", "F"));
        assert!(
            got.starts_with(WRAP) && got.ends_with("|ReportSourceExpression"),
            "{body}: {got}"
        );
    }
}

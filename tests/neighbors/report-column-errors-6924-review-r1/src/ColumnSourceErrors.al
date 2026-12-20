// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-object
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveas-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// local object: the report columns whose source expressions raise errors are under test (reports 82742 and 82743, the table
//   82740 and codeunit 82741 behind the table procedure route).
// Probe (al-runner issues 6924 and 10990, a partner suite): a report column's source expression calls a table procedure on a
//   global record of the report (never read, so its fields are blank), which calls a codeunit that runs TestField on that record.
//   The column sits under a nested Integer data item. Only the conversion error of a column source is pinned
//   (objects/report/general/LTQWTernColumnTests.Codeunit.al, QW_TernaryColumn_IntegerOrDecimal: message wrapped as
//   "The SourceExpr for report control ..." and code ReportSourceExpression).
// Area: an error that is not a conversion error, raised while a dataset column's source expression is evaluated, as
//   Report.SaveAs (ReportFormat::Xml) reports it. Cells ColumnSource_<Route>_<Kind>_<Form>, 24 plus 2 controls:
//   - Route: Direct (a procedure of the report itself), ViaTable (the partner shape above);
//   - Kind: TestField (blank field), ErrorText (Error with a text), FieldError, GetNotFound (Get of a missing row),
//     DivByZero (Integer div 0), ErrorEmpty (Error(''));
//   - Form: Try (Report.SaveAs as a statement in a TryFunction), TryOk (Ok := Report.SaveAs in a TryFunction);
//   - controls ColumnSource_<Route>_NoError_Try: the same column without an error writes its value.
//   Each cell reads the error text and code after the TryFunction (or the Column lines and, for TryOk, the return value).
// Result (measured on BC 27.5, 28.5 and 29.0, all alike): every error kind, on both routes, leaves Report.SaveAs
//   with the text "The SourceExpr for report control '<column>' is not valid. The following error occurred: <message>"
//   and code ReportSourceExpression (Error('') gives the message "Exception of type ...NavNCLDialogException was thrown.").
//   As a statement, Report.SaveAs raises it; Ok := Report.SaveAs raises nothing, returns false, writes no column and
//   leaves the same text and code as the last error.
// Not measured: other formats (Pdf, Word, Excel), Report.Run and Report.Execute, the error on a later row than the first,
//   Error(ErrorInfo), a report extension column, GetLastErrorCallStack.
// BC versions: 27-29

table 82740 "RPT ColErr Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Mode; Integer) { DataClassification = SystemMetadata; }
        field(3; "Report Id"; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    // The partner shape: a table procedure on the report's global record hands the record to a codeunit.
    procedure Title(Mode: Integer; No: Integer): Text
    var
        Meth: Codeunit "RPT ColErr Meth";
    begin
        exit(Meth.Title(Rec, Mode, No));
    end;
}

codeunit 82741 "RPT ColErr Meth"
{
    procedure Title(var Setup: Record "RPT ColErr Row"; Mode: Integer; No: Integer): Text
    var
        Other: Record "RPT ColErr Row";
        ColumnErr: Label 'Column source failed for %1', Comment = '%1 = row';
        Zero: Integer;
    begin
        case Mode of
            1:
                Setup.TestField("Report Id");
            2:
                Error(ColumnErr, No);
            3:
                Setup.FieldError("Report Id", 'must be set');
            4:
                Other.Get(999);
            5:
                exit(Format(No div Zero));
            6:
                Error('');
        end;
        exit('Title ' + Format(No));
    end;
}

report 82742 "RPT ColErr Direct"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
            column(Val; Value(Row.Mode, Row.Id)) { }
        }
    }

    var
        Setup: Record "RPT ColErr Row";

    local procedure Value(Mode: Integer; No: Integer): Text
    var
        Other: Record "RPT ColErr Row";
        ColumnErr: Label 'Column source failed for %1', Comment = '%1 = row';
        Zero: Integer;
    begin
        case Mode of
            1:
                Setup.TestField("Report Id");
            2:
                Error(ColumnErr, No);
            3:
                Setup.FieldError("Report Id", 'must be set');
            4:
                Other.Get(999);
            5:
                exit(Format(No div Zero));
            6:
                Error('');
        end;
        exit('Value ' + Format(No));
    end;
}

report 82743 "RPT ColErr Via Table"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
            dataitem(CopyLoop; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(Title; Setup.Title(Row.Mode, Row.Id)) { }
            }
        }
    }

    var
        Setup: Record "RPT ColErr Row";
}

codeunit 82745 "RPT ColErr Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    // One row, Id 1, with the mode of the cell; the report's global record stays blank.
    local procedure Initialize(Mode: Integer)
    var
        Row: Record "RPT ColErr Row";
    begin
        Row.DeleteAll();
        Observer.Discard();
        Row.Init();
        Row.Id := 1;
        Row.Mode := Mode;
        Row.Insert();
    end;

    // Every Column line of the XML dataset except Id, trimmed.
    local procedure Columns(var TempBlob: Codeunit "Temp Blob"): Text
    var
        InStr: InStream;
        Line: Text;
        Result: Text;
    begin
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        while not InStr.EOS() do begin
            InStr.ReadText(Line);
            Line := Line.Trim();
            if Line.StartsWith('<Column ') and not Line.StartsWith('<Column name="Id"') then
                Result += '[' + Line + ']';
        end;
        exit(Result);
    end;

    [TryFunction]
    local procedure TrySaveAs(ReportId: Integer; var Result: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutStr);
        Result := Columns(TempBlob);
    end;

    [TryFunction]
    local procedure TrySaveAsOk(ReportId: Integer; var Ok: Boolean; var Result: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Ok := Report.SaveAs(ReportId, '', ReportFormat::Xml, OutStr);
        Result := Columns(TempBlob);
    end;

    local procedure RunTry(ReportId: Integer; Mode: Integer)
    var
        Result: Text;
    begin
        Initialize(Mode);
        ClearLastError();
        if TrySaveAs(ReportId, Result) then
            Observer.Observe('columns', Result)
        else
            Observer.ObserveError('saveas');
    end;

    local procedure RunTryOk(ReportId: Integer; Mode: Integer)
    var
        Result: Text;
        Ok: Boolean;
    begin
        Initialize(Mode);
        ClearLastError();
        if TrySaveAsOk(ReportId, Ok, Result) then begin
            Observer.Observe('ok', Format(Ok));
            Observer.Observe('columns', Result);
            Observer.ObserveError('after ok');
        end else
            Observer.ObserveError('saveas');
    end;



























    [Test]
    procedure ColumnSource_Direct_NoError_Try()
    // CLAIM: a column whose source is a procedure of the report itself and raises no error writes its value (Report.SaveAs as a statement in a TryFunction).
    begin
        RunTry(Report::"RPT ColErr Direct", 0);
        Observer.Expect('columns', '[<Column name="Val">Value 1</Column>]');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_NoError_Try()
    // CLAIM: a column whose source is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item and raises no error writes its value (Report.SaveAs as a statement in a TryFunction).
    begin
        RunTry(Report::"RPT ColErr Via Table", 0);
        Observer.Expect('columns', '[<Column name="Title">Title 1</Column>]');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_TestField_Try()
    // CLAIM: TestField of a blank field in a column source that is a procedure of the report itself makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Val' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Direct", 1);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Report Id must have a value in RPT ColErr Row: Id=0. It cannot be zero or empty.');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_TestField_TryOk()
    // CLAIM: TestField of a blank field in a column source that is a procedure of the report itself makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Val' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Direct", 1);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Report Id must have a value in RPT ColErr Row: Id=0. It cannot be zero or empty.');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_ErrorText_Try()
    // CLAIM: Error with a text in a column source that is a procedure of the report itself makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Val' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Direct", 2);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Column source failed for 1');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_ErrorText_TryOk()
    // CLAIM: Error with a text in a column source that is a procedure of the report itself makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Val' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Direct", 2);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Column source failed for 1');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_FieldError_Try()
    // CLAIM: FieldError in a column source that is a procedure of the report itself makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Val' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Direct", 3);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Report Id must be set in RPT ColErr Row Id=''0''.');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_FieldError_TryOk()
    // CLAIM: FieldError in a column source that is a procedure of the report itself makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Val' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Direct", 3);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Report Id must be set in RPT ColErr Row Id=''0''.');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_GetNotFound_Try()
    // CLAIM: Get of a row that does not exist in a column source that is a procedure of the report itself makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Val' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Direct", 4);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: The RPT ColErr Row does not exist. Identification fields and values: Id=''999''');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_GetNotFound_TryOk()
    // CLAIM: Get of a row that does not exist in a column source that is a procedure of the report itself makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Val' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Direct", 4);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: The RPT ColErr Row does not exist. Identification fields and values: Id=''999''');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_DivByZero_Try()
    // CLAIM: an Integer div by zero in a column source that is a procedure of the report itself makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Val' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Direct", 5);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Attempted to divide by zero.');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_DivByZero_TryOk()
    // CLAIM: an Integer div by zero in a column source that is a procedure of the report itself makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Val' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Direct", 5);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Attempted to divide by zero.');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_ErrorEmpty_Try()
    // CLAIM: Error('') in a column source that is a procedure of the report itself makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Val' is not
    //   valid. The following error occurred: " plus "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown." (Error('') has no text), with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Direct", 6);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_Direct_ErrorEmpty_TryOk()
    // CLAIM: Error('') in a column source that is a procedure of the report itself makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Val' is not valid. The following error occurred: " plus
    //   "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown." (Error('') has no text) as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Direct", 6);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_TestField_Try()
    // CLAIM: TestField of a blank field in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Title' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Via Table", 1);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Report Id must have a value in RPT ColErr Row: Id=0. It cannot be zero or empty.');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_TestField_TryOk()
    // CLAIM: TestField of a blank field in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Title' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Via Table", 1);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Report Id must have a value in RPT ColErr Row: Id=0. It cannot be zero or empty.');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_ErrorText_Try()
    // CLAIM: Error with a text in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Title' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Via Table", 2);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Column source failed for 1');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_ErrorText_TryOk()
    // CLAIM: Error with a text in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Title' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Via Table", 2);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Column source failed for 1');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_FieldError_Try()
    // CLAIM: FieldError in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Title' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Via Table", 3);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Report Id must be set in RPT ColErr Row Id=''0''.');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_FieldError_TryOk()
    // CLAIM: FieldError in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Title' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Via Table", 3);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Report Id must be set in RPT ColErr Row Id=''0''.');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_GetNotFound_Try()
    // CLAIM: Get of a row that does not exist in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Title' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Via Table", 4);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: The RPT ColErr Row does not exist. Identification fields and values: Id=''999''');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_GetNotFound_TryOk()
    // CLAIM: Get of a row that does not exist in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Title' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Via Table", 4);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: The RPT ColErr Row does not exist. Identification fields and values: Id=''999''');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_DivByZero_Try()
    // CLAIM: an Integer div by zero in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Title' is not
    //   valid. The following error occurred: " plus the error text of the source, with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Via Table", 5);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Attempted to divide by zero.');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_DivByZero_TryOk()
    // CLAIM: an Integer div by zero in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Title' is not valid. The following error occurred: " plus
    //   the error text of the source as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Via Table", 5);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Attempted to divide by zero.');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_ErrorEmpty_Try()
    // CLAIM: Error('') in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Report.SaveAs as a statement in a TryFunction raise "The SourceExpr for report control 'Title' is not
    //   valid. The following error occurred: " plus "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown." (Error('') has no text), with error code ReportSourceExpression.
    begin
        RunTry(Report::"RPT ColErr Via Table", 6);
        Observer.Expect('saveas|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('saveas|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure ColumnSource_ViaTable_ErrorEmpty_TryOk()
    // CLAIM: Error('') in a column source that is a table procedure on a global record of the report that calls a codeunit, under a nested Integer data item makes
    //   Ok := Report.SaveAs in a TryFunction return false: it raises nothing, writes no column and leaves
    //   "The SourceExpr for report control 'Title' is not valid. The following error occurred: " plus
    //   "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown." (Error('') has no text) as the last error, with error code ReportSourceExpression.
    begin
        RunTryOk(Report::"RPT ColErr Via Table", 6);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('after ok|text', 'The SourceExpr for report control ''Title'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('after ok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;
}

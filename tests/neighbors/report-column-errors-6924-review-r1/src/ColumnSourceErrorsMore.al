// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-object
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveas-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160), table RPT ColErr Row (82740) of ColumnSourceErrors.al
// local object: the codeunit 82746 and test codeunit 82747, table 82746, reports 82744 and 82746-82751, report extensions 82744
//   and 82745 (the report layouts RceColErr.rdlc and RceColErrBase.rdlc are written by the AL compiler when missing).
// Probe (al-runner issues 6924 and 10990, a partner suite): follow-up of ColumnSourceErrors.al (pull request 2404), which measured
//   six error kinds raised by a procedure of the report or of a table, in a report with RDLC and no layout file, saved as Xml in
//   one TryFunction. This file measures what that left open: where the call or the report differs.
// Area: an error raised while a dataset column's source expression is evaluated, as Report.SaveAs, Report.Run and Report.Execute
//   leave it. Cells <Shape>_<What>_<Form>:
//   - Shape: CuVar (the source calls a procedure of a codeunit variable), Inline (the source is an operator), Layout (an RDLC
//     layout file), NoLayout, Word (a Word layout, saved as Xml), PlainExt and LayoutExt (the column comes from a report extension);
//   - What: a write before the error, the error on the second row, Error with a literal text, Error(ErrorInfo), FieldError
//     without a text, TestField with a value, Integer div 0;
//   - Form: Report.SaveAs as a statement or Ok := Report.SaveAs in a TryFunction, with a RecordRef, on a report variable, as
//     Xml or Pdf, with asserterror or with no catcher but the used result, with a non-empty parameters text, with and without a RecordRef (Pdf; Xml for the shapes CuVar and Layout),
//     Report.Run and Report.Execute.
// Result (measured on BC 27.5, 28.5 and 29.0): an error with a message wraps the same way in every cell, as in ColumnSourceErrors.al:
//   the text "The SourceExpr for report control '<column>' is not valid. The following error occurred: <message>" and code
//   ReportSourceExpression (the message of Error(ErrorInfo) is its Message). The statement raises it, Ok := Report.SaveAs answers
//   false with it as the last error, Report.Run and Execute raise it. A write before the error stays after a TryFunction or a
//   used result and is rolled back by asserterror. The error on the second row leaves no column. Exception: an operator in the
//   source (Inline) wraps the error on 28.5 and 29.0; on 27.5 the error of the division leaves unwrapped, with code AL:DivideByZero,
//   and Ok := Report.SaveAs raises it.
// Not measured: a Word layout as Pdf or Word (the layout file of this probe was not valid), Excel, Html, a report extension that
//   adds a trigger or a layout, GetLastErrorCallStack and GetLastErrorObject of the wrapped error.
// BC versions: 27-29

codeunit 82746 "RPT ColErr Meth2"
{
    procedure Fail(Mode: Integer; No: Integer): Text
    var
        Log: Record "RPT ColErr Log";
        Setup: Record "RPT ColErr Row";
        Info: ErrorInfo;
    begin
        case Mode of
            1:
                begin
                    Log.Id := No;
                    Log.Insert();
                    Error('Failed after write %1', No);
                end;
            2:
                Error('Literal failure');
            3:
                begin
                    Info.Title := 'Info title';
                    Info.Message := 'Info message';
                    Info.CustomDimensions.Add('k', 'v');
                    Error(Info);
                end;
            4:
                Setup.FieldError("Report Id");
            5:
                Setup.TestField("Mode", 99);
            6:
                if No = 2 then
                    Error('Failed on row %1', No);
        end;
        exit('Value ' + Format(No));
    end;
}

table 82746 "RPT ColErr Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 82744 "RPT ColErr Cu Var"
{
    DefaultLayout = RDLC;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Meth2";
}

report 82746 "RPT ColErr Inline"
{
    DefaultLayout = RDLC;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
            column(Val; Row.Id div Row.Mode) { }
        }
    }
}

report 82747 "RPT ColErr Plain"
{
    DefaultLayout = RDLC;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
        }
    }
}

report 82748 "RPT ColErr Layout"
{
    RDLCLayout = './_fixtures/layouts/RceColErr.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Meth2";
}

report 82749 "RPT ColErr Word"
{
    WordLayout = './reports/LtSrsWord.docx';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Meth2";
}

report 82751 "RPT ColErr NoLayout"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Meth2";
}

report 82750 "RPT ColErr Layout Base"
{
    RDLCLayout = './_fixtures/layouts/RceColErrBase.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
        }
    }
}

reportextension 82744 "RPT ColErr Plain Ext" extends "RPT ColErr Plain"
{
    dataset
    {
        add(Row)
        {
            column(ExtVal; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Meth2";
}

reportextension 82745 "RPT ColErr Layout Ext" extends "RPT ColErr Layout Base"
{
    dataset
    {
        add(Row)
        {
            column(ExtVal; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Meth2";
}

codeunit 82747 "RPT ColErr More Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Initialize(Mode: Integer; Rows: Integer)
    var
        Row: Record "RPT ColErr Row";
        Log: Record "RPT ColErr Log";
        i: Integer;
    begin
        Row.DeleteAll();
        Log.DeleteAll();
        Observer.Discard();
        for i := 1 to Rows do begin
            Row.Init();
            Row.Id := i;
            Row.Mode := Mode;
            Row.Insert();
        end;
    end;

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

    local procedure Tail(var TempBlob: Codeunit "Temp Blob"; Fmt: ReportFormat; Name: Text)
    var
        Log: Record "RPT ColErr Log";
    begin
        if Fmt = ReportFormat::Xml then
            Observer.Observe('columns', Columns(TempBlob))
        else
            Observer.Observe('has output', Format(TempBlob.HasValue()));
        Observer.Observe('log', Format(Log.Count()));
        Observer.ObserveError(Name);
    end;

    [TryFunction]
    local procedure TryStmt(ReportId: Integer; Fmt: ReportFormat; var TempBlob: Codeunit "Temp Blob")
    var
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryBool(ReportId: Integer; Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Ok := Report.SaveAs(ReportId, '', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryRecRef(ReportId: Integer; Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Row: Record "RPT ColErr Row";
        RecRef: RecordRef;
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        RecRef.GetTable(Row);
        Ok := Report.SaveAs(ReportId, '', Fmt, OutStr, RecRef);
    end;

    [TryFunction]
    local procedure TryParams(ReportId: Integer; Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Row: Record "RPT ColErr Row";
        RecRef: RecordRef;
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        RecRef.GetTable(Row);
        Ok := Report.SaveAs(ReportId, '<?xml version="1.0" standalone="yes"?><ReportParameters></ReportParameters>', Fmt, OutStr, RecRef);
    end;

    [TryFunction]
    local procedure TryParamsNoRef(ReportId: Integer; Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Ok := Report.SaveAs(ReportId, '<?xml version="1.0" standalone="yes"?><ReportParameters></ReportParameters>', Fmt, OutStr);
    end;

    local procedure Form(ReportId: Integer; FormName: Text; Fmt: ReportFormat; Mode: Integer; Rows: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        Row: Record "RPT ColErr Row";
        Rep: Report "RPT ColErr Layout";
        Ok: Boolean;
        Done: Boolean;
    begin
        Initialize(Mode, Rows);
        ClearLastError();
        case FormName of
            'try':
                begin
                    Done := TryStmt(ReportId, Fmt, TempBlob);
                    Observer.Observe('try', Format(Done));
                end;
            'tryok':
                begin
                    Done := TryBool(ReportId, Fmt, Ok, TempBlob);
                    Observer.Observe('try', Format(Done));
                    Observer.Observe('ok', Format(Ok));
                end;
            'tryrecref':
                begin
                    Done := TryRecRef(ReportId, Fmt, Ok, TempBlob);
                    Observer.Observe('try', Format(Done));
                    Observer.Observe('ok', Format(Ok));
                end;
            'tryparams':
                begin
                    Done := TryParams(ReportId, Fmt, Ok, TempBlob);
                    Observer.Observe('try', Format(Done));
                    Observer.Observe('ok', Format(Ok));
                end;
            'tryparamsnoref':
                begin
                    Done := TryParamsNoRef(ReportId, Fmt, Ok, TempBlob);
                    Observer.Observe('try', Format(Done));
                    Observer.Observe('ok', Format(Ok));
                end;
            'assert':
                begin
                    TempBlob.CreateOutStream(OutStr);
                    asserterror Report.SaveAs(ReportId, '', Fmt, OutStr);
                end;
            'bool':
                begin
                    TempBlob.CreateOutStream(OutStr);
                    Ok := Report.SaveAs(ReportId, '', Fmt, OutStr);
                    Observer.Observe('ok', Format(Ok));
                end;
            'var':
                begin
                    TempBlob.CreateOutStream(OutStr);
                    Ok := Rep.SaveAs('', Fmt, OutStr);
                    Observer.Observe('ok', Format(Ok));
                end;
            'varstmt':
                begin
                    TempBlob.CreateOutStream(OutStr);
                    asserterror Rep.SaveAs('', Fmt, OutStr);
                end;
            'run':
                asserterror Report.Run(ReportId, false, false, Row);
            'execute':
                asserterror Report.Execute(ReportId, '');
        end;
        Tail(TempBlob, Fmt, FormName);
    end;

    // ---- write before the error, later row, message sources, kinds of source












    // ---- call forms with no TryFunction



    // ---- a report with a layout



















    // ---- the column of a report extension









    // ---- controls: a clean run of the same shapes









    [Test]
    procedure Layout_Run()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, asserterror Report.Run.
    begin
        Form(Report::"RPT ColErr Layout", 'run', ReportFormat::Pdf, 2, 1);
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('run|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('run|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Execute()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, asserterror Report.Execute.
    begin
        Form(Report::"RPT ColErr Layout", 'execute', ReportFormat::Pdf, 2, 1);
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('execute|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('execute|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Pdf_NoError_TryOk()
    // CLAIM: a column of a report with an RDLC layout file, no error (control) leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction as Pdf.
    begin
        Form(Report::"RPT ColErr Layout", 'tryok', ReportFormat::Pdf, 0, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'Yes');
        Observer.Expect('has output', 'Yes');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', '');
        Observer.Expect('tryok|code', '');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_WriteBefore_Try()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, a write before the error leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'try', ReportFormat::Xml, 1, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '1');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Failed after write 1');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_WriteBefore_TryOk()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, a write before the error leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'tryok', ReportFormat::Xml, 1, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '1');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Failed after write 1');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_LaterRow_Try()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, the error on the second row leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'try', ReportFormat::Xml, 6, 3);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Failed on row 2');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_LaterRow_TryOk()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, the error on the second row leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'tryok', ReportFormat::Xml, 6, 3);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Failed on row 2');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_Literal_Try()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, Error with a literal text leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'try', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_ErrorInfo_Try()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, Error(ErrorInfo) with a title, a message and a custom dimension leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'try', ReportFormat::Xml, 3, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Info message');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_FieldErrorNoText_Try()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, FieldError without a text leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'try', ReportFormat::Xml, 4, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Report Id must not be 0 in RPT ColErr Row Id=''0''.');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_TestFieldValue_Try()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, TestField with a value leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'try', ReportFormat::Xml, 5, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Mode must be equal to ''99''  in RPT ColErr Row: Id=0. Current value is ''0''.');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_Assert()
    // CLAIM: a column whose source calls a procedure of a codeunit variable leaves the text and code observed here, asserterror Report.SaveAs.
    begin
        Form(Report::"RPT ColErr Cu Var", 'assert', ReportFormat::Xml, 2, 1);
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('assert|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('assert|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_Bool_NoTry()
    // CLAIM: a column whose source calls a procedure of a codeunit variable leaves the text and code observed here, Ok := Report.SaveAs with no TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'bool', ReportFormat::Xml, 2, 1);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_RecRef_TryOk()
    // CLAIM: a column whose source calls a procedure of a codeunit variable leaves the text and code observed here, Ok := Report.SaveAs(.., Pdf or Xml, RecordRef) in a TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'tryrecref', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryrecref|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryrecref|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Xml_Try()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction as Xml.
    begin
        Form(Report::"RPT ColErr Layout", 'try', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Xml_TryOk()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction as Xml.
    begin
        Form(Report::"RPT ColErr Layout", 'tryok', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Pdf_Try()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction as Pdf.
    begin
        Form(Report::"RPT ColErr Layout", 'try', ReportFormat::Pdf, 2, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Pdf_TryOk()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction as Pdf.
    begin
        Form(Report::"RPT ColErr Layout", 'tryok', ReportFormat::Pdf, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Pdf_RecRef()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, Ok := Report.SaveAs(.., Pdf or Xml, RecordRef) in a TryFunction as Pdf.
    begin
        Form(Report::"RPT ColErr Layout", 'tryrecref', ReportFormat::Pdf, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('tryrecref|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryrecref|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Pdf_Assert()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, asserterror Report.SaveAs as Pdf.
    begin
        Form(Report::"RPT ColErr Layout", 'assert', ReportFormat::Pdf, 2, 1);
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('assert|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('assert|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Pdf_Bool()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, Ok := Report.SaveAs with no TryFunction as Pdf.
    begin
        Form(Report::"RPT ColErr Layout", 'bool', ReportFormat::Pdf, 2, 1);
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Word_Xml_TryOk()
    // CLAIM: a column of a report with a Word layout (Xml) leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction as Word.
    begin
        Form(Report::"RPT ColErr Word", 'tryok', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Pdf_Var()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, Ok := Rep.SaveAs on a report variable as Pdf.
    begin
        Form(Report::"RPT ColErr Layout", 'var', ReportFormat::Pdf, 2, 1);
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('var|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('var|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Xml_VarStmt()
    // CLAIM: a column of a report with an RDLC layout file leaves the text and code observed here, asserterror Rep.SaveAs on a report variable as Xml.
    begin
        Form(Report::"RPT ColErr Layout", 'varstmt', ReportFormat::Xml, 2, 1);
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('varstmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('varstmt|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoLayout_Xml_Try()
    // CLAIM: a column of a report with no layout leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction as Xml.
    begin
        Form(Report::"RPT ColErr NoLayout", 'try', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoLayout_Xml_TryOk()
    // CLAIM: a column of a report with no layout leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction as Xml.
    begin
        Form(Report::"RPT ColErr NoLayout", 'tryok', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoLayout_Xml_Bool()
    // CLAIM: a column of a report with no layout leaves the text and code observed here, Ok := Report.SaveAs with no TryFunction as Xml.
    begin
        Form(Report::"RPT ColErr NoLayout", 'bool', ReportFormat::Xml, 2, 1);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoLayout_Xml_Assert()
    // CLAIM: a column of a report with no layout leaves the text and code observed here, asserterror Report.SaveAs as Xml.
    begin
        Form(Report::"RPT ColErr NoLayout", 'assert', ReportFormat::Xml, 2, 1);
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('assert|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('assert|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_WriteBefore_Assert()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, a write before the error leaves the text and code observed here, asserterror Report.SaveAs.
    begin
        Form(Report::"RPT ColErr Cu Var", 'assert', ReportFormat::Xml, 1, 1);
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('assert|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Failed after write 1');
        Observer.Expect('assert|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_WriteBefore_Bool()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, a write before the error leaves the text and code observed here, Ok := Report.SaveAs with no TryFunction.
    begin
        Form(Report::"RPT ColErr Cu Var", 'bool', ReportFormat::Xml, 1, 1);
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '1');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Failed after write 1');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_WriteBefore_Pdf_TryOk()
    // CLAIM: a column of a report with an RDLC layout file, a write before the error leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction as Pdf.
    begin
        Form(Report::"RPT ColErr Layout", 'tryok', ReportFormat::Pdf, 1, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '1');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Failed after write 1');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure PlainExt_Xml_Try()
    // CLAIM: a column that a report extension adds to a report with RDLC and no layout file leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction as Xml.
    begin
        Form(Report::"RPT ColErr Plain", 'try', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('try|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure PlainExt_Xml_TryOk()
    // CLAIM: a column that a report extension adds to a report with RDLC and no layout file leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction as Xml.
    begin
        Form(Report::"RPT ColErr Plain", 'tryok', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure LayoutExt_Pdf_TryOk()
    // CLAIM: a column that a report extension adds to a report with an RDLC layout file leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction as Pdf.
    begin
        Form(Report::"RPT ColErr Layout Base", 'tryok', ReportFormat::Pdf, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure LayoutExt_Pdf_RecRef()
    // CLAIM: a column that a report extension adds to a report with an RDLC layout file leaves the text and code observed here, Ok := Report.SaveAs(.., Pdf or Xml, RecordRef) in a TryFunction as Pdf.
    begin
        Form(Report::"RPT ColErr Layout Base", 'tryrecref', ReportFormat::Pdf, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('tryrecref|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryrecref|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure LayoutExt_Pdf_Assert()
    // CLAIM: a column that a report extension adds to a report with an RDLC layout file leaves the text and code observed here, asserterror Report.SaveAs as Pdf.
    begin
        Form(Report::"RPT ColErr Layout Base", 'assert', ReportFormat::Pdf, 2, 1);
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('assert|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('assert|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Inline_DivZero_Try()
    // CLAIM: a column whose source is an operator (Row.Id div Row.Mode), Integer div 0 leaves the text and code observed here, Report.SaveAs as a statement in a TryFunction.
    begin
        Form(Report::"RPT ColErr Inline", 'try', ReportFormat::Xml, 0, 1);
#if BC28PLUS
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Attempted to divide by zero.');
        Observer.Expect('try|code', 'ReportSourceExpression');
#else
        Observer.Expect('try', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('try|text', 'Attempted to divide by zero.');
        Observer.Expect('try|code', 'AL:DivideByZero');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure Inline_DivZero_TryOk()
    // CLAIM: a column whose source is an operator (Row.Id div Row.Mode), Integer div 0 leaves the text and code observed here, Ok := Report.SaveAs in a TryFunction.
    begin
        Form(Report::"RPT ColErr Inline", 'tryok', ReportFormat::Xml, 0, 1);
#if BC28PLUS
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Attempted to divide by zero.');
        Observer.Expect('tryok|code', 'ReportSourceExpression');
#else
        Observer.Expect('try', 'No');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryok|text', 'Attempted to divide by zero.');
        Observer.Expect('tryok|code', 'AL:DivideByZero');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Pdf_Params()
    // CLAIM: a column of a report with an RDLC layout file, whose source raises an error, leaves the text and code observed here, Report.SaveAs as Pdf with a non-empty parameters text and a RecordRef in a TryFunction.
    begin
        Form(Report::"RPT ColErr Layout", 'tryparams', ReportFormat::Pdf, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('tryparams|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryparams|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure LayoutExt_Pdf_Params()
    // CLAIM: a column that a report extension adds to a report with an RDLC layout file, whose source raises an error, leaves the text and code observed here, Report.SaveAs as Pdf with a non-empty parameters text and a RecordRef in a TryFunction.
    begin
        Form(Report::"RPT ColErr Layout Base", 'tryparams', ReportFormat::Pdf, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('has output', 'No');
        Observer.Expect('log', '0');
        Observer.Expect('tryparams|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryparams|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_Xml_Params()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, whose source raises an error, leaves the text and code observed here, Ok := Report.SaveAs as Xml with a non-empty parameters text with a RecordRef in a TryFunction; no column is written.
    begin
        Form(Report::"RPT ColErr Cu Var", 'tryparams', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryparams|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryparams|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure CuVar_Xml_ParamsNoRef()
    // CLAIM: a column whose source calls a procedure of a codeunit variable, whose source raises an error, leaves the text and code observed here, Ok := Report.SaveAs as Xml with a non-empty parameters text without a RecordRef in a TryFunction; no column is written.
    begin
        Form(Report::"RPT ColErr Cu Var", 'tryparamsnoref', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryparamsnoref|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryparamsnoref|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Xml_Params()
    // CLAIM: a column of a report with an RDLC layout file, whose source raises an error, leaves the text and code observed here, Ok := Report.SaveAs as Xml with a non-empty parameters text with a RecordRef in a TryFunction; no column is written.
    begin
        Form(Report::"RPT ColErr Layout", 'tryparams', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryparams|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryparams|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Layout_Xml_ParamsNoRef()
    // CLAIM: a column of a report with an RDLC layout file, whose source raises an error, leaves the text and code observed here, Ok := Report.SaveAs as Xml with a non-empty parameters text without a RecordRef in a TryFunction; no column is written.
    begin
        Form(Report::"RPT ColErr Layout", 'tryparamsnoref', ReportFormat::Xml, 2, 1);
        Observer.Expect('try', 'Yes');
        Observer.Expect('ok', 'No');
        Observer.Expect('columns', '');
        Observer.Expect('log', '0');
        Observer.Expect('tryparamsnoref|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('tryparamsnoref|code', 'ReportSourceExpression');
        Observer.Verify();
    end;
}

// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-object
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveas-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160), table RPT ColErr Row (82740) and codeunit RPT ColErr Meth2 (82746) of ColumnSourceErrors.al and ColumnSourceErrorsMore.al,
//   reports RPT ColErr NoLayout (82751), RPT ColErr Cu Var (82744), RPT ColErr Layout (82748), RPT ColErr Direct (82742), RPT ColErr Via Table (82743)
// local object: the reports 64030-64042, the report extensions 64031-64041 and the test codeunit 64090 of this file
//   (the report layouts RceColErrF*.rdlc are written by the AL compiler when missing).
// Probe (al-runtime issues 6924 and 10990, a partner suite): follow-up of ColumnSourceErrors.al and ColumnSourceErrorsMore.al, which
//   measured an error raised while a dataset column source is evaluated only as Xml or Pdf, for a report with an RDLC layout or no
//   layout file. This file measures, each step on its own: the formats Xml, Pdf, Excel, Word and Html for a report without a layout,
//   a report with an RDLC layout (with and without a layout file) and a processing-only report, also with a report extension that has a
//   trigger, a column or a layout; the parameters text as Pdf without a RecordRef; a report variable's SaveAs; Report.Run, Report.Execute,
//   Run and RunModal on a report variable; GetLastErrorCallStack after a TryFunction and after asserterror.
//   Cells: Fmt_<Report>_<Format> (Report.SaveAs as a statement and as Ok := Report.SaveAs, each in a TryFunction), Params_..., Var_...,
//   Run_<Report>_<Call>, Stack_<Report>_<Catch>.
//   Reports: NoLayout, RdlcNoFile, RdlcFile (the three of the earlier files), then NoLayTrig, NoLayCol, NoLayLay, RdlcTrig, RdlcCol, RdlcLay
//   (a base report plus a report extension with a trigger, with a column, with a layout) and ProcOnly (ProcessingOnly = true).
// Result (measured on BC 27.5, 28.5 and 29.0, all alike; the frames below the test procedure are dropped from the call stacks):
//   - Xml: the column error is raised for every report that is not processing-only, with the text and code of ColumnSourceErrors.al
//     (an extension's column gives its own column name).
//   - Pdf, Excel and Word: the column error is raised when the report has an RDLC layout file or a layout from a report extension;
//     a report without a layout and an RDLC report without a layout file raise "Report <id> does not have a valid layout. Valid layout
//     types are: Word, RDLC, Excel, and Custom." with code ReportNoLayout, whatever the column does. An extension with a trigger or a
//     column does not give the report a layout.
//   - Html: an RDLC layout (file or from an extension) raises "The Html output format is not supported by the current report layout
//     format." with code ReportUnsupportedFormat; no layout raises ReportNoLayout.
//   - A processing-only report raises "Report <id> is a processing-only report. Output cannot be rendered and saved to a file." with
//     code ReportProcessingOnly for every format, Xml too, and as Report.Run, Report.Execute, Run and RunModal on a report variable it
//     raises the column error. For the other reports Run, Execute, Run and RunModal raise ReportNoLayout (no layout, RDLC without a
//     file, also with an extension trigger); they were measured for no other report here.
//   - As a statement the save raises the error; Ok := Report.SaveAs answers false, raises nothing and leaves the same error as the
//     last error. No output is written. The same holds for a report variable's SaveAs and for a parameters text without a RecordRef.
//   - GetLastErrorCallStack after the TryFunction holds the frame of the TryFunction and of the test procedure; after asserterror only
//     the frame of the test procedure. The frames of the column source and of the procedures it called are not in it.
// BC versions: 27-29

report 64030 "RPT ColErr F NoLay Trig"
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

reportextension 64031 "RPT ColErr F NoLay Trig Ext" extends "RPT ColErr F NoLay Trig"
{
    dataset
    {
        modify(Row)
        {
            trigger OnAfterAfterGetRecord()
            begin
            end;
        }
    }
}

report 64032 "RPT ColErr F NoLay Col"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
        }
    }
}

reportextension 64033 "RPT ColErr F NoLay Col Ext" extends "RPT ColErr F NoLay Col"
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

report 64034 "RPT ColErr F NoLay Lay"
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

reportextension 64035 "RPT ColErr F NoLay Lay Ext" extends "RPT ColErr F NoLay Lay"
{
    rendering
    {
        layout(ColErrFNoLay)
        {
            Type = RDLC;
            LayoutFile = './_fixtures/layouts/RceColErrF1.rdlc';
        }
    }
}

report 64036 "RPT ColErr F Rdlc Trig"
{
    RDLCLayout = './_fixtures/layouts/RceColErrF2.rdlc';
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

reportextension 64037 "RPT ColErr F Rdlc Trig Ext" extends "RPT ColErr F Rdlc Trig"
{
    dataset
    {
        modify(Row)
        {
            trigger OnAfterAfterGetRecord()
            begin
            end;
        }
    }
}

report 64038 "RPT ColErr F Rdlc Col"
{
    RDLCLayout = './_fixtures/layouts/RceColErrF3.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Row")
        {
            column(Id; Row.Id) { }
        }
    }
}

reportextension 64039 "RPT ColErr F Rdlc Col Ext" extends "RPT ColErr F Rdlc Col"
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

report 64040 "RPT ColErr F Rdlc Lay"
{
    RDLCLayout = './_fixtures/layouts/RceColErrF4.rdlc';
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

reportextension 64041 "RPT ColErr F Rdlc Lay Ext" extends "RPT ColErr F Rdlc Lay"
{
    rendering
    {
        layout(ColErrFRdlcLay)
        {
            Type = RDLC;
            LayoutFile = './_fixtures/layouts/RceColErrF5.rdlc';
        }
    }
}

report 64042 "RPT ColErr F ProcOnly"
{
    ProcessingOnly = true;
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

codeunit 64090 "RPT ColErr Fmt Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    // One row, Id 1, Mode 2: the column source of every report here raises Error('Literal failure').
    local procedure Initialize()
    var
        Row: Record "RPT ColErr Row";
    begin
        Row.DeleteAll();
        Observer.Discard();
        Row.Init();
        Row.Id := 1;
        Row.Mode := 2;
        Row.Insert();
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
    local procedure TryParamsNoRef(ReportId: Integer; Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Ok := Report.SaveAs(ReportId, '<?xml version="1.0" standalone="yes"?><ReportParameters></ReportParameters>', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryParamsRef(ReportId: Integer; Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Row: Record "RPT ColErr Row";
        RecRef: RecordRef;
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        RecRef.GetTable(Row);
        Ok := Report.SaveAs(ReportId, '<?xml version="1.0" standalone="yes"?><ReportParameters></ReportParameters>', Fmt, OutStr, RecRef);
    end;

    // The frames of this test codeunit only: the frames below the test procedure belong to the test runner, which differs per BC version.
    local procedure OwnFrames(Stack: Text): Text
    var
        Frame: Text;
        Result: Text;
    begin
        foreach Frame in Stack.Split('\') do
            if Frame.Contains('"RPT ColErr Fmt Tests"') then
                Result += Frame + '\';
        exit(Result);
    end;

    local procedure Tail(var TempBlob: Codeunit "Temp Blob"; Name: Text; Done: Boolean)
    begin
        Observer.Observe(Name + '|try', Format(Done));
        Observer.ObserveError(Name);
        Observer.Observe(Name + '|output', Format(TempBlob.HasValue()));
    end;

    // Report.SaveAs as a statement, then as Ok := Report.SaveAs, each in a TryFunction.
    local procedure Both(ReportId: Integer; Fmt: ReportFormat)
    var
        TempBlob: Codeunit "Temp Blob";
        TempBlob2: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'stmt', TryStmt(ReportId, Fmt, TempBlob));
        ClearLastError();
        Tail(TempBlob2, 'bool', TryBool(ReportId, Fmt, Ok, TempBlob2));
        Observer.Observe('bool|ok', Format(Ok));
    end;

    local procedure One(ReportId: Integer; Fmt: ReportFormat; Mode: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        case Mode of
            'noref':
                Done := TryParamsNoRef(ReportId, Fmt, Ok, TempBlob);
            'ref':
                Done := TryParamsRef(ReportId, Fmt, Ok, TempBlob);
        end;
        Tail(TempBlob, Mode, Done);
        Observer.Observe(Mode + '|ok', Format(Ok));
    end;








    [TryFunction]
    local procedure TryRun_NoLayTrig()
    var
        Row: Record "RPT ColErr Row";
    begin
        Report.Run(Report::"RPT ColErr F NoLay Trig", false, false, Row);
    end;

    [TryFunction]
    local procedure TryExecute_NoLayTrig()
    begin
        Report.Execute(Report::"RPT ColErr F NoLay Trig", '');
    end;

    [TryFunction]
    local procedure TryVarRun_NoLayTrig()
    var
        Rep: Report "RPT ColErr F NoLay Trig";
    begin
        Rep.Run();
    end;

    [TryFunction]
    local procedure TryVarRunModal_NoLayTrig()
    var
        Rep: Report "RPT ColErr F NoLay Trig";
    begin
        Rep.RunModal();
    end;






































































    [TryFunction]
    local procedure TryVarStmt_NoLayout(Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Rep: Report "RPT ColErr NoLayout";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Rep.SaveAs('', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryVarBool_NoLayout(Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Rep: Report "RPT ColErr NoLayout";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Ok := Rep.SaveAs('', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryVarStmt_RdlcNoFile(Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Rep: Report "RPT ColErr Cu Var";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Rep.SaveAs('', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryVarBool_RdlcNoFile(Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Rep: Report "RPT ColErr Cu Var";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Ok := Rep.SaveAs('', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryVarStmt_ProcOnly(Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Rep: Report "RPT ColErr F ProcOnly";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Rep.SaveAs('', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryVarBool_ProcOnly(Fmt: ReportFormat; var Ok: Boolean; var TempBlob: Codeunit "Temp Blob")
    var
        Rep: Report "RPT ColErr F ProcOnly";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Ok := Rep.SaveAs('', Fmt, OutStr);
    end;

    [TryFunction]
    local procedure TryRun_NoLayout()
    var
        Row: Record "RPT ColErr Row";
    begin
        Report.Run(Report::"RPT ColErr NoLayout", false, false, Row);
    end;

    [TryFunction]
    local procedure TryExecute_NoLayout()
    begin
        Report.Execute(Report::"RPT ColErr NoLayout", '');
    end;

    [TryFunction]
    local procedure TryVarRun_NoLayout()
    var
        Rep: Report "RPT ColErr NoLayout";
    begin
        Rep.Run();
    end;

    [TryFunction]
    local procedure TryVarRunModal_NoLayout()
    var
        Rep: Report "RPT ColErr NoLayout";
    begin
        Rep.RunModal();
    end;






    [TryFunction]
    local procedure TryRun_RdlcNoFile()
    var
        Row: Record "RPT ColErr Row";
    begin
        Report.Run(Report::"RPT ColErr Cu Var", false, false, Row);
    end;

    [TryFunction]
    local procedure TryExecute_RdlcNoFile()
    begin
        Report.Execute(Report::"RPT ColErr Cu Var", '');
    end;

    [TryFunction]
    local procedure TryVarRun_RdlcNoFile()
    var
        Rep: Report "RPT ColErr Cu Var";
    begin
        Rep.Run();
    end;

    [TryFunction]
    local procedure TryVarRunModal_RdlcNoFile()
    var
        Rep: Report "RPT ColErr Cu Var";
    begin
        Rep.RunModal();
    end;






    [TryFunction]
    local procedure TryRun_ProcOnly()
    var
        Row: Record "RPT ColErr Row";
    begin
        Report.Run(Report::"RPT ColErr F ProcOnly", false, false, Row);
    end;

    [TryFunction]
    local procedure TryExecute_ProcOnly()
    begin
        Report.Execute(Report::"RPT ColErr F ProcOnly", '');
    end;

    [TryFunction]
    local procedure TryVarRun_ProcOnly()
    var
        Rep: Report "RPT ColErr F ProcOnly";
    begin
        Rep.Run();
    end;

    [TryFunction]
    local procedure TryVarRunModal_ProcOnly()
    var
        Rep: Report "RPT ColErr F ProcOnly";
    begin
        Rep.RunModal();
    end;






    local procedure TryCall_NoLayout_Run(): Boolean
    begin
        exit(TryRun_NoLayout());
    end;

    local procedure TryCall_NoLayout_Execute(): Boolean
    begin
        exit(TryExecute_NoLayout());
    end;

    local procedure TryCall_NoLayout_VarRun(): Boolean
    begin
        exit(TryVarRun_NoLayout());
    end;

    local procedure TryCall_NoLayout_VarRunModal(): Boolean
    begin
        exit(TryVarRunModal_NoLayout());
    end;

    local procedure TryCall_RdlcNoFile_Run(): Boolean
    begin
        exit(TryRun_RdlcNoFile());
    end;

    local procedure TryCall_RdlcNoFile_Execute(): Boolean
    begin
        exit(TryExecute_RdlcNoFile());
    end;

    local procedure TryCall_RdlcNoFile_VarRun(): Boolean
    begin
        exit(TryVarRun_RdlcNoFile());
    end;

    local procedure TryCall_RdlcNoFile_VarRunModal(): Boolean
    begin
        exit(TryVarRunModal_RdlcNoFile());
    end;

    local procedure TryCall_ProcOnly_Run(): Boolean
    begin
        exit(TryRun_ProcOnly());
    end;

    local procedure TryCall_ProcOnly_Execute(): Boolean
    begin
        exit(TryExecute_ProcOnly());
    end;

    local procedure TryCall_ProcOnly_VarRun(): Boolean
    begin
        exit(TryVarRun_ProcOnly());
    end;

    local procedure TryCall_ProcOnly_VarRunModal(): Boolean
    begin
        exit(TryVarRunModal_ProcOnly());
    end;

    local procedure TryCall_NoLayTrig_Run(): Boolean
    begin
        exit(TryRun_NoLayTrig());
    end;

    local procedure TryCall_NoLayTrig_Execute(): Boolean
    begin
        exit(TryExecute_NoLayTrig());
    end;

    local procedure TryCall_NoLayTrig_VarRun(): Boolean
    begin
        exit(TryVarRun_NoLayTrig());
    end;

    local procedure TryCall_NoLayTrig_VarRunModal(): Boolean
    begin
        exit(TryVarRunModal_NoLayTrig());
    end;

    [TryFunction]
    local procedure TryStack_Direct()
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RPT ColErr Direct", '', ReportFormat::Xml, OutStr);
    end;



    [TryFunction]
    local procedure TryStack_ViaTable()
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RPT ColErr Via Table", '', ReportFormat::Xml, OutStr);
    end;



    [TryFunction]
    local procedure TryStack_CuVar()
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RPT ColErr Cu Var", '', ReportFormat::Xml, OutStr);
    end;

























    [Test]
    procedure Params_RdlcNoFile_Pdf_NoRecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr Cu Var as Pdf with a non-empty parameters text without a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr Cu Var", ReportFormat::Pdf, 'noref');
        Observer.Expect('noref|try', 'Yes');
        Observer.Expect('noref|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('noref|code', 'ReportNoLayout');
        Observer.Expect('noref|output', 'No');
        Observer.Expect('noref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_RdlcNoFile_Pdf_Bool()
    // CLAIM: SaveAs on a report variable of RPT ColErr Cu Var as Pdf, as Ok := Rep.SaveAs, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarBool_RdlcNoFile(ReportFormat::Pdf, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'Yes');
        Observer.Expect('var|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('var|code', 'ReportNoLayout');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Run_ProcOnly_Run()
    // CLAIM: Run of the report RPT ColErr F ProcOnly (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_ProcOnly_Run();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('call|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Run_ProcOnly_Execute()
    // CLAIM: Execute of the report RPT ColErr F ProcOnly (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_ProcOnly_Execute();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('call|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Run_ProcOnly_VarRun()
    // CLAIM: VarRun of the report RPT ColErr F ProcOnly (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_ProcOnly_VarRun();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('call|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Run_ProcOnly_VarRunModal()
    // CLAIM: VarRunModal of the report RPT ColErr F ProcOnly (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_ProcOnly_VarRunModal();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('call|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayout_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr NoLayout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr NoLayout", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayout_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr NoLayout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr NoLayout", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayout_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr NoLayout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr NoLayout", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayout_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr NoLayout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr NoLayout", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayTrig_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Trig", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayTrig_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Trig", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayTrig_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Trig", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayTrig_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Trig", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayCol_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr F NoLay Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Col", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64032 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64032 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayCol_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr F NoLay Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Col", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64032 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64032 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayCol_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr F NoLay Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Col", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64032 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64032 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayCol_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr F NoLay Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Col", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64032 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64032 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_ProcOnly_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr F ProcOnly (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F ProcOnly", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_ProcOnly_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr F ProcOnly (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F ProcOnly", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_ProcOnly_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr F ProcOnly (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F ProcOnly", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Params_NoLayout_Pdf_NoRecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr NoLayout as Pdf with a non-empty parameters text without a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr NoLayout", ReportFormat::Pdf, 'noref');
        Observer.Expect('noref|try', 'Yes');
        Observer.Expect('noref|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('noref|code', 'ReportNoLayout');
        Observer.Expect('noref|output', 'No');
        Observer.Expect('noref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Params_ProcOnly_Pdf_NoRecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr F ProcOnly as Pdf with a non-empty parameters text without a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr F ProcOnly", ReportFormat::Pdf, 'noref');
        Observer.Expect('noref|try', 'Yes');
        Observer.Expect('noref|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('noref|code', 'ReportProcessingOnly');
        Observer.Expect('noref|output', 'No');
        Observer.Expect('noref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Params_NoLayout_Pdf_RecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr NoLayout as Pdf with a non-empty parameters text with a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr NoLayout", ReportFormat::Pdf, 'ref');
        Observer.Expect('ref|try', 'Yes');
        Observer.Expect('ref|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('ref|code', 'ReportNoLayout');
        Observer.Expect('ref|output', 'No');
        Observer.Expect('ref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Params_ProcOnly_Xml_NoRecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr F ProcOnly as Xml with a non-empty parameters text without a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr F ProcOnly", ReportFormat::Xml, 'noref');
        Observer.Expect('noref|try', 'Yes');
        Observer.Expect('noref|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('noref|code', 'ReportProcessingOnly');
        Observer.Expect('noref|output', 'No');
        Observer.Expect('noref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Params_ProcOnly_Xml_RecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr F ProcOnly as Xml with a non-empty parameters text with a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr F ProcOnly", ReportFormat::Xml, 'ref');
        Observer.Expect('ref|try', 'Yes');
        Observer.Expect('ref|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('ref|code', 'ReportProcessingOnly');
        Observer.Expect('ref|output', 'No');
        Observer.Expect('ref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_NoLayout_Pdf_Stmt()
    // CLAIM: SaveAs on a report variable of RPT ColErr NoLayout as Pdf, as a statement, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarStmt_NoLayout(ReportFormat::Pdf, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'No');
        Observer.Expect('var|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('var|code', 'ReportNoLayout');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_NoLayout_Pdf_Bool()
    // CLAIM: SaveAs on a report variable of RPT ColErr NoLayout as Pdf, as Ok := Rep.SaveAs, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarBool_NoLayout(ReportFormat::Pdf, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'Yes');
        Observer.Expect('var|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('var|code', 'ReportNoLayout');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_ProcOnly_Xml_Stmt()
    // CLAIM: SaveAs on a report variable of RPT ColErr F ProcOnly as Xml, as a statement, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarStmt_ProcOnly(ReportFormat::Xml, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'No');
        Observer.Expect('var|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('var|code', 'ReportProcessingOnly');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_ProcOnly_Xml_Bool()
    // CLAIM: SaveAs on a report variable of RPT ColErr F ProcOnly as Xml, as Ok := Rep.SaveAs, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarBool_ProcOnly(ReportFormat::Xml, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'Yes');
        Observer.Expect('var|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('var|code', 'ReportProcessingOnly');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_ProcOnly_Pdf_Stmt()
    // CLAIM: SaveAs on a report variable of RPT ColErr F ProcOnly as Pdf, as a statement, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarStmt_ProcOnly(ReportFormat::Pdf, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'No');
        Observer.Expect('var|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('var|code', 'ReportProcessingOnly');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_ProcOnly_Pdf_Bool()
    // CLAIM: SaveAs on a report variable of RPT ColErr F ProcOnly as Pdf, as Ok := Rep.SaveAs, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarBool_ProcOnly(ReportFormat::Pdf, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'Yes');
        Observer.Expect('var|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('var|code', 'ReportProcessingOnly');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Run_NoLayout_Run()
    // CLAIM: Run of the report RPT ColErr NoLayout (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_NoLayout_Run();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_NoLayout_Execute()
    // CLAIM: Execute of the report RPT ColErr NoLayout (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_NoLayout_Execute();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_NoLayout_VarRun()
    // CLAIM: VarRun of the report RPT ColErr NoLayout (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_NoLayout_VarRun();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_NoLayout_VarRunModal()
    // CLAIM: VarRunModal of the report RPT ColErr NoLayout (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_NoLayout_VarRunModal();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 82751 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_NoLayTrig_Run()
    // CLAIM: Run of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_NoLayTrig_Run();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_NoLayTrig_Execute()
    // CLAIM: Execute of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_NoLayTrig_Execute();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_NoLayTrig_VarRun()
    // CLAIM: VarRun of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_NoLayTrig_VarRun();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_NoLayTrig_VarRunModal()
    // CLAIM: VarRunModal of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_NoLayTrig_VarRunModal();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 64030 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayout_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr NoLayout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr NoLayout", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcNoFile_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr Cu Var (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Cu Var", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcFile_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr Layout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Layout", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcFile_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr Layout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Layout", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcFile_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr Layout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Layout", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcFile_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr Layout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Layout", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayTrig_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr F NoLay Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Trig", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayCol_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr F NoLay Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Col", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayLay_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr F NoLay Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Lay", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcTrig_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr F Rdlc Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Trig", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcTrig_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr F Rdlc Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Trig", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcTrig_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr F Rdlc Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Trig", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcTrig_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr F Rdlc Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Trig", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcCol_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr F Rdlc Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Col", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcCol_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr F Rdlc Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Col", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcCol_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr F Rdlc Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Col", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcCol_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr F Rdlc Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Col", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''ExtVal'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcLay_Xml()
    // CLAIM: Report.SaveAs as Xml of the report RPT ColErr F Rdlc Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Lay", ReportFormat::Xml);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcLay_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr F Rdlc Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Lay", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcLay_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr F Rdlc Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Lay", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcLay_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr F Rdlc Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Lay", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_NoLayout_Xml_Stmt()
    // CLAIM: SaveAs on a report variable of RPT ColErr NoLayout as Xml, as a statement, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarStmt_NoLayout(ReportFormat::Xml, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'No');
        Observer.Expect('var|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('var|code', 'ReportSourceExpression');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_NoLayout_Xml_Bool()
    // CLAIM: SaveAs on a report variable of RPT ColErr NoLayout as Xml, as Ok := Rep.SaveAs, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarBool_NoLayout(ReportFormat::Xml, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'Yes');
        Observer.Expect('var|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('var|code', 'ReportSourceExpression');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_RdlcNoFile_Xml_Stmt()
    // CLAIM: SaveAs on a report variable of RPT ColErr Cu Var as Xml, as a statement, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarStmt_RdlcNoFile(ReportFormat::Xml, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'No');
        Observer.Expect('var|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('var|code', 'ReportSourceExpression');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_RdlcNoFile_Xml_Bool()
    // CLAIM: SaveAs on a report variable of RPT ColErr Cu Var as Xml, as Ok := Rep.SaveAs, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarBool_RdlcNoFile(ReportFormat::Xml, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'Yes');
        Observer.Expect('var|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('var|code', 'ReportSourceExpression');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Stack_Direct_Try()
    // CLAIM: GetLastErrorCallStack after a TryFunction that ran Report.SaveAs as Xml of the report 82742 (its column source raises Error with a text) holds the observed text (the app version is replaced by the observer; only the frames of this test codeunit are kept, the frames of the test runner below them are dropped).
    begin
        Initialize();
        ClearLastError();
        Observer.Observe('try', Format(TryStack_Direct()));
        Observer.Observe('stack', OwnFrames(GetLastErrorCallStack()));
        Observer.Expect('try', 'No');
        Observer.Expect('stack', '"RPT ColErr Fmt Tests"(CodeUnit 64090).TryStack_Direct line 6 - AL Language Coverage Tests by AL Language version x\"RPT ColErr Fmt Tests"(CodeUnit 64090).Stack_Direct_Try line 5 - AL Language Coverage Tests by AL Language version x\');
        Observer.Verify();
    end;

    [Test]
    procedure Stack_Direct_Assert()
    // CLAIM: GetLastErrorCallStack after asserterror Report.SaveAs as Xml of the report 82742 (its column source raises Error with a text) holds the observed text (the app version is replaced by the observer; only the frames of this test codeunit are kept, the frames of the test runner below them are dropped).
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Initialize();
        ClearLastError();
        TempBlob.CreateOutStream(OutStr);
        asserterror Report.SaveAs(Report::"RPT ColErr Direct", '', ReportFormat::Xml, OutStr);
        Observer.Observe('stack', OwnFrames(GetLastErrorCallStack()));
        Observer.Expect('stack', '"RPT ColErr Fmt Tests"(CodeUnit 64090).Stack_Direct_Assert line 9 - AL Language Coverage Tests by AL Language version x\');
        Observer.Verify();
    end;

    [Test]
    procedure Stack_ViaTable_Try()
    // CLAIM: GetLastErrorCallStack after a TryFunction that ran Report.SaveAs as Xml of the report 82743 (its column source raises Error with a text) holds the observed text (the app version is replaced by the observer; only the frames of this test codeunit are kept, the frames of the test runner below them are dropped).
    begin
        Initialize();
        ClearLastError();
        Observer.Observe('try', Format(TryStack_ViaTable()));
        Observer.Observe('stack', OwnFrames(GetLastErrorCallStack()));
        Observer.Expect('try', 'No');
        Observer.Expect('stack', '"RPT ColErr Fmt Tests"(CodeUnit 64090).TryStack_ViaTable line 6 - AL Language Coverage Tests by AL Language version x\"RPT ColErr Fmt Tests"(CodeUnit 64090).Stack_ViaTable_Try line 5 - AL Language Coverage Tests by AL Language version x\');
        Observer.Verify();
    end;

    [Test]
    procedure Stack_ViaTable_Assert()
    // CLAIM: GetLastErrorCallStack after asserterror Report.SaveAs as Xml of the report 82743 (its column source raises Error with a text) holds the observed text (the app version is replaced by the observer; only the frames of this test codeunit are kept, the frames of the test runner below them are dropped).
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Initialize();
        ClearLastError();
        TempBlob.CreateOutStream(OutStr);
        asserterror Report.SaveAs(Report::"RPT ColErr Via Table", '', ReportFormat::Xml, OutStr);
        Observer.Observe('stack', OwnFrames(GetLastErrorCallStack()));
        Observer.Expect('stack', '"RPT ColErr Fmt Tests"(CodeUnit 64090).Stack_ViaTable_Assert line 9 - AL Language Coverage Tests by AL Language version x\');
        Observer.Verify();
    end;

    [Test]
    procedure Stack_CuVar_Try()
    // CLAIM: GetLastErrorCallStack after a TryFunction that ran Report.SaveAs as Xml of the report 82744 (its column source raises Error with a text) holds the observed text (the app version is replaced by the observer; only the frames of this test codeunit are kept, the frames of the test runner below them are dropped).
    begin
        Initialize();
        ClearLastError();
        Observer.Observe('try', Format(TryStack_CuVar()));
        Observer.Observe('stack', OwnFrames(GetLastErrorCallStack()));
        Observer.Expect('try', 'No');
        Observer.Expect('stack', '"RPT ColErr Fmt Tests"(CodeUnit 64090).TryStack_CuVar line 6 - AL Language Coverage Tests by AL Language version x\"RPT ColErr Fmt Tests"(CodeUnit 64090).Stack_CuVar_Try line 5 - AL Language Coverage Tests by AL Language version x\');
        Observer.Verify();
    end;

    [Test]
    procedure Stack_CuVar_Assert()
    // CLAIM: GetLastErrorCallStack after asserterror Report.SaveAs as Xml of the report 82744 (its column source raises Error with a text) holds the observed text (the app version is replaced by the observer; only the frames of this test codeunit are kept, the frames of the test runner below them are dropped).
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Initialize();
        ClearLastError();
        TempBlob.CreateOutStream(OutStr);
        asserterror Report.SaveAs(Report::"RPT ColErr Cu Var", '', ReportFormat::Xml, OutStr);
        Observer.Observe('stack', OwnFrames(GetLastErrorCallStack()));
        Observer.Expect('stack', '"RPT ColErr Fmt Tests"(CodeUnit 64090).Stack_CuVar_Assert line 9 - AL Language Coverage Tests by AL Language version x\');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcNoFile_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr Cu Var (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Cu Var", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcNoFile_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr Cu Var (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Cu Var", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcNoFile_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr Cu Var (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Cu Var", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcNoFile_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr Cu Var (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Cu Var", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcFile_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr Layout (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr Layout", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('stmt|code', 'ReportUnsupportedFormat');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('bool|code', 'ReportUnsupportedFormat');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayLay_Pdf()
    // CLAIM: Report.SaveAs as Pdf of the report RPT ColErr F NoLay Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Lay", ReportFormat::Pdf);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayLay_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr F NoLay Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Lay", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayLay_Word()
    // CLAIM: Report.SaveAs as Word of the report RPT ColErr F NoLay Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Lay", ReportFormat::Word);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_NoLayLay_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr F NoLay Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F NoLay Lay", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('stmt|code', 'ReportUnsupportedFormat');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('bool|code', 'ReportUnsupportedFormat');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcTrig_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr F Rdlc Trig (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Trig", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('stmt|code', 'ReportUnsupportedFormat');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('bool|code', 'ReportUnsupportedFormat');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcCol_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr F Rdlc Col (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Col", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('stmt|code', 'ReportUnsupportedFormat');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('bool|code', 'ReportUnsupportedFormat');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_RdlcLay_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr F Rdlc Lay (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F Rdlc Lay", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('stmt|code', 'ReportUnsupportedFormat');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('bool|code', 'ReportUnsupportedFormat');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_ProcOnly_Excel()
    // CLAIM: Report.SaveAs as Excel of the report RPT ColErr F ProcOnly (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F ProcOnly", ReportFormat::Excel);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Fmt_ProcOnly_Html()
    // CLAIM: Report.SaveAs as Html of the report RPT ColErr F ProcOnly (its column source raises Error with a text) leaves the observed result as a statement and as Ok := Report.SaveAs in a TryFunction.
    begin
        Both(Report::"RPT ColErr F ProcOnly", ReportFormat::Html);
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|output', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 64042 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|output', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Params_RdlcFile_Pdf_NoRecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr Layout as Pdf with a non-empty parameters text without a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr Layout", ReportFormat::Pdf, 'noref');
        Observer.Expect('noref|try', 'Yes');
        Observer.Expect('noref|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('noref|code', 'ReportSourceExpression');
        Observer.Expect('noref|output', 'No');
        Observer.Expect('noref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Params_NoLayout_Xml_NoRecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr NoLayout as Xml with a non-empty parameters text without a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr NoLayout", ReportFormat::Xml, 'noref');
        Observer.Expect('noref|try', 'Yes');
        Observer.Expect('noref|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('noref|code', 'ReportSourceExpression');
        Observer.Expect('noref|output', 'No');
        Observer.Expect('noref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Params_NoLayout_Xml_RecRef()
    // CLAIM: Ok := Report.SaveAs of the report RPT ColErr NoLayout as Xml with a non-empty parameters text with a RecordRef, in a TryFunction, leaves the observed result.
    begin
        One(Report::"RPT ColErr NoLayout", ReportFormat::Xml, 'ref');
        Observer.Expect('ref|try', 'Yes');
        Observer.Expect('ref|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('ref|code', 'ReportSourceExpression');
        Observer.Expect('ref|output', 'No');
        Observer.Expect('ref|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Var_RdlcNoFile_Pdf_Stmt()
    // CLAIM: SaveAs on a report variable of RPT ColErr Cu Var as Pdf, as a statement, in a TryFunction, leaves the observed result.
    var
        TempBlob: Codeunit "Temp Blob";
        Ok: Boolean;
    begin
        Initialize();
        ClearLastError();
        Tail(TempBlob, 'var', TryVarStmt_RdlcNoFile(ReportFormat::Pdf, Ok, TempBlob));
        Observer.Observe('var|ok', Format(Ok));
        Observer.Expect('var|try', 'No');
        Observer.Expect('var|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('var|code', 'ReportNoLayout');
        Observer.Expect('var|output', 'No');
        Observer.Expect('var|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Run_RdlcNoFile_Run()
    // CLAIM: Run of the report RPT ColErr Cu Var (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_RdlcNoFile_Run();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_RdlcNoFile_Execute()
    // CLAIM: Execute of the report RPT ColErr Cu Var (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_RdlcNoFile_Execute();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_RdlcNoFile_VarRun()
    // CLAIM: VarRun of the report RPT ColErr Cu Var (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_RdlcNoFile_VarRun();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;

    [Test]
    procedure Run_RdlcNoFile_VarRunModal()
    // CLAIM: VarRunModal of the report RPT ColErr Cu Var (its column source raises Error with a text) in a TryFunction leaves the observed result: whether the columns are evaluated and raise.
    var
        Done: Boolean;
    begin
        Initialize();
        ClearLastError();
        Done := TryCall_RdlcNoFile_VarRunModal();
        Observer.Observe('try', Format(Done));
        if not Done then
            Observer.ObserveError('call');
        Observer.Expect('try', 'No');
        Observer.Expect('call|text', 'Report 82744 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('call|code', 'ReportNoLayout');
        Observer.Verify();
    end;
}

codeunit 50131 "HSI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        TB: Record "HSI Blob" temporary;
        Log: Codeunit "HSI Log";

    local procedure Start(var O: OutStream)
    begin
        GlobalLanguage(1033);
        Log.Take();
        ClearLastError();
        TB.Data.CreateOutStream(O);
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1> got <%2>', Expected, Actual);
    end;

    local procedure Failed(Ok: Boolean; Triggers: Text)
    begin
        Expect('No', Format(Ok));
        Expect('ReportUnsupportedFormat', GetLastErrorCode());
        Expect('The Html output format is not supported by the current report layout format.', GetLastErrorText());
        Expect(Triggers, Log.Take());
    end;

    [TryFunction]
    local procedure TryStream(Id: Integer; var O: OutStream)
    begin
        Report.SaveAs(Id, '', ReportFormat::Html, O);
    end;

    [TryFunction]
    local procedure TryParameters(Id: Integer; var O: OutStream)
    begin
        Report.SaveAs(Id, '<?xml version="1.0" standalone="yes"?><ReportParameters/>', ReportFormat::Html, O);
    end;

    [TryFunction]
    local procedure TryVariable(var O: OutStream)
    var
        Rep: Report "HSI Rdlc";
    begin
        Rep.SaveAs('', ReportFormat::Html, O);
    end;

    [TryFunction]
    local procedure TryFile()
    begin
        Report.SaveAsHtml(Report::"HSI Rdlc", 'hsi-statement.html');
    end;

    [Test]
    procedure T01_Rdlc_StaticStream_Used()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI Rdlc", '', ReportFormat::Html, O), 'init;');
    end;

    [Test]
    procedure T02_Rdlc_StaticStream_Statement()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(TryStream(Report::"HSI Rdlc", O), 'init;');
    end;

    [Test]
    procedure T03_Rdlc_StaticStream_RecordRef()
    var
        I: Record Integer;
        RR: RecordRef;
        O: OutStream;
    begin
        Start(O);
        I.SetRange(Number, 1);
        RR.GetTable(I);
        Failed(Report.SaveAs(Report::"HSI Rdlc", '', ReportFormat::Html, O, RR), 'init;');
    end;

    [Test]
    procedure T04_Rdlc_SaveAsHtmlFile()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAsHtml(Report::"HSI Rdlc", 'hsi.html'), 'init;');
    end;

    [Test]
    procedure T05_Rdlc_SaveAsHtmlFile_Record()
    var
        I: Record Integer;
        O: OutStream;
    begin
        Start(O);
        I.SetRange(Number, 1);
        Failed(Report.SaveAsHtml(Report::"HSI Rdlc", 'hsi-r.html', I), 'init;');
    end;

    [Test]
    procedure T06_Rdlc_Variable_Used()
    var
        Rep: Report "HSI Rdlc";
        O: OutStream;
    begin
        Start(O);
        Failed(Rep.SaveAs('', ReportFormat::Html, O), 'init;');
    end;

    [Test]
    procedure T07_Rdlc_Variable_SaveAsHtmlFile()
    var
        Rep: Report "HSI Rdlc";
        O: OutStream;
    begin
        Start(O);
        Failed(Rep.SaveAsHtml('hsi-v.html'), 'init;');
    end;

    [Test]
    procedure T08_Legacy_StaticStream_Used()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI Legacy", '', ReportFormat::Html, O), 'init;');
    end;

    [Test]
    procedure T09_Legacy_StaticStream_Statement()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(TryStream(Report::"HSI Legacy", O), 'init;');
    end;

    [Test]
    procedure T10_RdlcWord_Statement()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(TryStream(Report::"HSI RdlcWord", O), '');
    end;

    [Test]
    procedure T11_RdlcWord_Used()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI RdlcWord", '', ReportFormat::Html, O), '');
    end;

    [Test]
    procedure T12_RdlcWordWithInit_Used_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI RdlcWord Init", '', ReportFormat::Html, O), 'init;');
    end;

    [Test]
    procedure T13_RdlcWordWithInit_Statement_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(TryStream(Report::"HSI RdlcWord Init", O), 'init;');
    end;

    [Test]
    procedure T14_InitRaises_Used_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('No', Format(Report.SaveAs(Report::"HSI Raises", '', ReportFormat::Html, O)));
        Expect('boom', GetLastErrorText());
    end;

    [Test]
    procedure T15_InitRaises_Statement_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('No', Format(TryStream(Report::"HSI Raises", O)));
        Expect('boom', GetLastErrorText());
    end;

    [Test]
    procedure T16_InitQuits_Used_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('No', Format(Report.SaveAs(Report::"HSI Quits", '', ReportFormat::Html, O)));
        Expect('', GetLastErrorText());
    end;

    [Test]
    procedure T17_InitQuits_Statement_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('Yes', Format(TryStream(Report::"HSI Quits", O)));
        Expect('', GetLastErrorText());
    end;

    [Test]
    procedure T18_Parameters_Used_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI Rdlc", '<?xml version="1.0" standalone="yes"?><ReportParameters/>', ReportFormat::Html, O), '');
    end;

    [Test]
    procedure T19_Parameters_Statement_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(TryParameters(Report::"HSI Rdlc", O), '');
    end;

    [Test]
    procedure T20_Extended_Used_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI Extended", '', ReportFormat::Html, O), 'init;');
    end;

    [Test]
    procedure T21_RequestPageTrigger_Used_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI RequestInit", '', ReportFormat::Html, O), '');
    end;

    [Test]
    procedure T22_ProcessingOnly_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('Yes', Format(Report.SaveAs(Report::"HSI ProcOnly", '', ReportFormat::Html, O)));
    end;

    [Test]
    procedure T23_Variable_Statement_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(TryVariable(O), 'init;');
    end;

    [Test]
    procedure T24_SaveAsHtmlFile_Statement_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(TryFile(), 'init;');
    end;

    [Test]
    procedure T25_NoInit_Used()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI NoInit", '', ReportFormat::Html, O), '');
    end;

    [Test]
    procedure T26_Rdlc_Stream_Pdf_Control()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('Yes', Format(Report.SaveAs(Report::"HSI Rdlc", '', ReportFormat::Pdf, O)));
        Expect('init;pre=PDF;rec=PDF;render=PDF;post=PDF;', Log.Take().Replace('Pdf', 'PDF'));
    end;

    [Test]
    procedure T27_SaveAsPdfFile_TargetFormat()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('Yes', Format(Report.SaveAsPdf(Report::"HSI Rdlc", 'hsi.pdf')));
        Expect('init;pre=PDF;rec=PDF;render=PDF;post=PDF;', Log.Take().Replace('Pdf', 'PDF'));
    end;

    [Test]
    procedure T28_SaveAsPdfFile_Record_AsMain()
    var
        I: Record Integer;
        O: OutStream;
    begin
        Start(O);
        I.SetRange(Number, 1);
        Expect('Yes', Format(Report.SaveAsPdf(Report::"HSI Rdlc", 'hsi-rec.pdf', I)));
    end;

    [Test]
    procedure T29_Variable_SaveAsPdfFile_AsMain()
    var
        Rep: Report "HSI Rdlc";
        O: OutStream;
    begin
        Start(O);
        Expect('Yes', Format(Rep.SaveAsPdf('hsi-var.pdf')));
    end;

    [Test]
    procedure T30_Extended_SaveAsPdfFile_AsMain()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('Yes', Format(Report.SaveAsPdf(Report::"HSI Extended", 'hsi-ext.pdf')));
    end;

    [Test]
    procedure T31_RdlcWord_SaveAsPdfFile()
    var
        O: OutStream;
    begin
        Start(O);
        Expect('Yes', Format(Report.SaveAsPdf(Report::"HSI RdlcWord", 'hsi-rw.pdf')));
        Expect('pre=PDF;', Log.Take().Replace('Pdf', 'PDF'));
    end;

    [Test]
    procedure T32_TwoRdlc_Used()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(Report.SaveAs(Report::"HSI TwoRdlc", '', ReportFormat::Html, O), 'init;');
    end;

    [Test]
    procedure T33_RdlcExcel_Statement()
    var
        O: OutStream;
    begin
        Start(O);
        Failed(TryStream(Report::"HSI RdlcExcel", O), 'init;');
    end;

    [Test]
    procedure T34_Word_Quit()
    var
        O: OutStream;
    begin
        Clear(TB);
        Start(O);
        Log.SetRaising(false);
        Expect('No', Format(Report.SaveAs(Report::"HSI WordInit", '', ReportFormat::Html, O)));
        Expect('', GetLastErrorText());
        Expect('No', Format(TB.Data.HasValue()));
    end;

    [Test]
    procedure T35_Word_Error_Used()
    var
        O: OutStream;
    begin
        Start(O);
        Log.SetRaising(true);
        Expect('No', Format(Report.SaveAs(Report::"HSI WordInit", '', ReportFormat::Html, O)));
        Log.SetRaising(false);
        Expect('boom', GetLastErrorText());
    end;

    [Test]
    procedure T36_Variable_Quit_Used()
    var
        Rep: Report "HSI Quits";
        O: OutStream;
    begin
        Start(O);
        Expect('No', Format(Rep.SaveAs('', ReportFormat::Html, O)));
        Expect('', GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryInsert(var Ok: Boolean; var O: OutStream)
    begin
        Ok := Report.SaveAs(Report::"HSI Inserts", '', ReportFormat::Html, O);
    end;

    [Test]
    procedure T37_TryFunction_Insert()
    var
        Row: Record "HSI Blob";
        O: OutStream;
        Ok: Boolean;
    begin
        Start(O);
        Row.DeleteAll();
        Commit();
        Expect('Yes', Format(TryInsert(Ok, O)));
        Expect('No', Format(Ok));
        Expect('TryFunctionWrite', GetLastErrorCode());
        Expect('No', Format(Row.Get('INIT')));
    end;

    [TryFunction]
    local procedure TryUse(var Rep: Report "HSI Raises")
    begin
        Rep.UseRequestPage(false);
    end;

    [Test]
    procedure T38_Variable_RaisedAtUse_ThenSave()
    var
        Rep: Report "HSI Raises";
        O: OutStream;
        Ok: Boolean;
    begin
        Start(O);
        Expect('No', Format(TryUse(Rep)));
        ClearLastError();
        asserterror Ok := Rep.SaveAs('', ReportFormat::Html, O);
        Expect('boom', GetLastErrorText());
    end;

    // One operation on the variable, as <result>|<error code>|<OnInitReport runs>.
    local procedure Op(var Rep: Report "HSI Switch"; Kind: Text; var O: OutStream): Text
    var
        Num: Record Integer;
        Res: Text;
    begin
        ClearLastError();
        asserterror
        begin
            case Kind of
                'poke':
                    Res := Rep.Poke();
                'view':
                    begin
                        Num.SetRange(Number, 1);
                        Rep.SetTableView(Num);
                    end;
                'nopage':
                    Rep.UseRequestPage(false);
                'getpage':
                    Res := Format(Rep.UseRequestPage());
                'html':
                    Res := Format(Rep.SaveAs('', ReportFormat::Html, O));
                'htmlstmt':
                    Rep.SaveAs('', ReportFormat::Html, O);
                'xml':
                    Res := Format(Rep.SaveAs('', ReportFormat::Xml, O));
                'run':
                    Rep.Run();
                'xmlstmt':
                    Rep.SaveAs('', ReportFormat::Xml, O);
                'execute':
                    Rep.Execute('');
                'clear':
                    Clear(Rep);
            end;
            Error('ok');
        end;
        exit(Kind + '=' + Res + '|' + GetLastErrorText() + '|' + Log.Take());
    end;

    local procedure Ops(Raising: Boolean; First: Text; Second: Text; Third: Text): Text
    var
        Rep: Report "HSI Switch";
        O: OutStream;
        R: Text;
    begin
        Start(O);
        Log.SetQuitting(false);
        Log.SetRaising(Raising);
        R := Op(Rep, First, O) + ' ';
        Log.SetRaising(false);
        R += Op(Rep, Second, O) + ' ';
        R += Op(Rep, Third, O);
        exit(R);
    end;

    // Raises at the first use, raises again, then succeeds.
    local procedure RaisedThen(Use: Text): Text
    var
        Rep: Report "HSI Switch";
        O: OutStream;
        R: Text;
    begin
        Start(O);
        Log.SetQuitting(false);
        Log.SetRaising(true);
        R := Op(Rep, 'poke', O) + ' ';
        R += Op(Rep, Use, O) + ' ';
        Log.SetRaising(false);
        R += Op(Rep, 'poke', O);
        exit(R);
    end;

    // T39 to T42, T44, T47, T48 and T53 to T59 expect BC's cells of corpus PR 3119, codeunits
    // "H8 Html Globals Tests" (Variable_InitError, Variable_InitErrorThenSucceeds,
    // Variable_TwoSaves) and "H8 Init State Tests" (Rdlc_RaiseThenReturns, Rdlc_RaiseThenQuits).
    // No cell measures the others: they expect main's answer.
    [Test]
    procedure T39_Raised_Procedure()
    begin
        Expect('poke=|boom|i; poke=|boom|i; poke=g1|ok|i;', RaisedThen('poke'));
    end;

    [Test]
    procedure T40_Raised_SetTableView()
    begin
        Expect('poke=|boom|i; view=|boom|i; poke=g1|ok|i;', RaisedThen('view'));
    end;

    [Test]
    procedure T41_Raised_UseRequestPageFalse()
    begin
        Expect('poke=|boom|i; nopage=|boom|i; poke=g1|ok|i;', RaisedThen('nopage'));
    end;

    [Test]
    procedure T42_Raised_HtmlSave()
    begin
        Expect('poke=|boom|i; html=|boom|i; poke=g1|ok|i;', RaisedThen('html'));
    end;

    [Test]
    procedure T43_Raised_GetterKept()
    begin
        Expect('poke=|boom|i; getpage=No|ok| poke=1|ok|', Ops(true, 'poke', 'getpage', 'poke'));
    end;

    [Test]
    procedure T44_Raised_Run()
    begin
        Expect('poke=|boom|i; run=|ok|i; poke=g1|ok|i;', Ops(true, 'poke', 'run', 'poke'));
    end;

    [Test]
    procedure T45_Raised_XmlSaveRuns()
    begin
        // A used Xml save after a raise runs OnInitReport again (cell T45_Raised_XmlSaveRuns, this test run alone on
        // a local BC; the raise-then-save step is cell r_Lu of the round 6 probe).
        Expect('poke=|boom|i; xml=Yes|ok|i; poke=g1|ok|', Ops(true, 'poke', 'xml', 'poke'));
    end;

    [Test]
    procedure T46_Raised_ClearThenProcedure()
    begin
        Expect('poke=|boom|i; clear=|ok| poke=g1|ok|i;', Ops(true, 'poke', 'clear', 'poke'));
    end;

    [Test]
    procedure T47_Raised_ThenQuit_Procedure()
    var
        Rep: Report "HSI Switch";
        O: OutStream;
        R: Text;
    begin
        Start(O);
        Log.SetQuitting(false);
        Log.SetRaising(true);
        R := Op(Rep, 'poke', O) + ' ';
        Log.SetRaising(false);
        Log.SetQuitting(true);
        R += Op(Rep, 'poke', O);
        Log.SetQuitting(false);
        Expect('poke=|boom|i; poke=1|ok|i;', R);
    end;

    // A raised OnInitReport, then a rerun that quits, then one more use.
    local procedure QuitRerunThen(Use: Text): Text
    var
        Rep: Report "HSI Switch";
        O: OutStream;
        R: Text;
    begin
        Start(O);
        Log.SetQuitting(false);
        Log.SetRaising(true);
        R := Op(Rep, 'poke', O) + ' ';
        Log.SetRaising(false);
        Log.SetQuitting(true);
        R += Op(Rep, 'poke', O) + ' ';
        R += Op(Rep, Use, O) + ' ';
        Log.SetQuitting(false);
        R += Op(Rep, 'poke', O);
        exit(R);
    end;

    [Test]
    procedure T53_QuitRerun_ThenHtml()
    begin
        Expect('poke=|boom|i; poke=1|ok|i; html=No|ok| poke=2|ok|', QuitRerunThen('html'));
    end;

    [Test]
    procedure T54_QuitRerun_ThenXmlStatement()
    begin
        Expect('poke=|boom|i; poke=1|ok|i; xmlstmt=|ok| poke=2|ok|', QuitRerunThen('xmlstmt'));
    end;

    [Test]
    procedure T55_QuitRerun_ThenExecute()
    begin
        Expect('poke=|boom|i; poke=1|ok|i; execute=|ok| poke=2|ok|', QuitRerunThen('execute'));
    end;

    [Test]
    procedure T56_QuitRerun_ThenRun()
    begin
        Expect('poke=|boom|i; poke=1|ok|i; run=|ok| poke=g1|ok|i;', QuitRerunThen('run'));
    end;

    [Test]
    procedure T60_Quit_XmlStatement()
    var
        Rep: Report "HSI Switch";
        O: OutStream;
    begin
        Start(O);
        Log.SetRaising(false);
        Log.SetQuitting(true);
        Expect('xmlstmt=|ok|i;', Op(Rep, 'xmlstmt', O));
        Log.SetQuitting(false);
    end;

    [Test]
    procedure T57_Raised_Run()
    begin
        Expect('poke=|boom|i; run=|boom|i; poke=g1|ok|i;', RaisedThen('run'));
    end;

    [Test]
    procedure T58_Raised_Execute()
    begin
        Expect('poke=|boom|i; execute=|boom|i; poke=g1|ok|i;', RaisedThen('execute'));
    end;

    [Test]
    procedure T59_Raised_XmlStatement()
    begin
        Expect('poke=|boom|i; xmlstmt=|boom|i; poke=g1|ok|i;', RaisedThen('xmlstmt'));
    end;

    [Test]
    procedure T48_TwoHtmlSaves()
    begin
        Expect(
            'html=No|ok|i; htmlstmt=|The object has been run. Use the function CLEAR(Report).| poke=g1|ok|',
            Ops(false, 'html', 'htmlstmt', 'poke'));
    end;

    [Test]
    procedure T49_HtmlSave_Xml()
    begin
        // Main refuses the second save here. The value is not compared, only the change from main.
        Expect('', Ops(false, 'html', 'xml', 'poke'));
    end;

    [Test]
    procedure T50_HtmlSave_Clear_HtmlSave()
    var
        Rep: Report "HSI Switch";
        O: OutStream;
    begin
        Start(O);
        Log.SetQuitting(false);
        Log.SetRaising(false);
        Expect(
            'html=No|ok|i; clear=|ok| html=No|ok|i;',
            Op(Rep, 'html', O) + ' ' + Op(Rep, 'clear', O) + ' ' + Op(Rep, 'html', O));
    end;

    [Test]
    procedure T51_HtmlSave_Run_HtmlSave()
    begin
        // Main's `run=|ok|` was a false pass: `H!R` in corpus-pr3119:"H8 Init State Tests"/Table_Rdlc_Returned.
        Expect(
            'html=No|ok|i; run=|The object has been run. Use the function CLEAR(Report).| html=No|ok|i;',
            Ops(false, 'html', 'run', 'html'));
    end;

    // No cell has a report without OnInitReport: main's answer stays, and the pass is not flagged.
    [Test]
    procedure T61_NoInit_HtmlSave_Run()
    var
        Rep: Report "HSI NoInit";
        O: OutStream;
    begin
        Start(O);
        Expect('No', Format(Rep.SaveAs('', ReportFormat::Html, O)));
        Rep.Run();
    end;

    [Test]
    procedure T62_NoInit_HtmlSave_Execute()
    var
        Rep: Report "HSI NoInit";
        O: OutStream;
    begin
        Start(O);
        Expect('No', Format(Rep.SaveAs('', ReportFormat::Html, O)));
        Rep.Execute('');
    end;

    [Test]
    procedure T52_Raised_ProcessingOnly_Kept()
    var
        Rep: Report "HSI Switch ProcOnly";
        R: Text;
    begin
        Log.Take();
        Log.SetRaising(true);
        ClearLastError();
        asserterror R := Rep.Poke();
        Log.SetRaising(false);
        Expect('boom|1|i;', GetLastErrorText() + '|' + Rep.Poke() + '|' + Log.Take());
    end;

    // No cell has a report without a layout that declares its request page: main's answer stays.
    [Test]
    procedure T63_NoLayout_NoRequestPage_TwoHtmlSaves()
    var
        Rep: Report "HSI NoLayout NoPage";
        O: OutStream;
    begin
        Start(O);
        Expect('NoNo', Format(Rep.SaveAs('', ReportFormat::Html, O)) + Format(Rep.SaveAs('', ReportFormat::Html, O)));
    end;

    [Test]
    procedure T64_NoLayout_DeclaredPage_TwoHtmlSaves()
    var
        Rep: Report "HSI NoLayout Page";
        O: OutStream;
    begin
        Start(O);
        Expect('NoNo', Format(Rep.SaveAs('', ReportFormat::Html, O)) + Format(Rep.SaveAs('', ReportFormat::Html, O)));
    end;
}

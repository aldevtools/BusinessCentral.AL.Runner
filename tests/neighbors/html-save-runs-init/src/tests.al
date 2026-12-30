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
}

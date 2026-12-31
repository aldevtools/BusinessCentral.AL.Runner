// Starts that set a language in OnInitReport outside a run of a variable with a Language, and a refused Print of a
// variable. Each keeps main's answer and can leave CurrReport.Language set, which refuses every later test of its
// codeunit. So each has a codeunit of its own.
codeunit 50190 "L1 Caller After Init"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CallerAfterInitLanguage()
    var
        Rpt: Report "N1 Init";
    begin
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Error('R|%1', Format(true));
    end;
}

codeunit 50191 "L2 Print Init"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PrintInit1031()
    var
        Log: Codeunit "N2 Log";
    begin
        Log.Reset(0, 1031, 0);
        Report.Print(Report::"N2 Proc", '');
        Log.Add('after');
        Error('R|%1', Log.Get());
    end;
}

codeunit 50192 "L3 Print Variable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PrintVariable1031()
    var
        Log: Codeunit "N2 Log";
        Rpt: Report "N2 Proc";
    begin
        Log.Reset(0, 0, 0);
        Rpt.Language := 1031;
        Rpt.Print('');
        Log.Add('after');
        Error('R|%1', Log.Get());
    end;
}

codeunit 50193 "L4 Request Page Init"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPageInit1031()
    var
        Log: Codeunit "N2 Log";
    begin
        Log.Reset(0, 1031, 0);
        Report.Run(Report::"N2 Req", true);
        Log.Add('after');
        Error('R|%1', Log.Get());
    end;

    [RequestPageHandler]
    procedure RequestOk(var Request: TestRequestPage "N2 Req")
    begin
        Request.OK().Invoke();
    end;
}

codeunit 50194 "L5 Execute Init"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Init1036()
    var
        Log: Codeunit "N2 Log";
    begin
        Log.Reset(0, 1036, 0);
        Report.Execute(Report::"N2 Proc", '');
        Log.Add('after');
        Error('R|%1', Log.Get());
    end;
}

codeunit 50200 "L6 Pdf 1033"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Pdf_S1033_I1031()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 0, 1, 1031, 5);
    end;
}

codeunit 50201 "L7 Word 1033"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Word_S1033_I1031()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 0, 1, 1031, 6);
    end;
}

codeunit 50202 "L8 Excel 1033"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Excel_S1033_I1031()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 0, 1, 1031, 7);
    end;
}

codeunit 50203 "L9 WordHtml 1033"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WordHtml_S1033_I1031()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 0, 1, 1031, 8);
    end;
}

codeunit 50204 "L10 WordWord 1033"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WordWord_S1033_I1031()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 0, 1, 1031, 9);
    end;
}

codeunit 50205 "L11 Xml 1033"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Xml_S1033_I1031()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 0, 1, 1031, 4);
    end;
}

codeunit 50206 "L12 Xml 1031"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Xml_S1031_I1033()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1031, 0, 1, 1033, 4);
    end;
}

codeunit 50207 "L13 Pdf 1031"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Pdf_S1031_I1033()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1031, 0, 1, 1033, 5);
    end;
}

codeunit 50208 "L14 Word 1031"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Word_S1031_I1033()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1031, 0, 1, 1033, 6);
    end;
}

codeunit 50209 "L15 Excel 1031"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Excel_S1031_I1033()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1031, 0, 1, 1033, 7);
    end;
}

codeunit 50210 "L16 WordHtml 1031"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WordHtml_S1031_I1033()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1031, 0, 1, 1033, 8);
    end;
}

codeunit 50211 "L17 WordWord 1031"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WordWord_S1031_I1033()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1031, 0, 1, 1033, 9);
    end;
}

codeunit 50212 "L18 VarXml 1031"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure VarXml_S1033_V1031_I1031()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 1031, 1, 1031, 1);
    end;
}

codeunit 50213 "L19 VarXml 1033"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure VarXml_S1033_V1031_I1033()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 1031, 1, 1033, 1);
    end;
}

codeunit 50214 "L20 VarXml 2057"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure VarXml_S1033_V1031_I2057()
    var
        Start: Codeunit "M1 Start";
    begin
        Start.Go(1033, 1031, 1, 2057, 1);
    end;
}

// The two below serve as on main. Each has its own codeunit so that no earlier refusal marks main's result.
codeunit 50215 "L21 Request Page Trigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPage1031()
    var
        Log: Codeunit "N2 Log";
    begin
        Log.Reset(1031, 0, 0);
        Report.Run(Report::"N2 Req", true);
        Log.Add('after');
        Error('R|%1', Log.Get());
    end;

    [RequestPageHandler]
    procedure RequestOk(var Request: TestRequestPage "N2 Req")
    begin
        Request.OK().Invoke();
    end;
}

codeunit 50216 "L22 Region SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure VariableRegionSaveAs1031()
    var
        TempRow: Record "N1 Blob";
        Log: Codeunit "N2 Log";
        Rpt: Report "N2 Data";
        OutStr: OutStream;
    begin
        Log.Reset(1031, 0, 0);
        TempRow.Data.CreateOutStream(OutStr);
        Rpt.FormatRegion := 'de-DE';
        Rpt.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('after');
        Error('R|%1', Log.Get());
    end;
}

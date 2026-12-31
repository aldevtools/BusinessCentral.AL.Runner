// Starts and states beside the first fix: Report.Print, the request page, a nested run, a FormatRegion in force,
// column code, an OnInitReport language and a later assignment in a run of a variable.
codeunit 50120 "N2 Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        TriggerLanguage: Integer;
        InitLanguage: Integer;
        LaterLanguage: Integer;

    procedure Reset(NewTrigger: Integer; NewInit: Integer; NewLater: Integer)
    begin
        Entries := '';
        TriggerLanguage := NewTrigger;
        InitLanguage := NewInit;
        LaterLanguage := NewLater;
    end;

    procedure InTrigger(): Integer
    begin
        exit(TriggerLanguage);
    end;

    procedure InInit(): Integer
    begin
        exit(InitLanguage);
    end;

    procedure Later(): Integer
    begin
        exit(LaterLanguage);
    end;

    procedure Add(Tag: Text)
    var
        D: Date;
        N: Decimal;
    begin
        D := DMY2Date(25, 3, 2026);
        N := 1234.5;
        Entries += Tag + '=' + Format(D) + ';' + Format(D, 0, 4) + ';' + Format(true) + ';' + Format(N) + '|';
    end;

    procedure Get(): Text
    begin
        exit(Entries);
    end;
}

report 50121 "N2 Proc"
{
    UsageCategory = None;
    UseRequestPage = false;
    UseSystemPrinter = true;
    ProcessingOnly = true;

    trigger OnInitReport()
    begin
        if Log.InInit() <> 0 then
            CurrReport.Language := Log.InInit();
    end;

    trigger OnPreReport()
    begin
        if Log.InTrigger() <> 0 then
            CurrReport.Language := Log.InTrigger();
        Log.Add('pre');
    end;

    trigger OnPostReport()
    begin
        if Log.Later() <> 0 then
            CurrReport.Language := Log.Later();
        Log.Add('post');
    end;

    var
        Log: Codeunit "N2 Log";
}

report 50122 "N2 Req"
{
    UsageCategory = None;
    ProcessingOnly = true;

    requestpage
    {
    }

    trigger OnInitReport()
    begin
        if Log.InInit() <> 0 then
            CurrReport.Language := Log.InInit();
    end;

    trigger OnPreReport()
    begin
        if Log.InTrigger() <> 0 then
            CurrReport.Language := Log.InTrigger();
        Log.Add('pre');
    end;

    var
        Log: Codeunit "N2 Log";
}

report 50123 "N2 Region"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
    FormatRegion = 'de-DE';

    trigger OnPreReport()
    begin
        if Log.InTrigger() <> 0 then
            CurrReport.Language := Log.InTrigger();
        Log.Add('pre');
    end;

    var
        Log: Codeunit "N2 Log";
}

report 50124 "N2 Data"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './M1Rdlc.rdlc';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(Number; Number) { }
        }
    }

    trigger OnPreReport()
    begin
        if Log.InTrigger() <> 0 then
            CurrReport.Language := Log.InTrigger();
        Log.Add('pre');
    end;

    var
        Log: Codeunit "N2 Log";
}

report 50125 "N2 Expr"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './M1Rdlc.rdlc';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(TextC; 'x') { }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('pre');
    end;

    var
        Log: Codeunit "N2 Log";
}

report 50126 "N2 Outer"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        Inner: Report "N2 Proc";
    begin
        if Log.Later() = 0 then
            Report.Execute(Report::"N2 Proc", '')
        else begin
            Inner.Language := 1031;
            Inner.Execute('');
        end;
        Log.Add('outer');
    end;

    var
        Log: Codeunit "N2 Log";
}

codeunit 50127 "N2 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N2 Log";

    local procedure Done()
    begin
        Log.Add('after');
        Error('R|%1', Log.Get());
    end;

    local procedure Print(InTrig: Integer; Init: Integer)
    begin
        Log.Reset(InTrig, Init, 0);
        Report.Print(Report::"N2 Proc", '');
        Done();
    end;

    [Test]
    procedure Print1031()
    begin
        Print(1031, 0);
    end;

    [Test]
    procedure Print2057()
    begin
        Print(2057, 0);
    end;

    [Test]
    procedure Print3079()
    begin
        Print(3079, 0);
    end;

    [Test]
    procedure PrintInit1031()
    begin
        Print(0, 1031);
    end;

    [Test]
    procedure PrintVariable1031()
    var
        Rpt: Report "N2 Proc";
    begin
        Log.Reset(0, 0, 0);
        Rpt.Language := 1031;
        Rpt.Print('');
        Done();
    end;

    local procedure Page(InTrig: Integer; Init: Integer)
    begin
        Log.Reset(InTrig, Init, 0);
        Report.Run(Report::"N2 Req", true);
        Done();
    end;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPage1031()
    begin
        Page(1031, 0);
    end;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPage2057()
    begin
        Page(2057, 0);
    end;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPage3079()
    begin
        Page(3079, 0);
    end;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPageInit1031()
    begin
        Page(0, 1031);
    end;

    [Test]
    [HandlerFunctions('RequestOk')]
    procedure RequestPageVariable1031()
    var
        Rpt: Report "N2 Req";
    begin
        Log.Reset(0, 0, 0);
        Rpt.Language := 1031;
        Rpt.UseRequestPage(true);
        Rpt.Run();
        Done();
    end;

    [Test]
    procedure NestedExecute1031()
    var
        Outer: Report "N2 Outer";
    begin
        Log.Reset(1031, 0, 0);
        Outer.Execute('');
        Done();
    end;

    [Test]
    procedure NestedVariable1031()
    var
        Outer: Report "N2 Outer";
    begin
        Log.Reset(0, 0, 1);
        Outer.Execute('');
        Done();
    end;

    [Test]
    procedure RegionPropertyExecute3079()
    begin
        Log.Reset(3079, 0, 0);
        Report.Execute(Report::"N2 Region", '');
        Done();
    end;

    [Test]
    procedure RegionPropertyRun2057()
    begin
        Log.Reset(2057, 0, 0);
        Report.Run(Report::"N2 Region", false);
        Done();
    end;

    [Test]
    procedure VariableRegionSaveAs1031()
    var
        TempRow: Record "N1 Blob";
        Rpt: Report "N2 Data";
        OutStr: OutStream;
    begin
        Log.Reset(1031, 0, 0);
        TempRow.Data.CreateOutStream(OutStr);
        Rpt.FormatRegion := 'de-DE';
        Rpt.SaveAs('', ReportFormat::Xml, OutStr);
        Done();
    end;

    [Test]
    procedure VariableInit1036()
    var
        Rpt: Report "N2 Proc";
    begin
        Log.Reset(0, 1036, 0);
        Rpt.Language := 1031;
        Rpt.Execute('');
        Done();
    end;

    [Test]
    procedure VariableInit2067()
    var
        Rpt: Report "N2 Proc";
    begin
        Log.Reset(0, 2067, 0);
        Rpt.Language := 1031;
        Rpt.Execute('');
        Done();
    end;

    [Test]
    procedure Init1036()
    begin
        Log.Reset(0, 1036, 0);
        Report.Execute(Report::"N2 Proc", '');
        Done();
    end;

    [Test]
    procedure VariableLaterAssignment()
    var
        Rpt: Report "N2 Proc";
    begin
        Log.Reset(2057, 0, 1033);
        Rpt.Language := 1031;
        Rpt.Execute('');
        Done();
    end;

    [Test]
    procedure VariableColumnExpression()
    var
        Rpt: Report "N2 Expr";
    begin
        Log.Reset(0, 0, 0);
        Rpt.Language := 1031;
        Rpt.Execute('');
        Done();
    end;

    [RequestPageHandler]
    procedure RequestOk(var Request: TestRequestPage "N2 Req")
    begin
        Request.OK().Invoke();
    end;
}

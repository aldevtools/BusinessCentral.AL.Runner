// Shapes next to the ones corpus PR 2970 measures. Each test ends with the log as its error text, so the table shows it.
codeunit 50370 "TFN Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Mode: Integer;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure SetMode(NewMode: Integer)
    begin
        Mode := NewMode;
        Entries := '';
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;

    procedure All(): Text
    begin
        exit(Entries);
    end;
}

table 50371 "TFN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

report 50372 "TFN Inner"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('inner=' + Format(CurrReport.TargetFormat()));
    end;

    var
        Log: Codeunit "TFN Log";
}

report 50373 "TFN Outer"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }

            trigger OnPreDataItem()
            begin
                if Log.GetMode() = 3 then
                    Log.Add('predataitem=' + Format(CurrReport.TargetFormat()));
            end;

            trigger OnAfterGetRecord()
            var
                Row: Record "TFN Row" temporary;
                OutStr: OutStream;
            begin
                case Log.GetMode() of
                    1:
                        Report.Run(Report::"TFN Init");
                    2:
                        begin
                            Row.Data.CreateOutStream(OutStr);
                            Report.SaveAs(Report::"TFN Inner", '', ReportFormat::Xml, OutStr);
                        end;
                end;
                Log.Add('after=' + Format(CurrReport.TargetFormat()));
            end;
        }
    }

    trigger OnPreReport()
    begin
        if Log.GetMode() = 4 then
            FromProcedure();
    end;

    local procedure FromProcedure()
    begin
        Log.Add('procedure=' + Format(CurrReport.TargetFormat()));
    end;

    var
        Log: Codeunit "TFN Log";
}

// Processing only, so that Run needs no layout. OnInitReport is read only in the test of its name (mode 5).
report 50374 "TFN Init"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnInitReport()
    begin
        if Log.GetMode() = 5 then
            Log.Add('init=' + Format(CurrReport.TargetFormat()));
    end;

    trigger OnPreReport()
    begin
        Log.Add('run=' + Format(CurrReport.TargetFormat()));
    end;

    var
        Log: Codeunit "TFN Log";
}

report 50375 "TFN Item Base"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }
}

reportextension 50376 "TFN Item Ext" extends "TFN Item Base"
{
    dataset
    {
        add(Numbers)
        {
            column(Twice; Numbers.Number * 2) { }
        }
        modify(Numbers)
        {
            trigger OnAfterAfterGetRecord()
            begin
                Trace.Add('modify=' + Format(CurrReport.TargetFormat()));
            end;
        }
    }

    var
        Trace: Codeunit "TFN Log";
}

report 50377 "TFN Page"
{
    ProcessingOnly = true;

    requestpage
    {
        layout { }
    }

    trigger OnPreReport()
    begin
        Log.Add('page=' + Format(CurrReport.TargetFormat()));
    end;

    var
        Log: Codeunit "TFN Log";
}

report 50380 "TFN Base Proc"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    procedure FromBase(): Text
    begin
        exit(Format(CurrReport.TargetFormat()));
    end;
}

// Each trigger reads through the report's own procedure, one trigger per test (modes 6 to 9).
reportextension 50381 "TFN Base Proc Ext" extends "TFN Base Proc"
{
    dataset
    {
        modify(Numbers)
        {
            trigger OnAfterAfterGetRecord()
            begin
                if Trace.GetMode() = 9 then
                    Trace.Add('modify=' + FromBase());
            end;
        }
    }

    trigger OnPreReport()
    begin
        if Trace.GetMode() = 6 then
            Trace.Add('ext.pre=' + FromBase());
    end;

    trigger OnPreRendering(var RenderingPayload: JsonObject)
    begin
        if Trace.GetMode() = 7 then
            Trace.Add('ext.render=' + FromBase());
    end;

    trigger OnPostReport()
    begin
        if Trace.GetMode() = 8 then
            Trace.Add('ext.post=' + FromBase());
    end;

    var
        Trace: Codeunit "TFN Log";
}

codeunit 50378 "TFN Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "TFN Log";

    local procedure SaveBaseProc(Mode: Integer)
    var
        Row: Record "TFN Row" temporary;
        OutStr: OutStream;
    begin
        Log.SetMode(Mode);
        Row.Data.CreateOutStream(OutStr);
        Report.SaveAs(Report::"TFN Base Proc", '', ReportFormat::Xml, OutStr);
        Error(Log.All());
    end;

    [Test]
    procedure BaseProcedureFromExtensionOnPreReport()
    begin
        SaveBaseProc(6);
    end;

    [Test]
    procedure BaseProcedureFromExtensionOnPreRendering()
    begin
        SaveBaseProc(7);
    end;

    [Test]
    procedure BaseProcedureFromExtensionOnPostReport()
    begin
        SaveBaseProc(8);
    end;

    local procedure SaveOuter(Mode: Integer)
    var
        Row: Record "TFN Row" temporary;
        OutStr: OutStream;
    begin
        Log.SetMode(Mode);
        Row.Data.CreateOutStream(OutStr);
        Report.SaveAs(Report::"TFN Outer", '', ReportFormat::Xml, OutStr);
        Error(Log.All());
    end;

    [Test]
    procedure RunInsideSaveAs()
    begin
        SaveOuter(1);
    end;

    [Test]
    procedure SaveAsInsideSaveAs()
    begin
        SaveOuter(2);
    end;

    [Test]
    procedure OnPreDataItem()
    begin
        SaveOuter(3);
    end;

    [Test]
    procedure ProcedureFromOnPreReport()
    begin
        SaveOuter(4);
    end;

    [Test]
    procedure VariableSaveAsXml()
    var
        Inner: Report "TFN Inner";
        Row: Record "TFN Row" temporary;
        OutStr: OutStream;
    begin
        Log.SetMode(0);
        Row.Data.CreateOutStream(OutStr);
        Inner.SaveAs('', ReportFormat::Xml, OutStr);
        Error(Log.All());
    end;

    [Test]
    procedure OnInitReport()
    begin
        Log.SetMode(5);
        Report.Run(Report::"TFN Init");
        Error(Log.All());
    end;

    [Test]
    procedure ExtensionModifyTrigger()
    var
        Row: Record "TFN Row" temporary;
        OutStr: OutStream;
    begin
        Log.SetMode(0);
        Row.Data.CreateOutStream(OutStr);
        Report.SaveAs(Report::"TFN Item Base", '', ReportFormat::Xml, OutStr);
        Error(Log.All());
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure RunWithRequestPage()
    begin
        Log.SetMode(0);
        Report.RunModal(Report::"TFN Page");
        Error(Log.All());
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "TFN Page")
    begin
        RequestPage.OK().Invoke();
    end;

    // Last: it stays refused, and every test after a refused one is flagged for that.
    [Test]
    procedure BaseProcedureFromExtensionModifyTrigger()
    begin
        SaveBaseProc(9);
    end;
}

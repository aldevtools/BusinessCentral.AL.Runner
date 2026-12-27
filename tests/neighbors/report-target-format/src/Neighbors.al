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
                        Report.Run(Report::"TFN Inner");
                    2:
                        begin
                            Row.Data.CreateOutStream(OutStr);
                            Report.SaveAs(Report::"TFN Inner", '', ReportFormat::Word, OutStr);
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

report 50374 "TFN Init"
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

    trigger OnInitReport()
    begin
        Log.Add('init=' + Format(CurrReport.TargetFormat()));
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
    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }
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

codeunit 50378 "TFN Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "TFN Log";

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
    procedure VariableSaveAsPdfNoLayout()
    var
        Inner: Report "TFN Inner";
        Row: Record "TFN Row" temporary;
        OutStr: OutStream;
    begin
        Log.SetMode(0);
        Row.Data.CreateOutStream(OutStr);
        Inner.SaveAs('', ReportFormat::Pdf, OutStr);
        Error(Log.All());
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
        Log.SetMode(0);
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
}

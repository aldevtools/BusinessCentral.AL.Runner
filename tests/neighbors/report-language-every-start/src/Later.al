// Later and other starts of a report variable whose Language was set, the new refusals, and the caller after OnInitReport.
table 50110 "N1 Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 50111 "N1 Store"
{
    SingleInstance = true;

    var
        Stored: Report "N1 Run";

    procedure StoreGerman()
    begin
        Stored.Language := 1031;
    end;

    procedure RunStored()
    begin
        Stored.UseRequestPage(false);
        Stored.Run();
    end;
}

report 50112 "N1 Run"
{
    UsageCategory = None;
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
}

report 50113 "N1 Outer"
{
    UsageCategory = None;
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        Store: Codeunit "N1 Store";
    begin
        Store.RunStored();
    end;
}

report 50114 "N1 Init"
{
    UsageCategory = None;
    ProcessingOnly = true;

    trigger OnInitReport()
    begin
        CurrReport.Language := 1031;
    end;
}

report 50115 "N1 Custom"
{
    UsageCategory = None;
    DefaultRenderingLayout = Mine;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(Number; Number) { }
        }
    }
    rendering
    {
        layout(Mine)
        {
            Type = Custom;
            LayoutFile = './x/mine.cl';
            MimeType = 'application/x-cl';
        }
    }
}

codeunit 50116 "N1 Merger"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'CustomDocumentMergerEx', '', false, false)]
    local procedure Merge(ObjectID: Integer; ReportAction: Option SaveAsPdf,SaveAsWord,SaveAsExcel,Preview,Print,SaveAsHtml; ObjectPayload: JsonObject; XmlData: InStream; LayoutData: InStream; var DocumentStream: OutStream; var Success: Boolean)
    begin
        DocumentStream.WriteText('rendered');
        Success := true;
    end;
}

codeunit 50117 "N1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure RunGerman(var Rpt: Report "N1 Run")
    begin
        Rpt.Language := 1031;
        Rpt.UseRequestPage(false);
        Rpt.Run();
    end;

    [Test]
    procedure FirstRun()
    var
        Rpt: Report "N1 Run";
    begin
        RunGerman(Rpt);
        Error('R|ran');
    end;

    [Test]
    procedure SecondRun()
    var
        Rpt: Report "N1 Run";
    begin
        RunGerman(Rpt);
        Rpt.Run();
        Error('R|ran');
    end;

    [Test]
    procedure ExecuteAfterRun()
    var
        Rpt: Report "N1 Run";
    begin
        RunGerman(Rpt);
        Rpt.Execute('');
        Error('R|ran');
    end;

    [Test]
    procedure SaveAfterRun()
    var
        Row: Record "N1 Blob";
        Rpt: Report "N1 Run";
        OutStr: OutStream;
    begin
        RunGerman(Rpt);
        Row.Data.CreateOutStream(OutStr);
        Rpt.SaveAs('', ReportFormat::Xml, OutStr);
        Error('R|saved');
    end;

    [Test]
    procedure RunWithRequestPage()
    var
        Rpt: Report "N1 Run";
    begin
        Rpt.Language := 1031;
        Rpt.UseRequestPage(true);
        Rpt.Run();
        Error('R|ran');
    end;

    [Test]
    procedure RunInsideReport()
    var
        Store: Codeunit "N1 Store";
        Outer: Report "N1 Outer";
    begin
        Store.StoreGerman();
        Outer.UseRequestPage(false);
        Outer.Run();
        Error('R|ran');
    end;

    [Test]
    procedure CallerAfterInitLanguage()
    var
        Rpt: Report "N1 Init";
    begin
        Rpt.UseRequestPage(false);
        Rpt.Run();
        Error('R|%1', Format(true));
    end;

    [Test]
    procedure CustomLayoutPdfInSession1031()
    var
        Row: Record "N1 Blob";
        OutStr: OutStream;
        Previous: Integer;
        Ok: Boolean;
    begin
        Previous := GlobalLanguage();
        GlobalLanguage(1031);
        Row.Data.CreateOutStream(OutStr);
        Ok := Report.SaveAs(Report::"N1 Custom", '', ReportFormat::Pdf, OutStr);
        GlobalLanguage(Previous);
        Error('R|ok=%1', Format(Ok, 0, 9));
    end;
}

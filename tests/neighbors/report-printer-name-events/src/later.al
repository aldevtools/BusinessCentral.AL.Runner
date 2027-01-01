// The events of a run after GetPaperTrayForReport, to subscribers without parameters (corpus-pr3196:"Test PNT Forward").
codeunit 50460 "PL Binder"
{
    EventSubscriberInstance = Manual;

    var
        Strategy: Codeunit "PL Strategy Sub";
        Download: Codeunit "PL Download Sub";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName()
    begin
        BindSubscription(Strategy);
        BindSubscription(Download);
    end;
}

codeunit 50461 "PL Strategy Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'ApplicationReportMergeStrategy', '', false, false)]
    local procedure OnStrategy()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('Strategy');
    end;
}

codeunit 50462 "PL Setup Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure OnSetup()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('Setup');
    end;
}

codeunit 50463 "PL Ready Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure OnReady()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('Ready');
    end;
}

codeunit 50464 "PL Download Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentDownload', '', false, false)]
    local procedure OnDownload()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('Download');
    end;
}

codeunit 50465 "PL Forward Download Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentDownload', '', false, false)]
    local procedure OnDownload()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('fDownload');
    end;
}

codeunit 50466 "PL File Name Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure OnFileName()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('FileName');
    end;
}

codeunit 50467 "PL Forward File Name Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnGetFilename', '', false, false)]
    local procedure OnFileName()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('fFileName');
    end;
}

report 50410 "PL Quit In Row"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }

            trigger OnAfterGetRecord()
            begin
                CurrReport.Quit();
            end;
        }
    }
}

report 50411 "PL Trigger Binder"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }

    var
        Download: Codeunit "PL Download Sub";

    trigger OnPreReport()
    begin
        BindSubscription(Download);
    end;
}

codeunit 50470 "PL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PN Log";

    local procedure Seed(Rows: Integer)
    var
        Row: Record "PN Row";
        Printer: Record "Printer Selection";
    begin
        Row.DeleteAll();
        if Rows > 0 then begin
            Row."No." := 1;
            Row.Insert();
        end;
        Printer.DeleteAll();
        Log.Take();
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure EndedEmpty(ExpectedLog: Text)
    begin
        Same('The report couldn’t be generated, because it was empty. Adjust your filters and try again.', GetLastErrorText());
        Same(ExpectedLog, Log.Take());
    end;

    // Cell ctl_Strategy.
    [Test]
    procedure Strategy_BeforeOnPreReport()
    var
        Strategy: Codeunit "PL Strategy Sub";
    begin
        Seed(1);
        BindSubscription(Strategy);
        Report.Run(Report::"PD Post");
        Same('Strategy;PRE;POST;', Log.Take());
    end;

    // Cell ctl_Download.
    [Test]
    procedure Download_BeforeOnPostReport()
    var
        Download: Codeunit "PL Download Sub";
    begin
        Seed(1);
        BindSubscription(Download);
        Report.Run(Report::"PD Post");
        Same('PRE;Download;POST;', Log.Take());
    end;

    // The order of corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RunRunModal.
    [Test]
    procedure AllFour_InOrder()
    var
        Strategy: Codeunit "PL Strategy Sub";
        Setup: Codeunit "PL Setup Sub";
        Ready: Codeunit "PL Ready Sub";
        Download: Codeunit "PL Download Sub";
    begin
        Seed(1);
        BindSubscription(Download);
        BindSubscription(Ready);
        BindSubscription(Setup);
        BindSubscription(Strategy);
        Report.Run(Report::"PD Post");
        Same('Strategy;Setup;PRE;Ready;Download;POST;', Log.Take());
    end;

    // Cells loF_Strategy and loF_Download.
    [Test]
    procedure BoundDuringTheForward()
    var
        Binder: Codeunit "PL Binder";
    begin
        Seed(1);
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('Strategy;PRE;Download;POST;', Log.Take());
    end;

    // Cell loF_fDownload, bound before the run.
    [Test]
    procedure ForwardDownload()
    var
        Download: Codeunit "PL Forward Download Sub";
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed(1);
        BindSubscription(NameSub);
        BindSubscription(Download);
        Report.Run(Report::"PD Post");
        Same('PRE;fDownload;POST;', Log.Take());
    end;

    // Cell One_run_fN_GF.
    [Test]
    procedure FileName_WithoutARow_Error()
    var
        FileName: Codeunit "PL File Name Sub";
    begin
        Seed(0);
        Commit();
        BindSubscription(FileName);
        asserterror Report.Run(Report::"PD Post");
        EndedEmpty('FileName;PRE;');
    end;

    // Cell One_run_fN_OF.
    [Test]
    procedure ForwardFileName_WithoutARow_Error()
    var
        FileName: Codeunit "PL Forward File Name Sub";
    begin
        Seed(0);
        Commit();
        BindSubscription(FileName);
        asserterror Report.Run(Report::"PD Post");
        EndedEmpty('fFileName;PRE;');
    end;

    // A run without a row raises no document event (the cells of "rows read" with every forward bound).
    [Test]
    procedure Download_WithoutARow_Error()
    var
        Download: Codeunit "PL Download Sub";
    begin
        Seed(0);
        Commit();
        BindSubscription(Download);
        asserterror Report.Run(Report::"PD Post");
        EndedEmpty('PRE;');
    end;
}

// A codeunit of its own: a refused test leaves its manual bindings behind.
codeunit 50471 "PL Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed()
    var
        Row: Record "PN Row";
        Printer: Record "Printer Selection";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Printer.DeleteAll();
    end;

    // No cell tells what BC raises after a Quit.
    [Test]
    procedure QuitBesideADownloadSubscriber_Refused()
    var
        Download: Codeunit "PL Download Sub";
    begin
        Seed();
        BindSubscription(Download);
        Report.Run(Report::"PL Quit In Row");
    end;

    // One listener without a parameter, one with: what BC passes is not measured.
    [Test]
    procedure OneListenerWithAParameter_Refused()
    var
        Download: Codeunit "PL Download Sub";
        WithParameter: Codeunit "PD Download Target";
    begin
        Seed();
        BindSubscription(Download);
        BindSubscription(WithParameter);
        Report.Run(Report::"PD Post");
    end;

    [Test]
    procedure DownloadBoundByATrigger_Refused()
    begin
        Seed();
        Report.Run(Report::"PL Trigger Binder");
    end;

    // The order of GetFilename against the paper tray event is not measured.
    [Test]
    procedure FileNameBesideATraySubscriber_Refused()
    var
        Tray: Codeunit "PN Tray Sub";
        FileName: Codeunit "PL File Name Sub";
    begin
        Seed();
        BindSubscription(Tray);
        BindSubscription(FileName);
        Report.Run(Report::"PD Post");
    end;
}

// Shapes that main runs without a refusal.
codeunit 50472 "PL Main Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure QuitBesideAForwardDownloadSubscriber()
    var
        Row: Record "PN Row";
        Download: Codeunit "PL Forward Download Sub";
        Log: Codeunit "PN Log";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Log.Take();
        BindSubscription(Download);
        Report.Run(Report::"PL Quit In Row");
        if Log.Take() <> '' then
            Error('the document event of a run that quit was raised');
    end;

    [Test]
    procedure QuitBesideAFileNameSubscriber()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Sub";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        BindSubscription(FileName);
        Report.Run(Report::"PL Quit In Row");
    end;
}

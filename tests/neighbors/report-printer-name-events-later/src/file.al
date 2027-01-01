// GetFilename and SetupPrinters per route, request page property and layout (corpus-pr3196:"Test PNT Forward").
codeunit 50473 "PL File Name Args"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure OnFileName(ReportID: Integer; Caption: Text[250]; FileExtension: Text[30]; var FileName: Text; var Success: Boolean)
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add(StrSubstNo('%1,%2,%3,%4,%5', ReportID, Caption, FileExtension, FileName, Success));
        FileName := 'other.pdf';
        Success := true;
    end;
}

codeunit 50474 "PL Payload Reader"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure OnFileName(ObjectPayload: JsonObject)
    var
        Token: JsonToken;
    begin
        if ObjectPayload.Get('intent', Token) then;
    end;
}

codeunit 50475 "PL Printer Adder"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure OnSetup(var Printers: Dictionary of [Text[250], JsonObject])
    var
        Settings: JsonObject;
        Log: Codeunit "PN Log";
    begin
        Log.Add(StrSubstNo('S(%1)', Printers.Count()));
        Settings.Add('version', 1);
        Printers.Add('Neighbor Printer', Settings);
    end;
}

codeunit 50476 "PL Forward File Sub"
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

codeunit 50477 "PL File Binder"
{
    EventSubscriberInstance = Manual;

    var
        Setup: Codeunit "PL Setup Sub";
        FileName: Codeunit "PL File Name Sub";
        Download: Codeunit "PL Download Sub";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnGetFilename', '', false, false)]
    local procedure OnFileName()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('bind');
        BindSubscription(Setup);
        BindSubscription(FileName);
        BindSubscription(Download);
    end;
}

codeunit 50479 "PL Setup Binder"
{
    EventSubscriberInstance = Manual;

    var
        Adder: Codeunit "PL Printer Adder";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('bind');
        BindSubscription(Adder);
    end;
}

// The request page property has its default.
report 50412 "PL Default Page"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('PRE');
    end;

    trigger OnPostReport()
    begin
        Log.Add('POST');
    end;

    var
        Log: Codeunit "PN Log";
}

report 50413 "PL Word"
{
    DefaultLayout = Word;
    WordLayout = 'src/w.docx';

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('PRE');
    end;

    trigger OnPostReport()
    begin
        Log.Add('POST');
    end;

    var
        Log: Codeunit "PN Log";
}

report 50414 "PL Captioned"
{
    Caption = 'A caption of its own';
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
}

codeunit 50478 "PL File Tests"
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
        Commit();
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

    // Cells Only_GF_N_1 and All_N_run_1.
    [Test]
    procedure FileNameBesideATraySubscriber()
    var
        Tray: Codeunit "PN Tray Sub";
        FileName: Codeunit "PL File Name Sub";
    begin
        Seed(1);
        BindSubscription(Tray);
        BindSubscription(FileName);
        Report.Run(Report::"PD Post");
        Same('ftray;FileName;PRE;POST;', Log.Take());
    end;

    // Cell Args_N_run; what the subscriber sets changes nothing (cell Set_File_1).
    [Test]
    procedure FileNameArguments()
    var
        FileName: Codeunit "PL File Name Args";
        Download: Codeunit "PL Download Sub";
    begin
        Seed(1);
        BindSubscription(FileName);
        BindSubscription(Download);
        Report.Run(Report::"PD Post");
        Same(StrSubstNo('%1,PD Post,.pdf,PD Post.pdf,%2;PRE;Download;POST;', Report::"PD Post", false), Log.Take());
    end;

    // Cell All_D_run_1.
    [Test]
    procedure DefaultPage_Run_InOrder()
    var
        Strategy: Codeunit "PL Strategy Sub";
        Setup: Codeunit "PL Setup Sub";
        FileName: Codeunit "PL File Name Sub";
        Ready: Codeunit "PL Ready Sub";
        Download: Codeunit "PL Download Sub";
    begin
        Seed(1);
        BindSubscription(Download);
        BindSubscription(Ready);
        BindSubscription(FileName);
        BindSubscription(Setup);
        BindSubscription(Strategy);
        Report.Run(Report::"PL Default Page", false);
        Same('Strategy;Setup;FileName;PRE;Ready;Download;POST;', Log.Take());
    end;

    // Cell All_D_var_1.
    [Test]
    procedure DefaultPage_Variable_InOrder()
    var
        Setup: Codeunit "PL Setup Sub";
        FileName: Codeunit "PL File Name Sub";
        Ready: Codeunit "PL Ready Sub";
        Post: Report "PL Default Page";
    begin
        Seed(1);
        BindSubscription(Ready);
        BindSubscription(FileName);
        BindSubscription(Setup);
        Post.UseRequestPage(false);
        Post.Run();
        Same('Setup;FileName;PRE;Ready;POST;', Log.Take());
    end;

    // Cell All_D_run_0.
    [Test]
    procedure DefaultPage_WithoutARow_Error()
    var
        FileName: Codeunit "PL File Name Sub";
        Download: Codeunit "PL Download Sub";
    begin
        Seed(0);
        BindSubscription(FileName);
        BindSubscription(Download);
        asserterror Report.Run(Report::"PL Default Page", false);
        EndedEmpty('FileName;PRE;');
    end;

    // Cell Fwd_D_run_1.
    [Test]
    procedure DefaultPage_ForwardFileName()
    var
        FileName: Codeunit "PL Forward File Sub";
        Download: Codeunit "PL Forward Download Sub";
    begin
        Seed(1);
        BindSubscription(FileName);
        BindSubscription(Download);
        Report.Run(Report::"PL Default Page", false);
        Same('fFileName;PRE;fDownload;POST;', Log.Take());
    end;

    // Cell Add_Printer_1.
    [Test]
    procedure AddedPrinter_RunGoesOn()
    var
        Adder: Codeunit "PL Printer Adder";
        Download: Codeunit "PL Download Sub";
    begin
        Seed(1);
        BindSubscription(Adder);
        BindSubscription(Download);
        Report.Run(Report::"PL Default Page", false);
        Same('S(0);PRE;Download;POST;', Log.Take());
    end;

    // Cell ctlW_Setup.
    [Test]
    procedure Word_Run_SetsUpPrinters()
    var
        Setup: Codeunit "PL Setup Sub";
    begin
        Seed(1);
        BindSubscription(Setup);
        Report.Run(Report::"PL Word", false);
        Same('Setup;PRE;POST;', Log.Take());
    end;

    // Cell All_W_exec_1: BC does not raise SetupPrinters in an Execute of a Word layout.
    [Test]
    procedure Word_Execute_SetsUpNoPrinters()
    var
        Setup: Codeunit "PL Setup Sub";
        FileName: Codeunit "PL File Name Sub";
    begin
        Seed(1);
        BindSubscription(Setup);
        BindSubscription(FileName);
        Report.Execute(Report::"PL Word", '');
        Same('FileName;PRE;POST;', Log.Take());
    end;

    // Cell All_W_exec_0.
    [Test]
    procedure Word_Execute_WithoutARow_Error()
    var
        Setup: Codeunit "PL Setup Sub";
    begin
        Seed(0);
        BindSubscription(Setup);
        asserterror Report.Execute(Report::"PL Word", '');
        EndedEmpty('PRE;');
    end;

    // Cell loF_SetupArg_N: called with an empty dictionary.
    [Test]
    procedure SetupTarget_BoundDuringTheForward()
    var
        Binder: Codeunit "PL Setup Binder";
    begin
        Seed(1);
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;S(0);PRE;POST;', Log.Take());
    end;

    // Cell fileOF_pAll: SetupPrinters is over; GetFilename and OnDocumentDownload are not.
    [Test]
    procedure BoundDuringTheFileName()
    var
        Binder: Codeunit "PL File Binder";
    begin
        Seed(1);
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;FileName;PRE;Download;POST;', Log.Take());
    end;

    // GetFilename comes before the data items (cell All_N_run_1), so a Quit in one is later.
    [Test]
    procedure FileNameBeforeAQuit()
    var
        FileName: Codeunit "PL File Name Sub";
    begin
        Seed(1);
        BindSubscription(FileName);
        Report.Run(Report::"PL Quit In Row");
        Same('FileName;', Log.Take());
    end;
}

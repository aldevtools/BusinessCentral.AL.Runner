// A subscriber bound while GetPrinterName or its forward runs, and a run without a row that only forwards hear.
// The object ids decide the order: the binders stand before 50430, the targets after it, "PD High Binder" after those.
codeunit 50420 "PD Binder"
{
    EventSubscriberInstance = Manual;

    var
        Bindings: Codeunit "PD Bindings";

    procedure Use(NewTarget: Text; NewName: Text)
    begin
        Bindings.Use(NewTarget, NewName);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    begin
        Bindings.Bind(PrinterName);
    end;
}

codeunit 50421 "PD Forward Binder"
{
    EventSubscriberInstance = Manual;

    var
        Bindings: Codeunit "PD Bindings";

    procedure Use(NewTarget: Text; NewName: Text)
    begin
        Bindings.Use(NewTarget, NewName);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    begin
        Bindings.Bind(PrinterName);
    end;
}

codeunit 50422 "PD Tray Binder"
{
    EventSubscriberInstance = Manual;

    var
        Bindings: Codeunit "PD Bindings";

    procedure Use(NewTarget: Text; NewName: Text)
    begin
        Bindings.Use(NewTarget, NewName);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPaperTrayForReport', '', false, false)]
    local procedure OnTray()
    var
        NoName: Text[250];
    begin
        Bindings.Bind(NoName);
    end;
}

codeunit 50440 "PD High Binder"
{
    EventSubscriberInstance = Manual;

    var
        Bindings: Codeunit "PD Bindings";

    procedure Use(NewTarget: Text; NewName: Text)
    begin
        Bindings.Use(NewTarget, NewName);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    begin
        Bindings.Bind(PrinterName);
    end;
}

// Holds the targets, so that a binding ends with the binder of the test.
codeunit 50423 "PD Bindings"
{
    var
        NameTarget: Codeunit "PD Name Target";
        ForwardTarget: Codeunit "PD Forward Target";
        TrayTarget: Codeunit "PD Tray Target";
        SetupTarget: Codeunit "PD Setup Target";
        DownloadTarget: Codeunit "PD Download Target";
        MergeTarget: Codeunit "PD Merge Target";
        Target: Text;
        Name: Text;

    procedure Use(NewTarget: Text; NewName: Text)
    begin
        Target := NewTarget;
        Name := NewName;
    end;

    procedure Bind(var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('bind');
        if Name <> '' then
            PrinterName := CopyStr(Name, 1, 250);
        case Target of
            'name':
                BindSubscription(NameTarget);
            'forward':
                BindSubscription(ForwardTarget);
            'tray':
                BindSubscription(TrayTarget);
            'setup':
                BindSubscription(SetupTarget);
            'download':
                BindSubscription(DownloadTarget);
            'merge':
                BindSubscription(MergeTarget);
        end;
    end;
}

codeunit 50431 "PD Name Target"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('name [' + PrinterName + ']');
    end;
}

codeunit 50432 "PD Forward Target"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('forward [' + PrinterName + ']');
    end;
}

codeunit 50433 "PD Tray Target"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPaperTrayForReport', '', false, false)]
    local procedure OnTray()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('tray');
    end;
}

codeunit 50434 "PD Setup Target"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure OnSetup(var Printers: Dictionary of [Text[250], JsonObject])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add(StrSubstNo('S(%1)', Printers.Count()));
    end;
}

codeunit 50435 "PD Download Target"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentDownload', '', false, false)]
    local procedure OnDownload(ObjectId: Integer)
    begin
    end;
}

codeunit 50436 "PD Merge Target"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'ApplicationReportMergeStrategy', '', false, false)]
    local procedure OnMerge(ObjectId: Integer; LayoutCode: Text)
    begin
    end;
}

codeunit 50437 "PD File Name Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnGetFilename', '', false, false)]
    local procedure OnFileName(ReportID: Integer)
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add(StrSubstNo('file %1', ReportID));
    end;
}

report 50403 "PD Post"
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

report 50404 "PD Two Items"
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
        dataitem(Row2; "PN Row")
        {
            column(No2; "No.") { }
        }
    }

    trigger OnPostReport()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('POST');
    end;
}

codeunit 50450 "PD Tests"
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

    // Cell AbP0_GPN.
    [Test]
    procedure NameTarget_BoundDuringTheNameEvent()
    var
        Binder: Codeunit "PD Binder";
    begin
        Seed(1);
        Binder.Use('name', '');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;name [];PRE;POST;', Log.Take());
    end;

    // Cell AbP1_GPN: the target receives the name the binder wrote.
    [Test]
    procedure NameTarget_ReceivesTheWrittenName()
    var
        Binder: Codeunit "PD Binder";
    begin
        Seed(1);
        Binder.Use('name', 'SET');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;name [SET];PRE;POST;', Log.Take());
    end;

    // Cell AwP0_GPN.
    [Test]
    procedure NameTarget_Word()
    var
        Binder: Codeunit "PD Binder";
    begin
        Seed(1);
        Binder.Use('name', '');
        BindSubscription(Binder);
        Report.Run(Report::"PN Word");
        Same('bind;name [];PRE;', Log.Take());
    end;

    // Cell AbP0_GPT.
    [Test]
    procedure TrayTarget_BoundDuringTheNameEvent()
    var
        Binder: Codeunit "PD Binder";
    begin
        Seed(1);
        Binder.Use('tray', '');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;tray;PRE;POST;', Log.Take());
    end;

    // Cell AbF0_GPN: the platform event still runs while its forward does.
    [Test]
    procedure NameTarget_BoundDuringTheForward()
    var
        Binder: Codeunit "PD Forward Binder";
    begin
        Seed(1);
        Binder.Use('name', '');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;name [];PRE;POST;', Log.Take());
    end;

    // Cell AfullF0, the forward.
    [Test]
    procedure ForwardTarget_BoundDuringTheForward()
    var
        Binder: Codeunit "PD Forward Binder";
    begin
        Seed(1);
        Binder.Use('forward', '');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;forward [];PRE;POST;', Log.Take());
    end;

    // Cells AbF0_SP and loF_SetupArg: called with an empty dictionary.
    [Test]
    procedure SetupTarget_BoundDuringTheForward()
    var
        Binder: Codeunit "PD Forward Binder";
    begin
        Seed(1);
        Binder.Use('setup', '');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;S(0);PRE;POST;', Log.Take());
    end;

    local procedure WithoutARow(Route: Text): Text
    var
        Forward: Codeunit "PD Forward Target";
    begin
        Seed(0);
        Commit();
        BindSubscription(Forward);
        case Route of
            'run':
                asserterror Report.Run(Report::"PD Post");
            'runmodal':
                asserterror Report.RunModal(Report::"PD Post");
        end;
        Same('The report couldn’t be generated, because it was empty. Adjust your filters and try again.', GetLastErrorText());
        exit(Log.Take());
    end;

    // Cell Cr_fPN_none_r0_n0.
    [Test]
    procedure ForwardWithoutARow_Run_Error()
    begin
        Same('forward [];PRE;', WithoutARow('run'));
    end;

    // Cell Cm_both_none_r0_n0.
    [Test]
    procedure ForwardWithoutARow_RunModal_Error()
    begin
        Same('forward [];PRE;', WithoutARow('runmodal'));
    end;

    // Cell One_run_fN_OF, with the report id of cell Args_N_run.
    [Test]
    procedure ForwardWithoutARow_FileNameSubscriber_Error()
    var
        Forward: Codeunit "PD Forward Target";
        FileNameSub: Codeunit "PD File Name Sub";
    begin
        Seed(0);
        Commit();
        BindSubscription(Forward);
        BindSubscription(FileNameSub);
        asserterror Report.Run(Report::"PD Post");
        EndedEmpty(StrSubstNo('forward [];file %1;PRE;', Report::"PD Post"));
    end;

    // The next four: corpus-pr3196:"Test PNT Forward", every route of a run without a dataset row.
    [Test]
    procedure ForwardWithoutARow_Execute_Error()
    var
        Forward: Codeunit "PD Forward Target";
    begin
        Seed(0);
        Commit();
        BindSubscription(Forward);
        asserterror Report.Execute(Report::"PD Post", '');
        EndedEmpty('forward [];PRE;');
    end;

    [Test]
    procedure ForwardWithoutARow_Variable_Error()
    var
        Forward: Codeunit "PD Forward Target";
        Post: Report "PD Post";
    begin
        Seed(0);
        Commit();
        BindSubscription(Forward);
        asserterror Post.Run();
        EndedEmpty('forward [];PRE;');
    end;

    [Test]
    procedure ForwardWithoutARow_TwoItems_Error()
    var
        Forward: Codeunit "PD Forward Target";
    begin
        Seed(0);
        Commit();
        BindSubscription(Forward);
        asserterror Report.Run(Report::"PD Two Items");
        EndedEmpty('forward [];');
    end;

    [Test]
    procedure NoSubscriberWithoutARow_Error()
    begin
        Seed(0);
        Commit();
        asserterror Report.Run(Report::"PD Post");
        EndedEmpty('PRE;');
    end;

    local procedure EndedEmpty(ExpectedLog: Text)
    begin
        Same('The report couldn’t be generated, because it was empty. Adjust your filters and try again.', GetLastErrorText());
        Same(ExpectedLog, Log.Take());
    end;

    // Standalone probe cell mbP_TL (codeunit 52262): a target before its binder is not called in that event.
    [Test]
    procedure NameTarget_BeforeItsBinder()
    var
        Binder: Codeunit "PD High Binder";
    begin
        Seed(1);
        Binder.Use('name', '');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;PRE;POST;', Log.Take());
    end;

    // Standalone probe cell mbTP_TH (codeunit 52262): a target behind its binder is called in the same tray event.
    [Test]
    procedure TrayTarget_BoundDuringTheTrayEvent()
    var
        Binder: Codeunit "PD Tray Binder";
    begin
        Seed(1);
        Binder.Use('tray', '');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
        Same('bind;tray;PRE;POST;', Log.Take());
    end;
}

// A codeunit of its own: a refused test leaves its manual bindings behind. Each test binds its own binder first.
codeunit 50451 "PD Refused Tests"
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

    local procedure RunBound(Target: Text)
    var
        Binder: Codeunit "PD Binder";
    begin
        Seed();
        Binder.Use(Target, '');
        BindSubscription(Binder);
        Report.Run(Report::"PD Post");
    end;

    [Test]
    procedure SetupTarget_Refused()
    begin
        RunBound('setup');
    end;

    [Test]
    procedure DownloadTarget_Refused()
    begin
        RunBound('download');
    end;

    [Test]
    procedure MergeTarget_Refused()
    begin
        RunBound('merge');
    end;
}

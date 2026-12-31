table 50400 "RE Row"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

report 50400 "RE Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row")
        {
            column(No; "No.") { }
            trigger OnAfterGetRecord()
            begin
                Log.Add('row');
            end;
        }
    }
    trigger OnPreReport()
    begin
        Log.Add('pre');
        if Log.Is('bind') then
            BindSubscription(Subs);
        if Log.Is('quit') then
            CurrReport.Quit();
    end;

    var
        Log: Codeunit "RE Log";
        Subs: Codeunit "RE Platform Subs";
}

report 50401 "RE Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/w.docx';

    dataset
    {
        dataitem(Row; "RE Row")
        {
            column(No; "No.") { }
        }
    }
}

report 50402 "RE Processing"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "RE Row") { }
    }
}

report 50403 "RE Excel"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Excel;
    ExcelLayout = 'src/x.xlsx';

    dataset
    {
        dataitem(Row; "RE Row")
        {
            column(No; "No.") { }
        }
    }
}

report 50404 "RE With Page"
{
    UsageCategory = None;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row")
        {
            column(No; "No.") { }
        }
    }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Dummy; Dummy) { ApplicationArea = All; }
            }
        }
    }

    var
        Dummy: Boolean;
}

report 50405 "RE With Post"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row")
        {
            column(No; "No.") { }
        }
    }
    trigger OnPostReport()
    begin
        Log.Add('post');
    end;

    var
        Log: Codeunit "RE Log";
}

codeunit 50410 "RE Tests"
{
    Subtype = Test;

    var
        ReportManagement: Codeunit ReportManagement;
        Log: Codeunit "RE Log";

    local procedure Seed(Change: Text)
    var
        Row: Record "RE Row";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Log.Start(Change);
    end;

    local procedure Check(Want: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    // First, so that no earlier test of this codeunit can flag it on a binary that refuses one.
    [Test]
    procedure ProcessingOnlyRunRunModalExecute()
    begin
        Seed('');
        Report.Run(Report::"RE Processing");
        Report.RunModal(Report::"RE Processing");
        Report.Execute(Report::"RE Processing", '');
        Check('');
    end;

    // corpus PR 3144, Forwards_Rdlc_CalledPerRoute; the triggers between them: corpus PR 2136, R9_ERun_X_vs_N
    [Test]
    procedure RdlcRun()
    begin
        Seed('');
        Report.Run(Report::"RE Rdlc");
        Check('PN;TR0/0/0;SP0;pre;row;DLfalse;');
    end;

    [Test]
    procedure RdlcRunModal()
    begin
        Seed('');
        Report.RunModal(Report::"RE Rdlc");
        Check('PN;TR0/0/0;SP0;pre;row;DLfalse;');
    end;

    [Test]
    procedure RdlcExecute()
    begin
        Seed('');
        Report.Execute(Report::"RE Rdlc", '');
        Check('PN;TR0/0/0;SP0;pre;row;DLfalse;');
    end;

    [Test]
    procedure RdlcRunByVariable()
    var
        Rep: Report "RE Rdlc";
    begin
        Seed('');
        Rep.Run();
        Check('PN;TR0/0/0;SP0;pre;row;DLfalse;');
    end;

    [Test]
    procedure WordRun()
    begin
        Seed('');
        Report.Run(Report::"RE Word");
        Check('PN;TR0/0/0;SP0;DLfalse;');
    end;

    [Test]
    procedure WordRunModal()
    begin
        Seed('');
        Report.RunModal(Report::"RE Word");
        Check('PN;TR0/0/0;SP0;DLfalse;');
    end;

    [Test]
    procedure WordExecute()
    begin
        Seed('');
        Report.Execute(Report::"RE Word", '');
        Check('PN;TR0/0/0;DLfalse;');
    end;

    [Test]
    procedure ExcelRunFails()
    begin
        Seed('');
        asserterror Report.Run(Report::"RE Excel");
        if GetLastErrorText() <> 'The current report operation is not supported for Excel Layout reports.' then
            Error('%1', GetLastErrorText());
    end;

    // corpus PR 3144, ForwardChange_PrinterName_Rdlc and _Word
    [Test]
    procedure NameRdlcRun()
    begin
        Seed('name');
        Report.Run(Report::"RE Rdlc");
        Check('PN;SP0;TR0/0/0;pre;row;PRReportfalse;DLfalse;');
    end;

    [Test]
    procedure NameRdlcRunModal()
    begin
        Seed('name');
        Report.RunModal(Report::"RE Rdlc");
        Check('PN;SP0;TR0/0/0;pre;row;PRReportfalse;DLfalse;');
    end;

    [Test]
    procedure NameRdlcExecute()
    begin
        Seed('name');
        Report.Execute(Report::"RE Rdlc", '');
        Check('PN;SP0;TR0/0/0;pre;row;DLfalse;');
    end;

    [Test]
    procedure NameWordRun()
    begin
        Seed('name');
        Report.Run(Report::"RE Word");
        Check('PN;SP0;TR0/0/0;PRReportfalse;DLfalse;');
    end;

    [Test]
    procedure NameWordExecute()
    begin
        Seed('name');
        Report.Execute(Report::"RE Word", '');
        Check('PN;SP0;TR0/0/0;DLfalse;');
    end;

    [Test]
    procedure TrayChangesNothing()
    begin
        Seed('tray');
        Report.Run(Report::"RE Rdlc");
        Check('PN;TR0/0/0;SP0;pre;row;DLfalse;');
    end;

    [Test]
    procedure SuccessReachesThePlatformSubscriber()
    var
        Subs: Codeunit "RE Platform Subs";
    begin
        Seed('success');
        BindSubscription(Subs);
        Report.Run(Report::"RE Rdlc");
        UnbindSubscription(Subs);
        if not Log.Take().Contains('GDLtrue;') then
            Error('no true');
    end;

    [Test]
    procedure PlatformSubscribersSeeTheirEvents()
    var
        Subs: Codeunit "RE Platform Subs";
        Got: Text;
        Part: Text;
    begin
        Seed('name');
        BindSubscription(Subs);
        Report.Run(Report::"RE Rdlc");
        UnbindSubscription(Subs);
        Got := Log.Take();
        foreach Part in 'GPN;,GSP;,GPT;,GPR;,GDLfalse;'.Split(',') do
            if Got.Replace(Part, '') = Got then
                Error('%1 is not in %2', Part, Got);
    end;

    // corpus PR 3144, codeunit 59560: SetupPrinters_Rdlc_PayloadErrors.
    [Test]
    procedure AddedPrinterWithEmptyPayload()
    begin
        Seed('printer');
        asserterror Report.Run(Report::"RE Rdlc");
        MalformedPayload();
    end;

    [Test]
    procedure AddedPrinterWithoutPaperTrays()
    begin
        Seed('printer with payload');
        asserterror Report.Run(Report::"RE Rdlc");
        MalformedPayload();
    end;

    local procedure MalformedPayload()
    var
        PayloadErr: Label 'The provided payload for printer ''<redacted>'' is not formatted correctly. Please update the payload and try again.', Locked = true;
    begin
        if GetLastErrorText() <> PayloadErr then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure AddedPrinterWordExecute()
    begin
        Seed('printer');
        Report.Execute(Report::"RE Word", '');
        Check('PN;TR0/0/0;DLfalse;');
    end;

    // A SaveAs raises none of them.
    [Test]
    procedure SaveAsPdf()
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Seed('');
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RE Rdlc", '', ReportFormat::Pdf, OutStr);
        Check('pre;row;');
    end;

    // Cell B_Rdlc norows.
    [Test]
    procedure NoRow()
    var
        Row: Record "RE Row";
        EmptyErr: Label 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.', Locked = true;
    begin
        Seed('');
        Row.DeleteAll();
        asserterror Report.Run(Report::"RE Rdlc");
        if GetLastErrorText() <> EmptyErr then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure QuitInOnPreReport()
    begin
        Seed('quit');
        Report.Run(Report::"RE Rdlc");
    end;

    [Test]
    procedure BindingInOnPreReport()
    begin
        Seed('bind');
        Report.Run(Report::"RE Rdlc");
    end;

    [Test]
    procedure PrintReadySuccess()
    var
        Subs: Codeunit "RE Print Success Subs";
    begin
        Seed('name');
        BindSubscription(Subs);
        Report.Run(Report::"RE Rdlc");
    end;

    // Not measured: each of these ends in a refusal.
    [Test]
    procedure RefusedDownloadAfterReadySuccess()
    var
        Subs: Codeunit "RE Ready Success Subs";
    begin
        Seed('');
        BindSubscription(Subs);
        Report.Run(Report::"RE Rdlc");
    end;

    [Test]
    procedure RefusedDownloadPayload()
    begin
        Seed('payload');
        Report.Run(Report::"RE Rdlc");
    end;

    [Test]
    procedure DownloadBesideOnPostReport()
    begin
        Seed('');
        Report.Run(Report::"RE With Post");
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure ShownPageClosedWithoutAnAction()
    begin
        Seed('');
        Commit(); // a request page is refused inside a write transaction
        Report.Run(Report::"RE With Page");
    end;

    // The page of a layout report has no OK, and a run after Preview or Print is refused.
    [RequestPageHandler]
    procedure PageOk(var P: TestRequestPage "RE With Page")
    begin
    end;
}

// A main app's subscriber: always active, sets the name only when its own code gave one before.
codeunit 50420 "RE App Printer"
{
    SingleInstance = true;

    var
        Name: Text[250];

    procedure SetName(NewName: Text[250])
    begin
        Name := NewName;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250]; PrinterSelection: Record "Printer Selection")
    begin
        if Name = '' then
            exit;
        PrinterName := Name;
        Name := '';
    end;
}

codeunit 50421 "RE App Tests"
{
    Subtype = Test;

    var
        ReportManagement: Codeunit ReportManagement;
        AppPrinter: Codeunit "RE App Printer";

    local procedure Seed()
    var
        Row: Record "RE Row";
    begin
        Row.DeleteAll();
        Row.Insert();
    end;

    // First, so that no earlier test of this codeunit can flag it on a binary that refuses one.
    [Test]
    [HandlerFunctions('PageOk')]
    procedure NoNameSet_ShownPage()
    begin
        Seed();
        Commit();
        Report.Run(Report::"RE With Page");
    end;

    [Test]
    procedure NoNameSet_AllRoutes()
    begin
        Seed();
        Report.Run(Report::"RE Rdlc");
        Report.RunModal(Report::"RE Rdlc");
        Report.Execute(Report::"RE Rdlc", '');
        Report.Run(Report::"RE Word");
        Report.RunModal(Report::"RE Word");
        Report.Execute(Report::"RE Word", '');
        Report.Run(Report::"RE Processing");
    end;

    [Test]
    procedure NameSet_PrintReadyFollows()
    var
        Log: Codeunit "RE Log";
    begin
        Seed();
        Log.Start('');
        AppPrinter.SetName('PROBE PRINTER');
        Report.Run(Report::"RE Rdlc");
        if not Log.Take().Contains('PRReportfalse;') then
            Error('no print ready');
    end;

    [RequestPageHandler]
    procedure PageOk(var P: TestRequestPage "RE With Page")
    begin
    end;
}

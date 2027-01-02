// A report without a region, by start: on the assumption `dotnet-time-text-in-report-run` (corpus pull request 2908). And code of a
// report with a region outside a started run: on `dotnet-time-text-outside-report-run`.
codeunit 77320 "Nb AmPm Starts Log"
{
    SingleInstance = true;

    var
        Line: Text;
        Places: Text;
        Texts: Text;
        InitLanguage: Boolean;

    // Places with the same texts stand together.
    procedure Add(S: Text)
    var
        Place: Text;
        At: Text;
    begin
        Place := S.Substring(1, S.IndexOf(' 1') - 1);
        At := S.Substring(S.IndexOf(' 1') + 1);
        if (Texts <> '') and (At <> Texts) then
            Line += Places + ' ' + Texts + ';';
        if At = Texts then
            Places += ',' + Place
        else
            Places := Place;
        Texts := At;
    end;

    procedure Take() R: Text
    begin
        if Texts <> '' then
            R := Line + Places + ' ' + Texts;
        Line := '';
        Places := '';
        Texts := '';
        InitLanguage := false;
    end;

    procedure SetLanguageInInit()
    begin
        InitLanguage := true;
    end;

    procedure LanguageInInit(): Boolean
    begin
        exit(InitLanguage);
    end;

    [IntegrationEvent(false, false)]
    procedure InReport()
    begin
    end;
}

codeunit 77321 "Nb AmPm Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Nb AmPm Starts Log", 'InReport', '', false, false)]
    local procedure OnInReport()
    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
    begin
        Log.Add('event ' + F.ThreePm());
    end;
}

report 77322 "Nb AmPm Start"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnPreDataItem()
            begin
                Log.Add('preitem ' + F.ThreePm());
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + F.ThreePm());
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('postitem ' + F.ThreePm());
            end;
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init ' + F.ThreePm());
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre ' + F.ThreePm());
        Log.InReport();
    end;

    trigger OnPostReport()
    begin
        Log.Add('post ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
}

report 77323 "Nb AmPm Start Data"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(No; Number) { }

            trigger OnPreDataItem()
            begin
                Log.Add('preitem ' + F.ThreePm());
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + F.ThreePm());
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('postitem ' + F.ThreePm());
            end;
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init ' + F.ThreePm());
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre ' + F.ThreePm());
        Log.InReport();
    end;

    trigger OnPostReport()
    begin
        Log.Add('post ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
}

report 77324 "Nb AmPm Start Ext"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnPreDataItem()
            begin
                Log.Add('preitem ' + F.ThreePm());
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + F.ThreePm());
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('postitem ' + F.ThreePm());
            end;
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init ' + F.ThreePm());
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre ' + F.ThreePm());
        Log.InReport();
    end;

    trigger OnPostReport()
    begin
        Log.Add('post ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
}

reportextension 77325 "Nb AmPm Start Extension" extends "Nb AmPm Start Ext"
{
    trigger OnPreReport()
    begin
        Log2.Add('ext pre ' + F2.ThreePm());
    end;

    var
        F2: Codeunit "Nb AmPm Facts";
        Log2: Codeunit "Nb AmPm Starts Log";
}

report 77326 "Nb AmPm Start Layout"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/NbAmPm.rdl';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(No; Number) { }

            trigger OnPreDataItem()
            begin
                Log.Add('preitem ' + F.ThreePm());
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + F.ThreePm());
            end;

            trigger OnPostDataItem()
            begin
                Log.Add('postitem ' + F.ThreePm());
            end;
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init ' + F.ThreePm());
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre ' + F.ThreePm());
        Log.InReport();
    end;

    trigger OnPostReport()
    begin
        Log.Add('post ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
}

report 77327 "Nb AmPm Gb Page"
{
    ProcessingOnly = true;
    FormatRegion = 'en-GB';

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rpinit ' + F.ThreePm());
            Log.InReport();
        end;
    }

    procedure Show()
    begin
        Log.Add('show ' + F.ThreePm());
        Log.InReport();
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
}

report 77328 "Nb AmPm Us Page"
{
    ProcessingOnly = true;
    FormatRegion = 'en-US';

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rpinit ' + F.ThreePm());
            Log.InReport();
        end;
    }

    procedure Show()
    begin
        Log.Add('show ' + F.ThreePm());
        Log.InReport();
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
}

// A report with output that reads only in OnPreReport: no merged corpus test reads one, so no clean pass.
report 77331 "Nb AmPm Out Layout"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/NbAmPm.rdl';

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(No; Number) { }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('pre ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
}

// A region or a language that the variable or OnInitReport sets before only the request page runs.
report 77332 "Nb AmPm Paged"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rpinit ' + F.ThreePm());
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rpopen ' + F.ThreePm());
        end;

        trigger OnClosePage()
        begin
            Log.Add('rpclose ' + F.ThreePm());
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init ' + F.ThreePm());
        if Log.LanguageInInit() then
            CurrReport.Language := 1031;
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre ' + F.ThreePm());
    end;

    procedure Show()
    begin
        Log.Add('show ' + F.ThreePm());
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";
}

codeunit 77329 "Nb AmPm Starts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Starts Log";

    [Test]
    procedure NoRegion_Run()
    begin
        Report.Run(Report::"Nb AmPm Start", false);
        F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure NoRegion_Run_Language1031()
    begin
        GlobalLanguage(1031);
        Report.Run(Report::"Nb AmPm Start", false);
        GlobalLanguage(1033);
        F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure NoRegion_RunModal()
    begin
        Report.RunModal(Report::"Nb AmPm Start", false);
        F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure NoRegion_VariableRun()
    var
        R: Report "Nb AmPm Start";
    begin
        R.Run();
        F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure NoRegion_Execute()
    begin
        Report.Execute(Report::"Nb AmPm Start", '');
        F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure NoRegion_Extension()
    begin
        Report.Run(Report::"Nb AmPm Start Ext", false);
        F.Want(Log.Take(), 'init,pre,ext pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure NoRegion_SaveAsXml()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        Tmp.Content.CreateOutStream(Os);
        if Report.SaveAs(Report::"Nb AmPm Start Data", '', ReportFormat::Xml, Os) then;
        F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure NoRegion_VariableSaveAsXml()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
        R: Report "Nb AmPm Start Data";
    begin
        Tmp.Content.CreateOutStream(Os);
        R.SaveAs('', ReportFormat::Xml, Os);
        F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure NoRegion_Subscriber()
    var
        Sub: Codeunit "Nb AmPm Subscriber";
    begin
        BindSubscription(Sub);
        Report.Run(Report::"Nb AmPm Start", false);
        F.Want(Log.Take(), 'init,pre,event,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure Layout_SaveAsXml()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        Tmp.Content.CreateOutStream(Os);
        if Report.SaveAs(Report::"Nb AmPm Start Layout", '', ReportFormat::Xml, Os) then;
        F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure RegionGb_ReportVariable_Procedure()
    var
        R: Report "Nb AmPm Gb Page";
    begin
        R.Show();
        F.Want(Log.Take(), 'rpinit,show 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure RegionGb_SaveAsXmlProcessingOnly()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        Tmp.Content.CreateOutStream(Os);
        if Report.SaveAs(Report::"Nb AmPm Gb Page", '', ReportFormat::Xml, Os) then;
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('HandledGb')]
    procedure RegionGb_ReportHandler_RunRequestPage()
    begin
        if Report.RunRequestPage(Report::"Nb AmPm Gb Page") = '' then;
        F.Want(Log.Take(), 'rpinit,handler 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure RegionUs_ReportVariable_Procedure()
    var
        R: Report "Nb AmPm Us Page";
    begin
        R.Show();
        F.Want(Log.Take(), 'rpinit,show 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure RegionUs_SaveAsXmlProcessingOnly()
    var
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        Tmp.Content.CreateOutStream(Os);
        if Report.SaveAs(Report::"Nb AmPm Us Page", '', ReportFormat::Xml, Os) then;
        F.Want(Log.Take(), 'rpinit 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('HandledUs')]
    procedure RegionUs_ReportHandler_RunRequestPage()
    begin
        if Report.RunRequestPage(Report::"Nb AmPm Us Page") = '' then;
        F.Want(Log.Take(), 'rpinit,handler 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure RegionGb_Subscriber_Procedure()
    var
        Sub: Codeunit "Nb AmPm Subscriber";
        R: Report "Nb AmPm Gb Page";
    begin
        BindSubscription(Sub);
        R.Show();
        F.Want(Log.Take(), 'rpinit,event,show,event 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure RegionGb_Subscriber_SaveAs()
    var
        Sub: Codeunit "Nb AmPm Subscriber";
        Tmp: Record "Nb AmPm Blob" temporary;
        Os: OutStream;
    begin
        BindSubscription(Sub);
        Tmp.Content.CreateOutStream(Os);
        if Report.SaveAs(Report::"Nb AmPm Gb Page", '', ReportFormat::Xml, Os) then;
        F.Want(Log.Take(), 'rpinit,event 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('HandledGb')]
    procedure RegionGb_Subscriber_RunRequestPage()
    var
        Sub: Codeunit "Nb AmPm Subscriber";
    begin
        BindSubscription(Sub);
        if Report.RunRequestPage(Report::"Nb AmPm Gb Page") = '' then;
        F.Want(Log.Take(), 'rpinit,event,handler 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure RegionGb_Procedure_Language1031()
    var
        R: Report "Nb AmPm Gb Page";
    begin
        GlobalLanguage(1031);
        R.Show();
        GlobalLanguage(1033);
        F.Want(Log.Take(), 'rpinit,show 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    procedure Languages_Run()
    var
        Language: Integer;
    begin
        foreach Language in F.Languages() do begin
            GlobalLanguage(Language);
            Report.Run(Report::"Nb AmPm Start", false);
            GlobalLanguage(1033);
            F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
        end;
    end;

    [Test]
    procedure Languages_Execute()
    var
        Language: Integer;
    begin
        foreach Language in F.Languages() do begin
            GlobalLanguage(Language);
            Report.Execute(Report::"Nb AmPm Start", '');
            GlobalLanguage(1033);
            F.Want(Log.Take(), 'init,pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
        end;
    end;

    [Test]
    procedure Languages_Extension()
    var
        Language: Integer;
    begin
        foreach Language in F.Languages() do begin
            GlobalLanguage(Language);
            Report.Run(Report::"Nb AmPm Start Ext", false);
            GlobalLanguage(1033);
            F.Want(Log.Take(), 'init,pre,ext pre,preitem,row,postitem,post 1/15/2023 3:04:05 PM|3:04 PM');
        end;
    end;

    [Test]
    procedure Languages_Procedure()
    var
        R: Report "Nb AmPm Gb Page";
        Language: Integer;
    begin
        foreach Language in F.Languages() do begin
            GlobalLanguage(Language);
            Clear(R);
            R.Show();
            GlobalLanguage(1033);
            F.Want(Log.Take(), 'rpinit,show 1/15/2023 3:04:05 PM|3:04 PM');
        end;
    end;

    [Test]
    [HandlerFunctions('HandledGb')]
    procedure Languages_ReportHandler()
    var
        Language: Integer;
    begin
        foreach Language in F.Languages() do begin
            GlobalLanguage(Language);
            if Report.RunRequestPage(Report::"Nb AmPm Gb Page") = '' then;
            GlobalLanguage(1033);
            F.Want(Log.Take(), 'rpinit,handler 1/15/2023 3:04:05 PM|3:04 PM');
        end;
    end;

    [Test]
    procedure Languages_NoReport()
    var
        Language: Integer;
    begin
        foreach Language in F.Languages() do begin
            GlobalLanguage(Language);
            Log.Add('codeunit ' + F.ThreePm());
            GlobalLanguage(1033);
            F.Want(Log.Take(), 'codeunit 1/15/2023 3:04:05 PM|3:04 PM');
        end;
    end;

    [Test]
    procedure Layout_Run_OnPreReportOnly()
    begin
        Report.Run(Report::"Nb AmPm Out Layout", false);
        F.Want(Log.Take(), 'pre 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('PagePaged')]
    procedure VariableLanguage_RunRequestPage()
    var
        R: Report "Nb AmPm Paged";
    begin
        R.Language := 1031;
        if R.RunRequestPage() = '' then;
        F.Want(Log.Take(), 'init,rpinit,rpopen,page,rpclose 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('HandledPaged')]
    procedure VariableLanguage_ReportHandler()
    var
        R: Report "Nb AmPm Paged";
    begin
        R.Language := 1031;
        if R.RunRequestPage() = '' then;
        F.Want(Log.Take(), 'init,rpinit,handler 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('PagePaged')]
    procedure InitLanguage_RunRequestPage()
    begin
        Log.SetLanguageInInit();
        if Report.RunRequestPage(Report::"Nb AmPm Paged") = '' then;
        F.Want(Log.Take(), 'init,rpinit,rpopen,page,rpclose 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('HandledPaged')]
    procedure InitLanguage_ReportHandler()
    begin
        Log.SetLanguageInInit();
        if Report.RunRequestPage(Report::"Nb AmPm Paged") = '' then;
        F.Want(Log.Take(), 'init,rpinit,handler 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('PagePaged')]
    procedure InitLanguage_RunPageShown()
    begin
        Log.SetLanguageInInit();
        Report.Run(Report::"Nb AmPm Paged");
        F.Want(Log.Take(), 'init,rpinit,rpopen,page,rpclose,pre 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [Test]
    [HandlerFunctions('PagePaged')]
    procedure VariableDe_RunRequestPage()
    var
        R: Report "Nb AmPm Paged";
    begin
        R.FormatRegion := 'de-DE';
        if R.RunRequestPage() = '' then;
        F.Want(Log.Take(), 'init,rpinit 1/15/2023 3:04:05 PM|3:04 PM;rpopen,page,rpclose 15.01.2023 15:04:05|15:04');
    end;

    [Test]
    [HandlerFunctions('HandledPaged')]
    procedure VariableDe_ReportHandler()
    var
        R: Report "Nb AmPm Paged";
    begin
        R.FormatRegion := 'de-DE';
        if R.RunRequestPage() = '' then;
        F.Want(Log.Take(), 'init,rpinit,handler 1/15/2023 3:04:05 PM|3:04 PM');
    end;

    [RequestPageHandler]
    procedure PagePaged(var Page: TestRequestPage "Nb AmPm Paged")
    begin
        Log.Add('page ' + F.ThreePm());
        Page.OK().Invoke();
    end;

    [ReportHandler]
    procedure HandledPaged(var R: Report "Nb AmPm Paged")
    begin
        Log.Add('handler ' + F.ThreePm());
    end;

    [ReportHandler]
    procedure HandledGb(var R: Report "Nb AmPm Gb Page")
    begin
        Log.Add('handler ' + F.ThreePm());
    end;

    [ReportHandler]
    procedure HandledUs(var R: Report "Nb AmPm Us Page")
    begin
        Log.Add('handler ' + F.ThreePm());
    end;
}

// Times whose space is not the culture's stay a clean pass in every trigger; `Format` of a .NET time has the culture's.
report 77330 "Nb AmPm Own Format"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPostReport()
    var
        Dn: DotNet NbDt;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        if Log.Is('own') then
            Log.Add(Dn.ToString('h:mm tt'))
        else
            Log.Add(Show());
    end;

    procedure Show(): Text
    var
        Dn: DotNet NbDt;
        Off: DotNet NbOff;
        Zero: Duration;
    begin
        Dn := Dn.DateTime(2023, 1, 15, 15, 4, 5);
        Off := Off.DateTimeOffset(Dn, Zero);
        exit(F.Spell(Format(Off)));
    end;

    var
        F: Codeunit "Nb AmPm Facts";
        Log: Codeunit "Nb AmPm Log";
}

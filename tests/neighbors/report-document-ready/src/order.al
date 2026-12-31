// The place of the event among the triggers: after the data items, before OnPostReport.
codeunit 50126 "P Order Log"
{
    SingleInstance = true;

    var
        Steps: Text;
        PostMode: Option None,Quit,Fail,OtherFail,Bind;
        LateSub: Codeunit "P Order Sub";

    procedure Reset(NewMode: Option None,Quit,Fail,OtherFail,Bind)
    begin
        Steps := '';
        PostMode := NewMode;
        Clear(LateSub);
    end;

    procedure Add(Step: Text)
    begin
        Steps += Step + ',';
    end;

    procedure Get(): Text
    begin
        exit(Steps);
    end;

    procedure GetMode(): Integer
    begin
        exit(PostMode);
    end;

    procedure BindLate()
    begin
        BindSubscription(LateSub);
    end;
}

codeunit 50127 "P Order Sub"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "P Order Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        Log.Add('Ready');
    end;
}

report 50126 "P Order Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(TextC; 'v') { }
            trigger OnPreDataItem() begin Log.Add('PreItem'); end;
            trigger OnAfterGetRecord() begin Log.Add('Get'); end;
            trigger OnPostDataItem() begin Log.Add('PostItem'); end;
        }
    }

    var
        Log: Codeunit "P Order Log";

    trigger OnInitReport() begin Log.Add('Init'); end;

    trigger OnPreReport() begin Log.Add('PreReport'); end;

    trigger OnPostReport()
    var
        Row2: Record "P Ready Row";
    begin
        Log.Add('PostReport');
        case Log.GetMode() of
            1: CurrReport.Quit();
            2: Error('POSTERR');
            3: Row2.TestField(Id);
            4: Log.BindLate();
        end;
    end;
}

codeunit 50128 "P Order Tests"
{
    Subtype = Test;

    var
        Sub: Codeunit "P Order Sub";
        Log: Codeunit "P Order Log";
        FullOrder: Label 'Init,PreReport,PreItem,Get,PostItem,Ready,PostReport,', Locked = true;

    local procedure Check(Expected: Text)
    begin
        if Log.Get() <> Expected then
            Error('order: %1', Log.Get());
    end;

    local procedure Start(Mode: Integer)
    begin
        Clear(Sub);
        BindSubscription(Sub);
        Log.Reset(Mode);
        ClearLastError();
    end;

    local procedure SaveUsed(AsPdf: Boolean; Mode: Integer; Answer: Boolean)
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        Ok: Boolean;
    begin
        Start(Mode);
        TempBlob.CreateOutStream(O);
        if AsPdf then
            Ok := Report.SaveAs(50126, '', ReportFormat::Pdf, O)
        else
            Ok := Report.SaveAs(50126, '', ReportFormat::Xml, O);
        Check(FullOrder);
        if Ok <> Answer then
            Error('answer %1', Ok);
        if not TempBlob.HasValue() then
            Error('the stream is empty');
    end;

    [Test] procedure O_Xml() begin SaveUsed(false, 0, true); end;
    [Test] procedure O_Pdf() begin SaveUsed(true, 0, true); end;
    [Test] procedure O_Xml_Quit() begin SaveUsed(false, 1, true); end;
    [Test] procedure O_Pdf_Quit() begin SaveUsed(true, 1, true); end;
    [Test] procedure O_Xml_Error() begin SaveUsed(false, 2, false); end;
    [Test] procedure O_Pdf_Error() begin SaveUsed(true, 2, false); end;

    // Not an Error('literal'): the event is over when it is raised; the answer is main's.
    [Test] procedure O_Xml_OtherError() begin SaveUsed(false, 3, false); end;
    [Test] procedure O_Pdf_OtherError() begin SaveUsed(true, 3, false); end;

    [Test]
    procedure O_Run()
    begin
        Start(0);
        Report.Run(50126, false);
        Check(FullOrder);
    end;

    [Test]
    procedure O_RunModal()
    begin
        Start(0);
        Report.RunModal(50126, false);
        Check(FullOrder);
    end;

    [Test]
    procedure O_Run_Error()
    begin
        Start(2);
        asserterror Report.Run(50126, false);
        Check(FullOrder);
        if GetLastErrorText() <> 'POSTERR' then
            Error(GetLastErrorText());
    end;

    // The subscriber is bound in OnPostReport, after the event: it is not called.
    [Test]
    procedure O_Pdf_BoundInPost()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
    begin
        Clear(Sub);
        Log.Reset(4);
        TempBlob.CreateOutStream(O);
        Report.SaveAs(50126, '', ReportFormat::Pdf, O);
        Check('Init,PreReport,PreItem,Get,PostItem,PostReport,');
    end;
}

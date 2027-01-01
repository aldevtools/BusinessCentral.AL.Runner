// Runs whose Caption, file name or record for GetFilename is not measured: the listener with parameters is not called.
report 50415 "PL Backslash Caption"
{
    Caption = 'A.b\c';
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

report 50416 "PL Long Caption"
{
    Caption = 'A123456789B123456789C123456789D123456789E123456789F123456789G123456789H123456789I123456789J123456789K123456789L123456789M123456789N123456789O123456789P123456789Q123456789R123456789S123456789T123456789U123456789V123456789W123456789X123456789Y1234567890';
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

report 50417 "PL Ml Caption"
{
    CaptionML = ENU = 'Ml caption', DEU = 'Ml Titel';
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

report 50418 "PL Ml Own Language"
{
    CaptionML = ENU = 'Ml caption', DEU = 'Ml Titel';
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

    trigger OnInitReport()
    begin
        CurrReport.Language := 1031;
    end;
}

report 50419 "PL Two Items"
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
        dataitem(Again; "PN Row")
        {
        }
    }
}

codeunit 50481 "PL Record Reader"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure OnFileName(ReportRecordRef: RecordRef)
    var
        Log: Codeunit "PN Log";
        Filters: Text;
    begin
        Filters := ReportRecordRef.GetFilters();
        ReportRecordRef.FilterGroup(2);
        Log.Add(StrSubstNo('REC %1,%2,<%3>,<%4>,%5', ReportRecordRef.Number(), ReportRecordRef.Field(1).Value(), Filters, ReportRecordRef.GetFilters(), ReportRecordRef.IsTemporary()));
    end;
}

codeunit 50482 "PL Reader Binder"
{
    EventSubscriberInstance = Manual;

    var
        Reader: Codeunit "PL Record Reader";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnGetFilename', '', false, false)]
    local procedure OnFileName()
    begin
        BindSubscription(Reader);
    end;
}

codeunit 50485 "PL Forward Ready Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure OnReady()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('fReady');
    end;
}

codeunit 50480 "PL Caption Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PN Log";

    local procedure Seed(var Row: Record "PN Row")
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Log.Take();
    end;

    local procedure MustNotBeCalled()
    begin
        if StrPos(Log.Take(), '.pdf') <> 0 then
            Error('the subscriber was called');
    end;

    [Test]
    procedure BackslashAfterTheLastDot_NotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.Run(Report::"PL Backslash Caption");
        MustNotBeCalled();
    end;

    [Test]
    procedure CaptionOver250Characters_Error()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        asserterror Report.Run(Report::"PL Long Caption");
        MustBeTooLong();
        MustNotBeCalled();
    end;

    [Test]
    procedure CaptionOver250Characters_WithoutASubscriber_Error()
    var
        Row: Record "PN Row";
        LongCaption: Report "PL Long Caption";
    begin
        Seed(Row);
        asserterror LongCaption.Run();
        MustBeTooLong();
    end;

    [Test]
    procedure CaptionOver250Characters_WithoutARow_Error()
    var
        Row: Record "PN Row";
    begin
        Row.DeleteAll();
        asserterror Report.Execute(Report::"PL Long Caption", '');
        MustBeTooLong();
    end;

    local procedure MustBeTooLong()
    begin
        if StrPos(GetLastErrorText(), 'The length of the string is 251, but it must be less than or equal to 250 characters. Value: A123456789') <> 1 then
            Error('another error: %1', GetLastErrorText());
    end;

    local procedure Same(Expected: Text; Got: Text)
    begin
        if Got <> Expected then
            Error('<%1> instead of <%2>', Got, Expected);
    end;

    [Test]
    procedure CaptionMlInALanguageItDoesNotHave_Enu()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
        Was: Integer;
    begin
        Seed(Row);
        BindSubscription(FileName);
        Was := GlobalLanguage();
        GlobalLanguage(1036);
        Report.Run(Report::"PL Ml Caption");
        GlobalLanguage(Was);
        MustHave(',Ml caption,.pdf,Ml caption.pdf,');
    end;

    local procedure MustHave(Part: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if StrPos(Got, Part) = 0 then
            Error('no <%1> in <%2>', Part, Got);
    end;

    [Test]
    procedure CaptionMlUnderALanguageTheReportSet_ThatLanguage()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.Run(Report::"PL Ml Own Language");
        MustHave(',Ml Titel,.pdf,Ml Titel.pdf,');
    end;

    [Test]
    procedure RunModalWithARecord_TheRecord()
    var
        Row: Record "PN Row";
        Reader: Codeunit "PL Record Reader";
    begin
        Seed(Row);
        Row.FilterGroup(2);
        Row.SetRange("No.", 1, 5);
        Row.FilterGroup(0);
        Row."No." := 9;
        BindSubscription(Reader);
        Report.RunModal(50403, false, false, Row);
        Same('50400,9,<>,<No.: 1..5>,No;', RecordPart());
    end;

    [Test]
    procedure TemporaryRecord_StaysTemporary()
    var
        Row: Record "PN Row";
        TempRow: Record "PN Row" temporary;
        Reader: Codeunit "PL Record Reader";
    begin
        Seed(Row);
        TempRow."No." := 7;
        TempRow.Insert();
        BindSubscription(Reader);
        Report.Run(50403, false, false, TempRow);
        Same('50400,7,<>,<>,Yes;', RecordPart());
    end;

    [Test]
    procedure ExecuteWithARecordRef_TheRecord()
    var
        Row: Record "PN Row";
        Ref: RecordRef;
        Reader: Codeunit "PL Record Reader";
    begin
        Seed(Row);
        Row.SetRange("No.", 1);
        Row.FindFirst();
        Ref.GetTable(Row);
        BindSubscription(Reader);
        Report.Execute(50403, '', Ref);
        Same('50400,1,<No.: 1>,<>,No;', RecordPart());
    end;

    [Test]
    procedure VariableExecuteWithARecordRef_Refused()
    var
        Row: Record "PN Row";
        Ref: RecordRef;
        FileName: Codeunit "PL File Name Args";
        TwoItems: Report "PL Two Items";
    begin
        Seed(Row);
        Ref.GetTable(Row);
        BindSubscription(FileName);
        TwoItems.Execute('', Ref);
        MustNotBeCalled();
    end;

    // An Execute of a report variable is not measured: it keeps main's answer.
    [Test]
    procedure VariableExecute_ListenerNotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
        TwoItems: Report "PL Two Items";
    begin
        Seed(Row);
        BindSubscription(FileName);
        TwoItems.Execute('');
        MustNotBeCalled();
    end;

    [Test]
    procedure VariableExecuteWithoutARow_NoError()
    var
        Row: Record "PN Row";
        TwoItems: Report "PL Two Items";
    begin
        Seed(Row);
        Row.DeleteAll();
        TwoItems.Execute('');
    end;

    // Main refuses the two runs: no cell has an OnAfterDocumentReady subscriber beside an Execute of a report variable
    // whose report does not declare UseRequestPage = false.
    [Test]
    procedure VariableExecuteBesideAReadySubscriber_Refused()
    var
        Row: Record "PN Row";
        Ready: Codeunit "PL Forward Ready Sub";
        DefaultPage: Report "PL Default Page";
    begin
        Seed(Row);
        BindSubscription(Ready);
        DefaultPage.Execute('');
    end;

    [Test]
    procedure VariableExecuteBesideAReadySubscriber_WithoutARow_Refused()
    var
        Row: Record "PN Row";
        Ready: Codeunit "PL Forward Ready Sub";
        DefaultPage: Report "PL Default Page";
    begin
        Seed(Row);
        Row.DeleteAll();
        BindSubscription(Ready);
        DefaultPage.Execute('');
    end;

    // The entry of "PL Record Reader" without the lines the report itself logs.
    local procedure RecordPart(): Text
    var
        Got: Text;
    begin
        Got := Log.Take();
        if StrPos(Got, 'REC ') = 0 then
            Error('the subscriber was not called: <%1>', Got);
        Got := CopyStr(Got, StrPos(Got, 'REC ') + 4);
        exit(CopyStr(Got, 1, StrPos(Got, ';')));
    end;

    [Test]
    procedure RecordAfterChangeCompanyToOwn_TheRecord()
    var
        Row: Record "PN Row";
        Reader: Codeunit "PL Record Reader";
    begin
        Seed(Row);
        Row.ChangeCompany(CompanyName());
        BindSubscription(Reader);
        Report.Run(50403, false, false, Row);
        Same('50400,1,<>,<>,No;', RecordPart());
    end;

    [Test]
    procedure RecordAfterChangeCompanyToOwn_ReaderBoundDuringTheName_Called()
    var
        Row: Record "PN Row";
        Binder: Codeunit "PL Reader Binder";
    begin
        Seed(Row);
        Row.ChangeCompany(CompanyName());
        BindSubscription(Binder);
        Report.Run(50403, false, false, Row);
        if StrPos(Log.Take(), 'REC') = 0 then
            Error('the reader was not called');
    end;

    [Test]
    procedure RecordOfAReportWithTwoDataItems_TheRecord()
    var
        Row: Record "PN Row";
        Reader: Codeunit "PL Record Reader";
    begin
        Seed(Row);
        BindSubscription(Reader);
        Report.Run(50419, false, false, Row);
        Same('50400,1,<>,<>,No;', RecordPart());
    end;

    [Test]
    procedure RunWithARecord_Called()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.Run(50403, false, false, Row);
        if StrPos(Log.Take(), '.pdf') = 0 then
            Error('the subscriber was not called');
    end;
}

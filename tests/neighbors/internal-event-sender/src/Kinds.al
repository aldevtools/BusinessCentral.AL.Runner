codeunit 53820 "NB Kind Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Document", 'OnKind', '', false, false)]
    local procedure DocumentPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB Worksheet", 'OnKind', '', true, false)]
    local procedure WorksheetPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB ListPlus", 'OnKind', '', false, false)]
    local procedure ListPlusPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB CardPart", 'OnKind', '', false, false)]
    local procedure CardPartPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB StandardDialog", 'OnKind', '', false, false)]
    local procedure StandardDialogPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB NavigatePage", 'OnKind', '', false, false)]
    local procedure NavigatePagePage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB RoleCenter", 'OnKind', '', false, false)]
    local procedure RoleCenterPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB ConfirmationDialog", 'OnKind', '', false, false)]
    local procedure ConfirmationDialogPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB HeadlinePart", 'OnKind', '', false, false)]
    local procedure HeadlinePartPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Report, Report::"NB Processing Report", 'OnKind', '', false, false)]
    local procedure ProcessingReport(var Sender: Report "NB Processing Report"; Txt: Text) begin end;
}

codeunit 53821 "NB Kind Single Sub"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Page, Page::"NB Document", 'OnKind', '', false, false)]
    local procedure DocumentPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Report, Report::"NB Processing Report", 'OnKind', '', false, false)]
    local procedure ProcessingReport(Txt: Text) begin end;
}

codeunit 53822 "NB Kind Manual Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Page, Page::"NB Worksheet", 'OnKind', '', false, false)]
    local procedure WorksheetPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Report, Report::"NB Processing Report", 'OnKind', '', false, false)]
    local procedure ProcessingReport(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB Document", 'OnKind', '', true, true)]
    local procedure DocumentSkip(Txt: Text) begin end;
}

// Shapes no cell measures, or that the object head cannot tell apart.
codeunit 53823 "NB Kind Refused Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB No Page Type", 'OnKind', '', false, false)]
    local procedure NoPageType(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Report, Report::"NB Plain Report", 'OnKind', '', false, false)]
    local procedure PlainReport(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB Document", 'OnKindBusiness', '', false, false)]
    local procedure PageBusiness(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB Document", 'OnKindProtectedBusiness', '', false, false)]
    local procedure PageProtectedBusiness(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Report, Report::"NB Plain Report", 'OnKindBusiness', '', false, false)]
    local procedure PlainReportBusiness(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB ReportPreview", 'OnKind', '', false, false)]
    local procedure ReportPreviewPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB ReportProcessingOnly", 'OnKind', '', false, false)]
    local procedure ReportProcessingOnlyPage(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB XmlPort", 'OnKind', '', false, false)]
    local procedure XmlPortPage(Txt: Text) begin end;
}

codeunit 53824 "NB Kind Manual Single Sub"
{
    EventSubscriberInstance = Manual;
    SingleInstance = true;

    [EventSubscriber(ObjectType::Page, Page::"NB Document", 'OnKind', '', false, false)]
    local procedure DocumentPage(Txt: Text) begin end;
}

codeunit 53825 "NB Kind Tests"
{
    Subtype = Test;

    [Test]
    procedure Kind_Document()
    begin
        Row(53820, 'DocumentPage', 'Integration;Page;53855;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_Worksheet_MixedSkipFlags()
    begin
        Row(53820, 'WorksheetPage', 'Integration;Page;53856;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_ListPlus()
    begin
        Row(53820, 'ListPlusPage', 'Integration;Page;53857;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_CardPart()
    begin
        Row(53820, 'CardPartPage', 'Integration;Page;53858;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_StandardDialog()
    begin
        Row(53820, 'StandardDialogPage', 'Integration;Page;53859;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_NavigatePage()
    begin
        Row(53820, 'NavigatePagePage', 'Integration;Page;53860;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_RoleCenter()
    begin
        Row(53820, 'RoleCenterPage', 'Integration;Page;53861;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_ConfirmationDialog()
    begin
        Row(53820, 'ConfirmationDialogPage', 'Integration;Page;53862;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_HeadlinePart()
    begin
        Row(53820, 'HeadlinePartPage', 'Integration;Page;53863;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_ProcessingOnlyReport_ThreeApps()
    begin
        Row(53820, 'ProcessingReport', 'Integration;Report;53855;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_Document_SingleInstance()
    begin
        Row(53821, 'DocumentPage', 'Integration;Page;53855;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_ProcessingOnlyReport_SingleInstance()
    begin
        Row(53821, 'ProcessingReport', 'Integration;Report;53855;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_Worksheet_Manual()
    begin
        Row(53822, 'WorksheetPage', 'Integration;Page;53856;OnKind;Yes;;Manual');
    end;

    [Test]
    procedure Kind_ProcessingOnlyReport_Manual()
    begin
        Row(53822, 'ProcessingReport', 'Integration;Report;53855;OnKind;Yes;;Manual');
    end;

    [Test]
    procedure Kind_Reader_AllRowsOfACodeunit()
    var
        EventSubscription: Record "Event Subscription";
        ActiveRows: Integer;
    begin
        EventSubscription.SetRange("Subscriber Codeunit ID", 53820, 53822);
        if EventSubscription.FindSet() then
            repeat
                if EventSubscription.Active and (EventSubscription."Error Information" = '') then
                    ActiveRows += 1;
            until EventSubscription.Next() = 0;
        if (ActiveRows <> 15) or (EventSubscription.Count() <> 15) then
            Error('active %1 count %2', ActiveRows, EventSubscription.Count());
    end;

    [Test]
    procedure Kind_NoPageType()
    begin
        Row(53823, 'NoPageType', 'Integration;Page;53864;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_PlainReport()
    begin
        Row(53823, 'PlainReport', 'Integration;Report;53856;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_PageBusinessEvent()
    begin
        Row(53823, 'PageBusiness', 'Business;Page;53855;OnKindBusiness;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_ManualSingleInstance()
    begin
        Row(53824, 'DocumentPage', 'Integration;Page;53855;OnKind;Yes;;Manual');
    end;

    [Test]
    procedure Kind_ManualSkipFlags()
    begin
        Row(53822, 'DocumentSkip', 'Integration;Page;53855;OnKind;Yes;;Manual');
    end;

    [Test]
    procedure Kind_PageProtectedBusinessEvent()
    begin
        Row(53823, 'PageProtectedBusiness', 'Business;Page;53855;OnKindProtectedBusiness;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_PlainReport_Business()
    begin
        Row(53823, 'PlainReportBusiness', 'Business;Report;53856;OnKindBusiness;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_ReportPreview()
    begin
        Row(53823, 'ReportPreviewPage', 'Integration;Page;53865;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_ReportProcessingOnlyPage()
    begin
        Row(53823, 'ReportProcessingOnlyPage', 'Integration;Page;53866;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_XmlPortPage()
    begin
        Row(53823, 'XmlPortPage', 'Integration;Page;53867;OnKind;Yes;;Static-Automatic');
    end;

    [Test]
    procedure Kind_InternalEvent_Sender()
    begin
        Row(53888, 'DocumentInternal', 'Internal;Page;53855;OnKindInternal;Yes;;Static-Automatic');
    end;

    local procedure Row(SubscriberId: Integer; SubscriberFunction: Text; Expected: Text)
    var
        EventSubscription: Record "Event Subscription";
        Actual: Text;
    begin
        EventSubscription.SetRange("Subscriber Codeunit ID", SubscriberId);
        EventSubscription.SetRange("Subscriber Function", SubscriberFunction);
        EventSubscription.FindFirst();
        Actual := StrSubstNo('%1;%2;%3;%4;%5;%6;%7', EventSubscription."Event Type", EventSubscription."Publisher Object Type",
            EventSubscription."Publisher Object ID", EventSubscription."Published Function", EventSubscription.Active,
            EventSubscription."Error Information", EventSubscription."Subscriber Instance");
        if Actual <> Expected then
            Error('row <%1> expected <%2>', Actual, Expected);
    end;
}

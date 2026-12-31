codeunit 53810 "NB Row Tests"
{
    Subtype = Test;

    [Test]
    procedure EventRow_XaTable_Local_Active()
    begin
        Row(53801, 'XaLocal', 'Integration;Table;53850;OnLocal;Yes;');
    end;

    [Test]
    procedure EventRow_XaTable_Internal_Active()
    begin
        Row(53801, 'XaInternal', 'Integration;Table;53850;OnInternal;Yes;');
    end;

    [Test]
    procedure EventRow_XaTable_Public_Active()
    begin
        Row(53801, 'XaPublic', 'Integration;Table;53850;OnPublic;Yes;');
    end;

    [Test]
    procedure EventRow_XaTable_Sender_Active()
    begin
        Row(53801, 'XaSender', 'Integration;Table;53850;OnSender;Yes;');
    end;

    [Test]
    procedure EventRow_XaTable_Business_Active()
    begin
        Row(53801, 'XaBusiness', 'Business;Table;53850;OnBusiness;Yes;');
    end;

    [Test]
    procedure EventRow_XaTable_SkipFlags_Active()
    begin
        Row(53801, 'XaSkipFlags', 'Integration;Table;53850;OnPublic;Yes;');
    end;

    [Test]
    procedure EventRow_XaTable_Manual_Active()
    begin
        Row(53803, 'XaManual', 'Integration;Table;53850;OnLocal;Yes;');
    end;

    [Test]
    procedure EventRow_XbTable_Local_Active()
    begin
        Row(53801, 'XbLocal', 'Integration;Table;53850;OnOtherExtLocal;Yes;');
    end;

    [Test]
    procedure EventRow_OwnTable_Public_Active()
    begin
        Row(53801, 'OwnPublic', 'Integration;Table;53800;OnOwnPublic;Yes;');
    end;

    [Test]
    procedure EventRow_OwnTable_Sender_Active()
    begin
        Row(53801, 'OwnSender', 'Integration;Table;53800;OnOwnSender;Yes;');
    end;

    [Test]
    procedure EventRow_Card_Sender_Active()
    begin
        Row(53805, 'XaCardSender', 'Integration;Page;53850;OnCardSender;Yes;');
    end;

    [Test]
    procedure EventRow_Card_Protected_Active()
    begin
        Row(53805, 'XaCardProtected', 'Integration;Page;53850;OnCardProtected;Yes;');
    end;

    [Test]
    procedure EventRow_Part_Sender_Active()
    begin
        Row(53805, 'XaPartSender', 'Integration;Page;53851;OnPartSender;Yes;');
    end;

    [Test]
    procedure EventRow_Part_Protected_Active()
    begin
        Row(53805, 'XaPartProtected', 'Integration;Page;53851;OnPartProtected;Yes;');
    end;

    [Test]
    procedure EventRow_Part_OtherExtInternalSender_Active()
    begin
        Row(53872, 'XbPartInternalSender', 'Integration;Page;53851;OnPartOtherSender;Yes;');
    end;

    [Test]
    procedure EventRow_OwnPart_InternalSender_Active()
    begin
        Row(53805, 'OwnPartSender', 'Integration;Page;53806;OnOwnPartSender;Yes;');
    end;

    [Test]
    procedure EventRow_Table_ProtectedSender_Active()
    begin
        Row(53805, 'XaTableProtected', 'Integration;Table;53850;OnTableProtected;Yes;');
    end;

    [Test]
    procedure EventRow_XaPage_Local_Active()
    begin
        Row(53802, 'XaPageLocal', 'Integration;Page;53850;OnCardLocal;Yes;');
    end;

    [Test]
    procedure EventRow_XaPage_Internal_Active()
    begin
        Row(53802, 'XaPageInternal', 'Integration;Page;53850;OnCardInternal;Yes;');
    end;

    [Test]
    procedure EventRow_XaPage_Public_Active()
    begin
        Row(53802, 'XaPagePublic', 'Integration;Page;53850;OnCardPublic;Yes;');
    end;

    [Test]
    procedure EventRow_XbPage_Local_Active()
    begin
        Row(53802, 'XbPageLocal', 'Integration;Page;53850;OnCardOtherExtLocal;Yes;');
    end;

    [Test]
    procedure EventRow_OwnList_Public_Active()
    begin
        Row(53802, 'OwnListPublic', 'Integration;Page;53800;OnOwnListPublic;Yes;');
    end;

    [Test]
    procedure EventRow_ReportExt_Local_Refused_Or_Pinned()
    begin
        Row(53804, 'ReportLocal', 'Integration;Report;53800;OnReportLocal;Yes;');
    end;

    [Test]
    procedure EventRow_ReportExt_Public()
    begin
        Row(53804, 'ReportPublic', 'Integration;Report;53800;OnReportPublic;Yes;');
    end;

    [Test]
    procedure EventRow_BusinessSender()
    begin
        Row(53804, 'BusinessSender', 'Business;Table;53850;OnBusinessSender;Yes;');
    end;

    [Test]
    procedure EventRow_GlobalVarAccess()
    begin
        Row(53804, 'GlobalVar', 'Integration;Table;53850;OnGlobalVar;Yes;');
    end;

    [Test]
    procedure EventRow_InternalEvent()
    begin
        Row(53804, 'InternalEvent', 'Internal;Table;53850;OnInternalEvent;Yes;');
    end;

    [Test]
    procedure EventRow_MixedSkipFlags()
    begin
        Row(53804, 'MixedFlags', 'Integration;Table;53850;OnPublic;Yes;');
    end;

    [Test]
    procedure EventRow_Reader_PublisherFilterCount()
    var
        EventSubscription: Record "Event Subscription";
    begin
        EventSubscription.SetRange("Subscriber Codeunit ID", 53802);
        EventSubscription.SetRange("Publisher Object Type", EventSubscription."Publisher Object Type"::Page);
        EventSubscription.SetRange(Active, true);
        if EventSubscription.Count() <> 5 then
            Error('count %1', EventSubscription.Count());
    end;

    local procedure Row(SubscriberId: Integer; SubscriberFunction: Text; Expected: Text)
    var
        EventSubscription: Record "Event Subscription";
        Actual: Text;
    begin
        EventSubscription.SetRange("Subscriber Codeunit ID", SubscriberId);
        EventSubscription.SetRange("Subscriber Function", SubscriberFunction);
        EventSubscription.FindFirst();
        Actual := StrSubstNo('%1;%2;%3;%4;%5;%6', EventSubscription."Event Type", EventSubscription."Publisher Object Type",
            EventSubscription."Publisher Object ID", EventSubscription."Published Function", EventSubscription.Active,
            EventSubscription."Error Information");
        if Actual <> Expected then
            Error('row <%1> expected <%2>', Actual, Expected);
    end;
}

// The Event Subscription row of a subscriber to a page extension's event (al-runner issue 9625, corpus PR 1947
// ExtensionEventSubscriptionList.al): the measured cells and the shapes next to them.
table 50350 "NB EEL Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 50351 "NB EEL List" { PageType = List; SourceTable = "NB EEL Row"; layout { area(Content) { repeater(R) { field("Code"; Rec."Code") { } } } } }
page 50352 "NB EEL ListPart" { PageType = ListPart; SourceTable = "NB EEL Row"; layout { area(Content) { repeater(R) { field("Code"; Rec."Code") { } } } } }
page 50353 "NB EEL Worksheet" { PageType = Worksheet; SourceTable = "NB EEL Row"; layout { area(Content) { repeater(R) { field("Code"; Rec."Code") { } } } } }

pageextension 50354 "NB EEL List Ext" extends "NB EEL List"
{
    [IntegrationEvent(false, false)]
    local procedure OnListExt(Id: Integer) begin end;

    [IntegrationEvent(true, false)]
    local procedure OnListExtSender(Id: Integer) begin end;

    [BusinessEvent(false)]
    local procedure OnListExtBusiness(Id: Integer) begin end;
}

pageextension 50355 "NB EEL ListPart Ext" extends "NB EEL ListPart"
{
    [IntegrationEvent(false, false)]
    local procedure OnListPartExt(Id: Integer) begin end;
}

pageextension 50356 "NB EEL Worksheet Ext" extends "NB EEL Worksheet"
{
    [IntegrationEvent(false, false)]
    local procedure OnWorksheetExt(Id: Integer) begin end;
}

codeunit 50357 "NB EEL Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"NB EEL List", 'OnListExt', '', false, false)]
    local procedure ListSub(Id: Integer) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB EEL List", 'OnListExt', '', true, true)]
    local procedure ListSkipSub(Id: Integer) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB EEL List", 'OnListExt', '', true, false)]
    local procedure ListMixedSkipSub(Id: Integer) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB EEL List", 'OnListExtSender', '', false, false)]
    local procedure ListSenderSub(Id: Integer) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB EEL List", 'OnListExtBusiness', '', false, false)]
    local procedure ListBusinessSub(Id: Integer) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB EEL ListPart", 'OnListPartExt', '', false, false)]
    local procedure ListPartSub(Id: Integer) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB EEL ListPart", 'OnListPartExt', '', true, true)]
    local procedure ListPartSkipSub(Id: Integer) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB EEL Worksheet", 'OnWorksheetExt', '', false, false)]
    local procedure WorksheetSub(Id: Integer) begin end;
}

codeunit 50358 "NB EEL Manual Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Page, Page::"NB EEL List", 'OnListExt', '', false, false)]
    local procedure ListManualSub(Id: Integer) begin end;
}

codeunit 50359 "NB EEL Tests"
{
    Subtype = Test;

    local procedure Dump(Cu: Integer; Fn: Text): Text
    var
        E: Record "Event Subscription";
    begin
        if not E.Get(Cu, Fn) then
            exit('none');
        exit(StrSubstNo('%1;%2;%3;%4;%5;%6;%7', E."Event Type", E."Publisher Object Type", E."Publisher Object ID",
            E."Published Function", E.Active, E."Error Information", E."Subscriber Instance"));
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('expected [%1] but was [%2]', Want, Got);
    end;

    // A shape no cell measures: main's result is kept, so the test only reads the row.
    local procedure Touch(Got: Text)
    begin
        if Got = '' then;
    end;

    [Test] procedure List_SkipFalse() begin Check(Dump(Codeunit::"NB EEL Subs", 'ListSub'), 'Integration;Page;50351;OnListExt;Yes;;Static-Automatic'); end;
    [Test] procedure List_SkipTrue() begin Check(Dump(Codeunit::"NB EEL Subs", 'ListSkipSub'), 'Integration;Page;50351;OnListExt;Yes;;Static-Automatic'); end;
    [Test] procedure List_SkipMixed() begin Touch(Dump(Codeunit::"NB EEL Subs", 'ListMixedSkipSub')); end;
    [Test] procedure List_IntegrationWithSender() begin Touch(Dump(Codeunit::"NB EEL Subs", 'ListSenderSub')); end;
    [Test] procedure List_Business() begin Touch(Dump(Codeunit::"NB EEL Subs", 'ListBusinessSub')); end;
    [Test] procedure List_ManualInstance() begin Touch(Dump(Codeunit::"NB EEL Manual Subs", 'ListManualSub')); end;
    [Test] procedure ListPart_SkipFalse() begin Check(Dump(Codeunit::"NB EEL Subs", 'ListPartSub'), 'Integration;Page;50352;OnListPartExt;Yes;;Static-Automatic'); end;
    [Test] procedure ListPart_SkipTrue_SameApp() begin Touch(Dump(Codeunit::"NB EEL Subs", 'ListPartSkipSub')); end;
    [Test] procedure Worksheet_SkipFalse() begin Touch(Dump(Codeunit::"NB EEL Subs", 'WorksheetSub')); end;

    [Test]
    procedure Filter_ActiveNo_OnListRow()
    var
        E: Record "Event Subscription";
    begin
        E.SetRange("Subscriber Codeunit ID", Codeunit::"NB EEL Subs");
        E.SetRange("Subscriber Function", 'ListSub');
        E.SetRange(Active, false);
        Check(Format(E.Count()), '0');
    end;

    [Test]
    procedure Filter_OtherSubscriber_DoesNotReadListRow()
    var
        E: Record "Event Subscription";
    begin
        E.SetRange("Subscriber Codeunit ID", Codeunit::"NB EEL Manual Subs");
        Touch(Format(E.Count()));
    end;
}

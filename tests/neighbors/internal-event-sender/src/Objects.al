table 53800 "NB Own Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

page 53800 "NB Own List"
{
    PageType = List;
    SourceTable = "NB Own Row";
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
}

report 53800 "NB Own Report"
{
    ProcessingOnly = true;
    dataset { dataitem(I; Integer) { } }
}

tableextension 53800 "NB Own Row Ext" extends "NB Own Row"
{
    [IntegrationEvent(false, false)]
    procedure OnOwnPublic(Txt: Text) begin end;

    [IntegrationEvent(true, false)]
    local procedure OnOwnSender(Txt: Text) begin end;
}

pageextension 53800 "NB Own List Ext" extends "NB Own List"
{
    [IntegrationEvent(false, false)]
    procedure OnOwnListPublic(Txt: Text) begin end;
}

reportextension 53800 "NB Own Report Ext" extends "NB Own Report"
{
    [IntegrationEvent(false, false)]
    local procedure OnReportLocal(Txt: Text) begin end;

    [IntegrationEvent(false, false)]
    procedure OnReportPublic(Txt: Text) begin end;
}

codeunit 53801 "NB Table Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnLocal', '', false, false)]
    local procedure XaLocal(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnInternal', '', false, false)]
    local procedure XaInternal(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnPublic', '', false, false)]
    local procedure XaPublic(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnSender', '', false, false)]
    local procedure XaSender(var Sender: Record "NB Row"; Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnBusiness', '', false, false)]
    local procedure XaBusiness(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnPublic', '', true, true)]
    local procedure XaSkipFlags(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnOtherExtLocal', '', false, false)]
    local procedure XbLocal(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Own Row", 'OnOwnPublic', '', false, false)]
    local procedure OwnPublic(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Own Row", 'OnOwnSender', '', false, false)]
    local procedure OwnSender(var Sender: Record "NB Own Row"; Txt: Text) begin end;
}

codeunit 53802 "NB Page Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Card", 'OnCardLocal', '', false, false)]
    local procedure XaPageLocal(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB Card", 'OnCardInternal', '', false, false)]
    local procedure XaPageInternal(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB Card", 'OnCardPublic', '', false, false)]
    local procedure XaPagePublic(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB Card", 'OnCardOtherExtLocal', '', false, false)]
    local procedure XbPageLocal(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Page, Page::"NB Own List", 'OnOwnListPublic', '', false, false)]
    local procedure OwnListPublic(Txt: Text) begin end;
}

codeunit 53803 "NB Manual Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnLocal', '', false, false)]
    local procedure XaManual(Txt: Text) begin end;
}

codeunit 53804 "NB Other Sub"
{
    [EventSubscriber(ObjectType::Report, Report::"NB Own Report", 'OnReportLocal', '', false, false)]
    local procedure ReportLocal(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Report, Report::"NB Own Report", 'OnReportPublic', '', false, false)]
    local procedure ReportPublic(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnBusinessSender', '', false, false)]
    local procedure BusinessSender(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnGlobalVar', '', false, false)]
    local procedure GlobalVar(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnInternalEvent', '', false, false)]
    local procedure InternalEvent(Txt: Text) begin end;

    [EventSubscriber(ObjectType::Table, Database::"NB Row", 'OnPublic', '', true, false)]
    local procedure MixedFlags(Txt: Text) begin end;
}

tableextension 53870 "NB Row Other Ext" extends "NB Row"
{
    [IntegrationEvent(false, false)]
    local procedure OnOtherExtLocal(Txt: Text) begin end;
}

pageextension 53870 "NB Card Other Ext" extends "NB Card"
{
    [IntegrationEvent(false, false)]
    local procedure OnCardOtherExtLocal(Txt: Text) begin end;
}

pageextension 53871 "NB Part Other Ext" extends "NB Part"
{
    [IntegrationEvent(true, false)]
    internal procedure OnPartOtherSender(Txt: Text) begin end;
}

codeunit 53872 "NB Ext App Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Part", 'OnPartOtherSender', '', false, false)]
    local procedure XbPartInternalSender(var Sender: Page "NB Part"; Txt: Text) begin end;
}

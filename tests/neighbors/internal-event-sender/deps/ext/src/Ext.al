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

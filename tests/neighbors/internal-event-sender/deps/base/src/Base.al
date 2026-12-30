table 53850 "NB Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

page 53850 "NB Card"
{
    PageType = Card;
    SourceTable = "NB Row";
    layout { area(Content) { field(Code; Rec.Code) { } } }
}

tableextension 53851 "NB Row Base Ext" extends "NB Row"
{
    [IntegrationEvent(false, false)]
    local procedure OnLocal(Txt: Text) begin end;

    [IntegrationEvent(false, false)]
    internal procedure OnInternal(Txt: Text) begin end;

    [IntegrationEvent(false, false)]
    procedure OnPublic(Txt: Text) begin end;

    [IntegrationEvent(true, false)]
    internal procedure OnSender(Txt: Text) begin end;

    [BusinessEvent(false)]
    local procedure OnBusiness(Txt: Text) begin end;

    [BusinessEvent(true)]
    local procedure OnBusinessSender(Txt: Text) begin end;

    [IntegrationEvent(false, true)]
    local procedure OnGlobalVar(Txt: Text) begin end;

    [InternalEvent(false)]
    internal procedure OnInternalEvent(Txt: Text) begin end;
}

pageextension 53851 "NB Card Base Ext" extends "NB Card"
{
    [IntegrationEvent(false, false)]
    local procedure OnCardLocal(Txt: Text) begin end;

    [IntegrationEvent(false, false)]
    internal procedure OnCardInternal(Txt: Text) begin end;

    [IntegrationEvent(false, false)]
    procedure OnCardPublic(Txt: Text) begin end;
}

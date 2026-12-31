pageextension 53875 "NB Document Ext" extends "NB Document"
{
    [IntegrationEvent(true, false)]
    local procedure OnKind(Txt: Text) begin end;

    [BusinessEvent(false)]
    local procedure OnKindBusiness(Txt: Text) begin end;

    [BusinessEvent(false)]
    protected procedure OnKindProtectedBusiness(Txt: Text) begin end;
}

pageextension 53876 "NB Worksheet Ext" extends "NB Worksheet"
{
    [IntegrationEvent(false, false)]
    procedure OnKind(Txt: Text) begin end;
}

pageextension 53877 "NB ListPlus Ext" extends "NB ListPlus"
{
    [IntegrationEvent(false, false)]
    local procedure OnKind(Txt: Text) begin end;
}

pageextension 53878 "NB CardPart Ext" extends "NB CardPart"
{
    [IntegrationEvent(false, false)]
    local procedure OnKind(Txt: Text) begin end;
}

pageextension 53879 "NB StandardDialog Ext" extends "NB StandardDialog"
{
    [IntegrationEvent(false, false)]
    local procedure OnKind(Txt: Text) begin end;
}

pageextension 53880 "NB NavigatePage Ext" extends "NB NavigatePage"
{
    [IntegrationEvent(false, false)]
    local procedure OnKind(Txt: Text) begin end;
}

pageextension 53881 "NB RoleCenter Ext" extends "NB RoleCenter"
{
    [IntegrationEvent(false, false)]
    local procedure OnKind(Txt: Text) begin end;
}

pageextension 53882 "NB ConfirmationDialog Ext" extends "NB ConfirmationDialog"
{
    [IntegrationEvent(false, false)]
    local procedure OnKind(Txt: Text) begin end;
}

pageextension 53883 "NB HeadlinePart Ext" extends "NB HeadlinePart"
{
    [IntegrationEvent(false, false)]
    local procedure OnKind(Txt: Text) begin end;
}

pageextension 53884 "NB No Page Type Ext" extends "NB No Page Type"
{
    [IntegrationEvent(false, false)]
    local procedure OnKind(Txt: Text) begin end;
}

reportextension 53875 "NB Processing Report Ext" extends "NB Processing Report"
{
    [IntegrationEvent(true, false)]
    procedure OnKind(Txt: Text) begin end;
}

reportextension 53876 "NB Plain Report Ext" extends "NB Plain Report"
{
    [IntegrationEvent(false, false)]
    procedure OnKind(Txt: Text) begin end;
}

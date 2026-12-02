// Stand-in for Customer (18) of corpus PR 1837 chain B, without Base Application.
table 18 "NWT Cust"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(86; "VAT Registration No."; Text[20])
        {
            trigger OnValidate()
            begin
                if "VAT Registration No." <> xRec."VAT Registration No." then
                    VATRegistrationValidation();
            end;
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    procedure VATRegistrationValidation()
    var
        IsHandled: Boolean;
    begin
        IsHandled := false;
        OnBeforeVATRegistrationValidation(Rec, IsHandled);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record "NWT Cust"; var IsHandled: Boolean)
    begin
    end;
}

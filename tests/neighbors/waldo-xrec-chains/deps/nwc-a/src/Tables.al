// Stand-ins for the two tables of corpus PR 1837 (Sales Line 37 and Customer 18) under their ids, in a dependency app that is
// not Base Application: the gates of records/partner_chain_xrec.rs require Base Application's app id with the table id (review of
// PR 9999 round 1, H1 and H2), so every chain test on them keeps main's answer. The other two tables have the same shape under
// another id.
table 37 "NWC Line"
{
    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Key Text"; Text[20]) { }
        field(4; Description; Text[50]) { }
        field(5; Quantity; Decimal) { }
        field(6; "Code Field"; Code[20]) { }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.", "Key Text") { Clustered = true; }
    }
}

table 54860 "NWC Other Line"
{
    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(4; Description; Text[50]) { }
        field(5; Quantity; Decimal) { }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

table 18 "NWC Cust"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; "Country Code"; Code[10])
        {
            trigger OnValidate()
            begin
                VATRegistrationValidation();
            end;
        }
        field(4; "Other No."; Text[20])
        {
            trigger OnValidate()
            begin
                OtherValidation();
            end;
        }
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

    procedure OtherValidation()
    var
        IsHandled: Boolean;
    begin
        IsHandled := false;
        OnBeforeOtherValidation(Rec, IsHandled);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record "NWC Cust"; var IsHandled: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeOtherValidation(var Customer: Record "NWC Cust"; var IsHandled: Boolean)
    begin
    end;
}

table 54861 "NWC Cust Two"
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
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record "NWC Cust Two"; var IsHandled: Boolean)
    begin
    end;
}

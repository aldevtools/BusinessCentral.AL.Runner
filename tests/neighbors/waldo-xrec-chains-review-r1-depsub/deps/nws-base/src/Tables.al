// Stand-ins for Base Application's Customer under their ids and names, in an app that is not
// Base Application: the chains of corpus PR 1837 ran on Base Application's tables only, so every test of this app keeps main's
// answer (review of PR 9999 round 1, H1 and H2). The tests run unchanged against Base Application itself when the two app
// files name it instead of this app (the per-fact runs of the pull request).
table 18 Customer
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[100]) { }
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
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record Customer; var IsHandled: Boolean)
    begin
    end;
}

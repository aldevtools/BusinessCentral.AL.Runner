// Review round 1 of the xRec chains (al-runner issue 6924): chain B of corpus PR 1837 with its subscriber in XApp A, next to the
// extension and the codeunit. The probe ran the subscriber in the app under test (XRecChainsObjects.al); its header lists "a
// subscriber in XApp A" as not measured. One subscriber per app run, so this shape has its own neighbor app.
codeunit 54970 "NWS Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        CurMode: Text;

    procedure Reset()
    begin
        Clear(Lines);
        CurMode := '';
    end;

    procedure SetMode(NewMode: Text)
    begin
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;
}

codeunit 54971 "NWS Cust Reg"
{
    procedure ValidateRegistrationNo(var Customer: Record Customer; var xCustomer: Record Customer)
    var
        Log: Codeunit "NWS Log";
    begin
        Log.Add('C r=' + Customer."VAT Registration No." + ' x=' + xCustomer."VAT Registration No.");
    end;
}

tableextension 54972 "NWS Cust Ext" extends Customer
{
    procedure ValidateRegistrationNoNws()
    var
        Reg: Codeunit "NWS Cust Reg";
    begin
        Reg.ValidateRegistrationNo(Rec, xRec);
    end;
}

codeunit 54973 "NWS Cust Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::Customer, 'OnBeforeVATRegistrationValidation', '', false, false)]
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record Customer; var IsHandled: Boolean)
    var
        Log: Codeunit "NWS Log";
    begin
        if Log.Mode() = '' then
            exit;
        Customer.ValidateRegistrationNoNws();
        IsHandled := true;
    end;
}

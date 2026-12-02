// Chain B of corpus PR 1837 (XRecChainsTests.al:406-611) and its neighbors: the subscriber of the event the Validate of field 86
// raises through VATRegistrationValidation calls an extension procedure, which hands Rec and xRec to a codeunit.
codeunit 54875 "NWC Cust Reg"
{
    procedure Read(var Customer: Record "NWC Cust"; var xCustomer: Record "NWC Cust")
    var
        Log: Codeunit "NWC Log";
    begin
        Log.Add('C r=' + Customer."VAT Registration No." + ' x=' + xCustomer."VAT Registration No." + '|' + xCustomer.Name);
    end;

    procedure ReadTwo(var Customer: Record "NWC Cust Two"; var xCustomer: Record "NWC Cust Two")
    var
        Log: Codeunit "NWC Log";
    begin
        Log.Add('C r=' + Customer."VAT Registration No." + ' x=' + xCustomer."VAT Registration No." + '|' + xCustomer.Name);
    end;
}

tableextension 54876 "NWC Cust Ext" extends "NWC Cust"
{
    procedure ValidateRegWxc()
    var
        Reg: Codeunit "NWC Cust Reg";
    begin
        Reg.Read(Rec, xRec);
    end;
}

tableextension 54877 "NWC Cust Two Ext" extends "NWC Cust Two"
{
    procedure ValidateRegWxc()
    var
        Reg: Codeunit "NWC Cust Reg";
    begin
        Reg.ReadTwo(Rec, xRec);
    end;
}

codeunit 54878 "NWC Cust Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NWC Cust", 'OnBeforeVATRegistrationValidation', '', false, false)]
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record "NWC Cust"; var IsHandled: Boolean)
    var
        Log: Codeunit "NWC Log";
    begin
        case Log.Mode() of
            'b':
                Customer.ValidateRegWxc();
            'btouch':
                begin
                    Customer.Name := 'TOUCH';
                    Customer.ValidateRegWxc();
                end;
        end;
        IsHandled := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"NWC Cust", 'OnBeforeOtherValidation', '', false, false)]
    local procedure OnBeforeOtherValidation(var Customer: Record "NWC Cust"; var IsHandled: Boolean)
    var
        Log: Codeunit "NWC Log";
    begin
        if Log.Mode() = 'b' then
            Customer.ValidateRegWxc();
        IsHandled := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"NWC Cust Two", 'OnBeforeVATRegistrationValidation', '', false, false)]
    local procedure OnBeforeVATRegistrationValidationTwo(var Customer: Record "NWC Cust Two"; var IsHandled: Boolean)
    var
        Log: Codeunit "NWC Log";
    begin
        if Log.Mode() = 'b' then
            Customer.ValidateRegWxc();
        IsHandled := true;
    end;
}

codeunit 54879 "NWC Helper"
{
    procedure ValidateVat(var C: Record "NWC Cust"; Vat: Text[20])
    begin
        C.Validate("VAT Registration No.", Vat);
    end;
}

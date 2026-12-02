// Chain B of corpus PR 1837 with a second subscriber of the event (the cells have one): main's answer.
tableextension 54910 "NWT Cust Ext" extends "NWT Cust"
{
    procedure ReadXRecNwt(): Text
    begin
        exit(xRec."VAT Registration No.");
    end;
}

codeunit 54911 "NWT Sub One"
{
    [EventSubscriber(ObjectType::Table, Database::"NWT Cust", 'OnBeforeVATRegistrationValidation', '', false, false)]
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record "NWT Cust"; var IsHandled: Boolean)
    begin
        if Customer.Name = 'RUN' then
            Customer."No." := CopyStr(Customer.ReadXRecNwt(), 1, 20);
        IsHandled := true;
    end;
}

codeunit 54912 "NWT Sub Two"
{
    [EventSubscriber(ObjectType::Table, Database::"NWT Cust", 'OnBeforeVATRegistrationValidation', '', false, false)]
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record "NWT Cust"; var IsHandled: Boolean)
    begin
        IsHandled := true;
    end;
}

codeunit 54913 "NWT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure B_TwoSubscribers()
    var
        C: Record "NWT Cust";
    begin
        C."No." := 'C1';
        C.Name := 'RUN';
        C."VAT Registration No." := 'OLDVAT';
        C.Insert(false);
        C.Validate("VAT Registration No.", 'NEWVAT');
    end;

    [Test]
    procedure Control_TwoSubscribersNoXRecRead()
    var
        C: Record "NWT Cust";
    begin
        // Control: same two subscribers, no xRec read; passes on both binaries so the app is compared.
        C."No." := 'C2';
        C.Name := 'OTHER';
        C."VAT Registration No." := 'OLDVAT';
        C.Insert(false);
        C.Validate("VAT Registration No.", 'NEWVAT');
        if C."No." <> 'C2' then
            Error('No. changed to %1', C."No.");
    end;
}

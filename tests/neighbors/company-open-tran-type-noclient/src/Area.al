table 50250 "CTA Arm"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Areas; Text[250]) { }
        field(3; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("CTA Arm");
        }
    }
    keys { key(PK; Id) { } }
}

codeunit 50250 "CTA Started"
{
    trigger OnRun()
    var
        Arm: Record "CTA Arm";
    begin
        if not Arm.Get(1) then
            exit;
        Arm.Areas := CopyStr(ApplicationArea(), 1, MaxStrLen(Arm.Areas));
        Arm.Modify();
    end;
}

// Sets an application area, then reads through CalcFields, which the runner does not model: the open is undone.
codeunit 50251 "CTA Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Arm: Record "CTA Arm";
    begin
        if not Arm.Get(1) then
            exit;
        ApplicationArea('#CTArea');
        Commit();
        Arm.CalcFields(Cnt);
        CurrentTransactionType(TransactionType::Update);
    end;
}

codeunit 50252 "CTA Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure An_Undone_Open_Keeps_The_ApplicationArea()
    var
        Arm: Record "CTA Arm";
        Id: Integer;
        Before: Text;
    begin
        Before := ApplicationArea();
        Arm.Id := 1;
        Arm.Insert();
        Commit();
        if not StartSession(Id, Codeunit::"CTA Started") then
            Error('not started');
        Arm.Get(1);
        if Arm.Areas <> Before then
            Error('[%1] expected, [%2] found', Before, Arm.Areas);
        Arm.Delete();
        Commit();
    end;
}

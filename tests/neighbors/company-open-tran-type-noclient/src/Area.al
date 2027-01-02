table 50250 "CTA Arm"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Areas; Text[250]) { }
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

// Sets an application area, then asks GuiAllowed, which the runner refuses in a started session: the open is undone. BC runs it and
// the codeunit reads #CTArea (standalone app on the 28 series, minor 5, a test session with a client). Main has the same answer.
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
        if GuiAllowed() then;
    end;
}

codeunit 50252 "CTA Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure The_Codeunit_Reads_The_ApplicationArea_The_Open_Set()
    var
        Arm: Record "CTA Arm";
        Id: Integer;
    begin
        Arm.Id := 1;
        Arm.Insert();
        Commit();
        if not StartSession(Id, Codeunit::"CTA Started") then
            Error('not started');
        Arm.Get(1);
        if Arm.Areas <> '#CTArea' then
            Error('[#CTArea] expected, [%1] found', Arm.Areas);
        Arm.Delete();
        Commit();
    end;

    // The control: no started session, so it passes on every release, also where the test above cannot start one.
    [Test]
    procedure The_Test_Session_Keeps_Its_ApplicationArea()
    var
        Before: Text;
    begin
        Before := ApplicationArea();
        if ApplicationArea() <> Before then
            Error('[%1] expected, [%2] found', Before, ApplicationArea());
        if GuiAllowed() then
            Error('a session without a client expected');
    end;
}

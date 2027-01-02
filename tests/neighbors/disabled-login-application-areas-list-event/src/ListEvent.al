// An app subscribes to OnBeforeGetApplicationAreas, the event Base Application raises while the login makes the list. An app
// of its own, because the subscriber acts on every codeunit of the app. The values are main's: no area, and the subscriber
// does not run. BC runs it once per run and serves its list in both codeunits (a standalone app on the 28 series).
table 50100 "DLE Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Calls; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50100 "DLE Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Application Area Mgmt.", 'OnBeforeGetApplicationAreas', '', false, false)]
    local procedure AddArea(var ApplicationAreas: Text; var IsHandled: Boolean)
    var
        Row: Record "DLE Row";
    begin
        ApplicationAreas := '#Basic,#Suite,#ZzSub';
        IsHandled := true;
        if not Row.Get('SUB') then begin
            Row."No." := 'SUB';
            Row.Insert();
        end;
        Row.Calls += 1;
        Row.Modify();
    end;
}

codeunit 50101 "DLE Check"
{
    procedure Untouched(AtOnRun: Text)
    var
        Row: Record "DLE Row";
    begin
        if (AtOnRun <> '') or (ApplicationArea() <> '') then
            Error('expected no area, but got <%1> in OnRun and <%2> in the test', AtOnRun, ApplicationArea());
        if Row.Get('SUB') then
            Error('the subscriber ran %1 times', Row.Calls);
    end;
}

codeunit 50102 "DLE First"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLE Check";
        AtOnRun: Text;

    trigger OnRun()
    begin
        AtOnRun := ApplicationArea();
    end;

    [Test]
    procedure Main_A1_FirstCodeunit_Empty()
    begin
        Check.Untouched(AtOnRun);
    end;
}

codeunit 50103 "DLE Second"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLE Check";
        AtOnRun: Text;

    trigger OnRun()
    begin
        AtOnRun := ApplicationArea();
    end;

    [Test]
    procedure Main_B1_SecondCodeunit_Empty()
    begin
        Check.Untouched(AtOnRun);
    end;
}

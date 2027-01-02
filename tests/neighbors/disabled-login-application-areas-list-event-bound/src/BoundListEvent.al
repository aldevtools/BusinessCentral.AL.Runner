// A manual subscriber of OnBeforeGetApplicationAreas, bound at the company open through a SingleInstance codeunit, so it is
// still bound when the login makes the list. The values are main's: no area, and the subscriber does not run. What BC does
// with a bound manual subscriber there is not measured (issue 12956). An app of its own, because the binding acts on every
// codeunit of the app.
table 50100 "DLB Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Calls; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50100 "DLB Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Application Area Mgmt.", 'OnBeforeGetApplicationAreas', '', false, false)]
    local procedure AddArea(var ApplicationAreas: Text; var IsHandled: Boolean)
    var
        Row: Record "DLB Row";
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

codeunit 50104 "DLB Binder"
{
    SingleInstance = true;

    var
        Subscriber: Codeunit "DLB Subscriber";

    // Not a login event: a login subscriber that binds is refused for the whole codeunit.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure CompanyOpened()
    begin
        if BindSubscription(Subscriber) then;
    end;
}

codeunit 50101 "DLB Check"
{
    procedure Untouched(AtOnRun: Text)
    var
        Row: Record "DLB Row";
    begin
        if (AtOnRun <> '') or (ApplicationArea() <> '') then
            Error('expected no area, but got <%1> in OnRun and <%2> in the test', AtOnRun, ApplicationArea());
        if Row.Get('SUB') then
            Error('the subscriber ran %1 times', Row.Calls);
    end;
}

codeunit 50102 "DLB First"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLB Check";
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

codeunit 50103 "DLB Second"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLB Check";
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

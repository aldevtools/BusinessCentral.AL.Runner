// A manual binding an earlier install routine left runs in a later one with no other use of the instance that keeps it: a
// bound single instance, a bound instance a single instance holds, and a value an event argument handed that one.
table 50607 "MTM From Bound"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50608 "MTM From Held"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50609 "MTM From Held Run"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50670 "MTM Publisher"
{
    procedure Fill()
    begin
        OnFill();
    end;

    procedure Hand(Value: Integer)
    begin
        OnHand(Value);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnFill()
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnHand(Value: Integer)
    begin
    end;
}

codeunit 50671 "MTM Bound Single"
{
    SingleInstance = true;
    EventSubscriberInstance = Manual;

    var
        Kept: Integer;

    procedure Keep(Value: Integer)
    begin
        Kept := Value;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MTM Publisher", 'OnFill', '', false, false)]
    local procedure Fill()
    var
        Row: Record "MTM From Bound";
    begin
        Row.Id := Kept;
        Row.Insert();
    end;
}

codeunit 50672 "MTM Bound Held"
{
    EventSubscriberInstance = Manual;

    var
        Kept: Integer;

    procedure Get(): Integer
    begin
        exit(Kept);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MTM Publisher", 'OnHand', '', false, false)]
    local procedure Keep(Value: Integer)
    begin
        Kept := Value;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MTM Publisher", 'OnFill', '', false, false)]
    local procedure Fill()
    var
        Row: Record "MTM From Held Run";
    begin
        Row.Id := 1;
        Row.Insert();
    end;
}

codeunit 50673 "MTM Holder Of Bound"
{
    SingleInstance = true;

    var
        Held: Codeunit "MTM Bound Held";

    procedure Bind()
    begin
        BindSubscription(Held);
    end;

    procedure Get(): Integer
    begin
        exit(Held.Get());
    end;
}

codeunit 50674 "MTM Install Binds"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Obj: Record AllObj;
        Single: Codeunit "MTM Bound Single";
        Holder: Codeunit "MTM Holder Of Bound";
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        Single.Keep(Obj."Object ID");
        BindSubscription(Single);
        Holder.Bind();
    end;
}

codeunit 50675 "MTM Install Raises"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Publisher: Codeunit "MTM Publisher";
    begin
        Publisher.Fill();
    end;
}

codeunit 50676 "MTM Install Hands"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Publisher: Codeunit "MTM Publisher";
    begin
        Publisher.Hand(7);
    end;
}

codeunit 50677 "MTM Install Writes Held"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        FromHeld: Record "MTM From Held";
        Holder: Codeunit "MTM Holder Of Bound";
    begin
        FromHeld.Id := Holder.Get();
        FromHeld.Insert();
    end;
}

codeunit 50678 "MTM Install Bound Reads"
{
    Subtype = Test;

    [Test]
    procedure Install_ReadsTableWrittenByBoundSingle()
    var
        Row: Record "MTM From Bound";
    begin
        if not Row.Get(50600) then
            Error('no row');
    end;

    [Test]
    procedure Install_ReadsTableWrittenByHeldSubscriber()
    var
        Row: Record "MTM From Held Run";
    begin
        if not Row.Get(1) then
            Error('no row');
    end;

    [Test]
    procedure Install_ReadsTableWrittenFromHeldInstance()
    var
        FromHeld: Record "MTM From Held";
    begin
        if not FromHeld.Get(7) then
            Error('no row');
    end;
}

// A partner dependency whose login subscriber binds manual subscribers that a SingleInstance codeunit keeps alive.
codeunit 60900 "LMB Publisher"
{
    procedure Raise() Hits: Text
    begin
        OnProbe(Hits);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnProbe(var Hits: Text)
    begin
    end;
}

codeunit 60901 "LMB Held Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LMB Publisher", 'OnProbe', '', false, false)]
    local procedure OnProbe(var Hits: Text)
    begin
        Hits += 'held;';
    end;
}

codeunit 60902 "LMB Holder"
{
    SingleInstance = true;

    var
        HeldSub: Codeunit "LMB Held Sub";
        Bound: Boolean;

    procedure BindOnce()
    begin
        if Bound then
            exit;
        Bound := BindSubscription(HeldSub);
    end;

    procedure IsBound(): Boolean
    begin
        exit(Bound);
    end;

    procedure Unbind(): Boolean
    begin
        exit(UnbindSubscription(HeldSub));
    end;
}

codeunit 60906 "LMB Local Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LMB Publisher", 'OnProbe', '', false, false)]
    local procedure OnProbe(var Hits: Text)
    begin
        Hits += 'local;';
    end;
}

codeunit 60907 "LMB Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Holder: Codeunit "LMB Holder";
        WideHolder: Codeunit "LMB Wide Holder";
        LocalSub: Codeunit "LMB Local Sub";
        ShapeHolder: Codeunit "LMB Shape Holder";
        SingleSub: Codeunit "LMB Single Sub";
    begin
        Holder.BindOnce();
        WideHolder.BindOnce();
        ShapeHolder.Bind();
        BindSubscription(SingleSub);
        BindSubscription(LocalSub);
    end;
}

codeunit 60903 "LMB Wide Publisher"
{
    procedure Raise() Hits: Text
    begin
        OnWide(Hits);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnWide(var Hits: Text)
    begin
    end;
}

codeunit 60904 "LMB Wide Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LMB Wide Publisher", 'OnWide', '', false, false)]
    local procedure OnWide(var Hits: Text)
    begin
        Hits += 'wide;';
    end;
}

// A holder of another shape: a third global next to the subscriber and the Boolean.
codeunit 60905 "LMB Wide Holder"
{
    SingleInstance = true;

    var
        WideSub: Codeunit "LMB Wide Sub";
        Bound: Boolean;
        Binds: Integer;

    procedure BindOnce()
    begin
        if Bound then
            exit;
        Bound := BindSubscription(WideSub);
        Binds += 7;
    end;

    procedure State(): Text
    begin
        exit(Format(Bound, 0, 9) + ';' + Format(Binds));
    end;
}

// A typed pair a by-value event argument made (TestRecordRefGetTableAlias.al:13-29), after a `var` RecordRef procedure
// (Lib.Touch) handed a handle back. No probe cell measures these shapes, so each keeps main's answer: the receiver handed
// back into a by-value place gets a buffer of its own; a holder handed back into a `var` parameter refuses; only the source
// handed back into a by-value place runs the pinned rule, flagged.
codeunit 50020 "NB VWR2 ByValueSubscriberHop"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";
        Seen: Text;

    [Test]
    procedure ByValueSubscriberHopReturnsGetTableReadInside()
    var
        Handler: Codeunit "NB VWR2 ByValueSubscriberHop";
    begin
        RunEvent(Handler);
        Lib.Expect(Handler.GetSeen(), '7');
    end;

    [Test]
    procedure ByValueSubscriberHopReturnsGetTableReadCaller()
    var
        Handler: Codeunit "NB VWR2 ByValueSubscriberHop";
    begin
        Lib.Expect(RunEvent(Handler), '7');
    end;

    [Test]
    procedure CallerHopThenByValueSubscriberGetTable()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR2 ByValueSubscriberHop";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Lib.Touch(Ref);
        BindSubscription(Handler);
        OnByValueDirect(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [Test]
    procedure VarCallerHopThenByValueSubscriberGetTable()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR2 ByValueSubscriberHop";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        HopThenDirect(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [Test]
    procedure VarCallerHopThenSubscriberHopGetTable()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR2 ByValueSubscriberHop";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        HopThenSubscriberHop(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Handler.GetSeen(), '7');
    end;

    local procedure HopThenDirect(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        OnByValueDirect(Ref);
    end;

    local procedure HopThenSubscriberHop(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        OnByValue(Ref);
    end;

    local procedure RunEvent(var Handler: Codeunit "NB VWR2 ByValueSubscriberHop"): Text
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnByValue(Ref);
        UnbindSubscription(Handler);
        exit(Format(Ref.Field(2).Value));
    end;

    procedure GetSeen(): Text
    begin
        exit(Seen);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValue(Ref: RecordRef)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValueDirect(Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR2 ByValueSubscriberHop", 'OnByValueDirect', '', false, false)]
    local procedure HandleByValueDirect(Ref: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        Ref.GetTable(Input);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR2 ByValueSubscriberHop", 'OnByValue', '', false, false)]
    local procedure HandleByValue(Ref: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Lib.Touch(Ref);
        Input.Id := 1;
        Input.Category := 7;
        Ref.GetTable(Input);
        Seen := Format(Ref.Field(2).Value);
    end;
}

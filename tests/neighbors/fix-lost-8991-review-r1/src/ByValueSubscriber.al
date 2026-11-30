// A typed pair a by-value event argument made (TestRecordRefGetTableAlias.al:13-29). The subscriber hands its RecordRef to a
// `var` procedure that makes an inner `var` call, then runs GetTable: no probe cell measures that, so it refuses, as main did.
// Without the inner `var` call the pinned rule runs, unflagged, as on main.
codeunit 50011 "NB VWR1 ByValueSubscriber"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";
        InnerHop: Boolean;

    [Test]
    procedure ByValueSubscriberVarHopGetTable()
    begin
        RunEvent(true);
    end;

    [Test]
    procedure ByValueSubscriberNoHopGetTable()
    begin
        RunEvent(false);
    end;

    local procedure RunEvent(Hop: Boolean)
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR1 ByValueSubscriber";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Handler.SetHop(Hop);
        BindSubscription(Handler);
        OnByValue(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    procedure SetHop(Hop: Boolean)
    begin
        InnerHop := Hop;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValue(Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR1 ByValueSubscriber", 'OnByValue', '', false, false)]
    local procedure HandleByValue(Ref: RecordRef)
    begin
        GetTableIn(Ref);
    end;

    local procedure GetTableIn(var Ref: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        if InnerHop then
            Lib.Touch(Ref);
        Input.Id := 1;
        Input.Category := 7;
        Ref.GetTable(Input);
    end;
}

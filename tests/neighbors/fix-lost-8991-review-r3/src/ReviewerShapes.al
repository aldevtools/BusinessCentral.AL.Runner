// The two shapes review round 3 found refused on head and passed on main: the `var` procedure gives its RecordRef a new
// buffer after the inner `var` call (Close and Open, or GetTable with a Record of another table), then raises a by-value
// event whose subscriber runs GetTable. Main kept a handle on the old buffer only, so it saw the pinned two-handle pair.
codeunit 50030 "NB VWR3 Probe"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure VarHopThenReopenThenSubscriberGetTable()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR3 Probe";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        HopReopenRaise(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [Test]
    procedure VarHopThenOtherTableThenSubscriberGetTable()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR3 Probe";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        HopOtherRaise(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure HopReopenRaise(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
        OnRow(Ref);
    end;

    local procedure HopOtherRaise(var Ref: RecordRef)
    var
        Other: Record "NB VW Other";
    begin
        Lib.Touch(Ref);
        Other.Id := 1;
        Ref.GetTable(Other);
        OnOther(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRow(Ref: RecordRef)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOther(Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 Probe", 'OnRow', '', false, false)]
    local procedure HandleRow(Ref: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        Ref.GetTable(Input);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 Probe", 'OnOther', '', false, false)]
    local procedure HandleOther(Ref: RecordRef)
    var
        Input: Record "NB VW Other";
    begin
        Input.Id := 1;
        Input.Category := 7;
        Ref.GetTable(Input);
    end;
}

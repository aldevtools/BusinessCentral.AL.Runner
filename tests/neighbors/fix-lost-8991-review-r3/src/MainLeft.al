// The frames that hold main's left handles (recordref_variant.rs `MainLeft`, `take_back`): nested `var` procedures, an
// error caught after a hand-back, and a `var` subscriber's write-back to its publisher between two subscribers. Each cell
// ends in GetTable on a by-value event argument's copy, which keeps main's answer.

codeunit 50100 "NB VWR3 50100"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure NestedInnerHopReopenThenRaise()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR3 50100";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Outer(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Outer(var Ref: RecordRef)
    begin
        Inner(Ref);
        OnPair(Ref);
    end;

    local procedure Inner(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50100", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        X.GetTable(Input);
    end;
}


codeunit 50101 "NB VWR3 50101"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure NestedInnerHopThenRaise()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR3 50101";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Outer(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Outer(var Ref: RecordRef)
    begin
        Inner(Ref);
        OnPair(Ref);
    end;

    local procedure Inner(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50101", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        X.GetTable(Input);
    end;
}


codeunit 50102 "NB VWR3 50102"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure NestedOuterHopReopenInnerReopenThenRaise()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR3 50102";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Outer(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Outer(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        Inner(Ref);
        OnPair(Ref);
    end;

    local procedure Inner(var Ref: RecordRef)
    begin
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50102", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        X.GetTable(Input);
    end;
}


codeunit 50103 "NB VWR3 50103"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure NestedOuterHopReopenInnerHopRaise()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR3 50103";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        Outer(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure Outer(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
        Inner(Ref);
    end;

    local procedure Inner(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        OnPair(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50103", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        X.GetTable(Input);
    end;
}


codeunit 50104 "NB VWR3 50104"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure CaughtErrorAfterHopThenRaise()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR3 50104";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        asserterror FailAfterTouch(Ref);
        OnPair(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    local procedure FailAfterTouch(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        Error('Stop after the hand-back.');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50104", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        X.GetTable(Input);
    end;
}


codeunit 50105 "NB VWR3 50105"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure TwoVarSubscribersSecondReopensHopsRaises()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VWR3 50105";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnVar(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPair(X: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50105", 'OnPair', '', false, false)]
    local procedure HandlePair(X: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        X.GetTable(Input);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVar(var Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50105", 'OnVar', '', false, false)]
    local procedure FirstVar(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VWR3 50105", 'OnVar', '', false, false)]
    local procedure SecondVar(var Ref: RecordRef)
    begin
        Ref.Close();
        Ref.Open(Database::"NB VW Row");
        Lib.Touch(Ref);
        OnPair(Ref);
    end;
}

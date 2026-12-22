// An assigned alias of the caller's RecordRef holds the buffer too: BC gives it the new row (probe VarChainEventGetTableAssignedAliasOfCaller), a buffer of its own would not: refused.
codeunit 50012 "NB VW AliasOfSourceRefused"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure AliasOfSourceRefused()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Alias: RecordRef;
        Handler: Codeunit "NB VW AliasOfSourceRefused";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Alias := Ref;
        BindSubscription(Handler);
        OuterVar(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Alias.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarReplace(var Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VW AliasOfSourceRefused", 'OnVarReplace', '', false, false)]
    local procedure ReplaceVar(var Ref: RecordRef)
    var
        Input: Record "NB VW Row";
    begin
        Ref.SetTable(Input);
        Input.Category := 7;
        Input.SetRange(Id, 2);
        Ref.GetTable(Input);
    end;

    local procedure OuterVar(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        OnVarReplace(Ref);
    end;
}

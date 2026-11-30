// The same chain, the caller's RecordRef unfiltered (probe VarChainEventGetTableUnfilteredSeenByCaller).
codeunit 50011 "NB VW Unfiltered"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure Unfiltered()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VW Unfiltered";
    begin
        Lib.Initialize();
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OuterVar(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(1).Value) + '/' + Format(Ref.Field(2).Value) + '/' + Ref.GetFilters(), '1/7/Id: 2');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarReplace(var Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VW Unfiltered", 'OnVarReplace', '', false, false)]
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

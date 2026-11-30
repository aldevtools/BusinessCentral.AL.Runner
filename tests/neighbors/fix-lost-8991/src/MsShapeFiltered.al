// The Microsoft shape of issue 8991: a filtered RecordRef through nested var procedures to a var event subscriber (probe VarChainEventGetTableFilteredSeenByCaller).
codeunit 50010 "NB VW MsShapeFiltered"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure MsShapeFiltered()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Handler: Codeunit "NB VW MsShapeFiltered";
    begin
        Lib.Initialize();
        Row.SetFilter(Id, '1|2');
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OuterVar(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(1).Value) + '/' + Format(Ref.Field(2).Value) + '/' + Ref.GetFilters() + '/' + Format(Ref.Count()), '1/7/Id: 2/1');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarReplace(var Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VW MsShapeFiltered", 'OnVarReplace', '', false, false)]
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

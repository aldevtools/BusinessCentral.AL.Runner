// A FieldRef of the caller's RecordRef holds the buffer: another holder, refused.
codeunit 50013 "NB VW FieldRefHeldRefused"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure FieldRefHeldRefused()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        FRef: FieldRef;
        Handler: Codeunit "NB VW FieldRefHeldRefused";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        FRef := Ref.Field(2);
        BindSubscription(Handler);
        OuterVar(Ref);
        UnbindSubscription(Handler);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarReplace(var Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB VW FieldRefHeldRefused", 'OnVarReplace', '', false, false)]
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

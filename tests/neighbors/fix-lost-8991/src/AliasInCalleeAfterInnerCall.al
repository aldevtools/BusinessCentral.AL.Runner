// GetTable on an assigned alias in a var callee after an inner var call (probe AliasGetTableInVarCalleeAfterInnerVarCall).
codeunit 50014 "NB VW AliasAfterInner"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure AliasInCalleeAfterInnerCall()
    var
        Row: Record "NB VW Row";
        Original: RecordRef;
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Original.GetTable(Row);
        Alias := Original;
        GetTableAfterInnerCall(Alias);
        Lib.Expect(Format(Original.Field(2).Value) + '/' + Format(Alias.Field(2).Value), '7/7');
    end;

    local procedure GetTableAfterInnerCall(var Ref: RecordRef)
    var
        Row: Record "NB VW Row";
    begin
        Lib.Touch(Ref);
        Row.Id := 1;
        Row.Category := 7;
        Ref.GetTable(Row);
    end;
}

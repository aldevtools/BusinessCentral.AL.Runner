// One RecordRef handed back by a var call into a local, then GetTable at the top level, no other holder: main's path, not flagged.
codeunit 50020 "NB VW SingleHandleTopLevel"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure SingleHandleTopLevel()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Lib.Touch(Ref);
        Row.Category := 7;
        Row.SetCurrentKey(Category);
        Ref.GetTable(Row);
        Lib.Expect(Format(Ref.Field(2).Value) + '/' + Format(Ref.CurrentKeyIndex()), '7/2');
    end;
}

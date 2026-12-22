// GetTable with a temporary Record after a var write-back: not in the gate, main's path.
codeunit 50018 "NB VW TemporarySource"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure TemporarySource()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Temp: Record "NB VW Row" temporary;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Lib.Touch(Ref);
        Temp.Id := 1;
        Temp.Category := 7;
        Ref.GetTable(Temp);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

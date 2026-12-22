// GetTable with a Record of another table after a var write-back: not in the gate, main's path.
codeunit 50019 "NB VW OtherTableSource"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure OtherTableSource()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Other: Record "NB VW Other";
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Lib.Touch(Ref);
        Other.Id := 1;
        Other.Category := 7;
        Ref.GetTable(Other);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

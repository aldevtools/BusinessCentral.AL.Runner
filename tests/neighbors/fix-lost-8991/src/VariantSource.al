// GetTable with a Variant after a var write-back: not in the gate, main's path.
codeunit 50017 "NB VW VariantSource"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure VariantSource()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        V: Variant;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Lib.Touch(Ref);
        Row.Category := 7;
        V := Row;
        Ref.GetTable(V);
        Lib.Expect(Format(Ref.Field(2).Value), '7');
    end;
}

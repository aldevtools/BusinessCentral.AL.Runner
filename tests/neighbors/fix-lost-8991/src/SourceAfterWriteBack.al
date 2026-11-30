// The source of an assigned pair handed back by a var call into a local (the var chain has ended), then GetTable on it: main's path (a buffer of its own), so the alias keeps its row; BC gives the alias the new row (probe SourceGetTableAssignedAliasNoVarControl): a gap of main, issue 9747.
codeunit 50016 "NB VW SourceAfterWriteBack"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure SourceAfterWriteBack()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Alias := Ref;
        Lib.Touch(Ref);
        Row.Category := 7;
        Ref.GetTable(Row);
        Lib.Expect(Format(Alias.Field(2).Value), '7');
    end;
}

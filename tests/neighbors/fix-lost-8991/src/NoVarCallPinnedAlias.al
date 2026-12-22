// Control without a var call: the pinned alias rule, unflagged (TestRecordRefGetTableAlias GetTableUpdatesAnAssignedAliasOfTheSameTable).
codeunit 50021 "NB VW NoVarCallPinnedAlias"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure NoVarCallPinnedAlias()
    var
        Row: Record "NB VW Row";
        Original: RecordRef;
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Original.GetTable(Row);
        Alias := Original;
        Row.Category := 7;
        Alias.GetTable(Row);
        Lib.Expect(Format(Original.Field(2).Value), '7');
    end;
}

// The original of an assigned pair handed back by a var call, then GetTable on the alias: the pinned alias rule (both read the
// new row, TestRecordRefGetTableAlias GetTableUpdatesAnAssignedAliasOfTheSameTable), flagged because a var write-back handed
// the original back. Main's write-back copy ended the pair: the original kept its row.
codeunit 50023 "NB VW OriginalHandedBack"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure OriginalHandedBackAliasGetTable()
    var
        Row: Record "NB VW Row";
        Original: RecordRef;
        Alias: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Original.GetTable(Row);
        Alias := Original;
        Lib.Touch(Original);
        Row.Id := 1;
        Row.Category := 7;
        Alias.GetTable(Row);
        Lib.Expect(Format(Original.Field(2).Value), '7');
    end;
}

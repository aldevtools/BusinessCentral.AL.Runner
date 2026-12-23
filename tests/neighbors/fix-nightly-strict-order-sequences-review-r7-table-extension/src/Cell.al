// Review round 7: a refused codeunit between an insert-only Disabled codeunit and the reader. On the branch our run
// does not take it inserts a row, and the OnAfterInsert trigger of a table extension of this app to Microsoft's table "Change Log Entry" takes a number.
// The reader keeps main's answer.
table 53980 "NR7C Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 53980 "NR7C Log Ext" extends "Change Log Entry"
{
    trigger OnAfterInsert()
    begin
        NumberSequence.Next('NR7C-S');
    end;
}

codeunit 53981 "NR7C Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR7C-K', 'v');
        NumberSequence.Insert('NR7C-S', 100, 1);
        Commit();
    end;
}

codeunit 53982 "NR7C Inserts A Row"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsWhenNoKey()
    var
        Row: Record "NR7C Row";
    begin
        if not IsolatedStorage.Contains('NR7C-K') then
            Row.Insert();
    end;
}

codeunit 53983 "NR7C Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedWriter()
    begin
        if NumberSequence.Next('NR7C-S') <> 100 then
            Error('wrong');
    end;
}

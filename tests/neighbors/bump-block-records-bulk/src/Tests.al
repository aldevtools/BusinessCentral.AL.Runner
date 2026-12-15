// The bulk row record in the layout of the review of PR 10793 round 4 (HIGH 3): the table's extension in its own app, one more
// extension and the subscriber in apps of their own, and a test app that depends on the table's app only. Measured on BC
// 27.5, 28.5 and 29.0 (local matrix, layouts g1, g9, g10 against g0): the row's current key is the primary key, in every layout.
codeunit 52810 "NB BLK Tests"
{
    Subtype = Test;

    [Test]
    procedure ModifyAll_TestDependsOnTableOnly_RowKeyStored()
    var
        Row: Record "NB BLK Bulk";
        Log: Codeunit "NB BLK Log";
        Expected: Text;
    begin
        Row."No." := 1;
        Row.Name := 'a';
        Row.Insert(false);
        Row."No." := 2;
        Row.Name := 'b';
        Row.Insert(false);
        Row.Reset();
        Row.SetCurrentKey(Name);
        Row.SetRange("No.", 1, 100);
        Log.Reset();
        Row.ModifyAll(Qty, 5, true);
        Row.Reset();
        Row.Get(2);
        if Row.Note <> 'rk=No.|xk=No.' then
            Error('stored %1, log %2', Row.Note, Log.Taken());
    end;
}

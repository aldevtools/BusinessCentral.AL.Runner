// Each read here is of the buffer's own row, written in another form. BC answers it like "NB RR Own" (corpus PR 2938).
// These forms answer clean, as on main; "NB RR Own" is flagged.
table 60003 "NB Two"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Qty; Integer) { }
    }
    keys { key(PK; "No.", "Line No.") { Clustered = true; } }
}

codeunit 60111 "NB RR RecordId"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RepeatableReadGetOwnRowByRecordId()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::RepeatableRead;
        R.Get(Row.RecordId);
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60112 "NB RR Lower Case"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RepeatableReadGetOwnRowInLowerCase()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::RepeatableRead;
        R.Get('a');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60113 "NB RR Short Key"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RepeatableReadGetOwnRowWithASecondKeyValueLeftOut()
    var
        Old: Record "NB Two";
        Row: Record "NB Two";
        Other: Record "NB Two";
        R: Record "NB Two";
    begin
        Old.DeleteAll();
        Old."No." := 'A';
        Old.Insert();
        Commit();
        Row.Get('A', 0);
        Row.Qty := 1;
        Row.Modify();
        Commit();
        Other.Get('A', 0);
        Other.Qty := 5;
        Other.Modify();
        Commit();
        R.ReadIsolation := IsolationLevel::RepeatableRead;
        R.Get('A');
        Row.Qty := 7;
        asserterror begin
            Row.Modify();
            Error('WRITTEN');
        end;
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('expected DB:RecordChanged, got %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;
}

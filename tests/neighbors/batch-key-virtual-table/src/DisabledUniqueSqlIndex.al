// A disabled unique key that also declares SQLIndex: a stored record accepts repeated values and a temporary one refuses them
// (BC cells: corpus PR 2781, "LT Key SqlIndex Writes").
table 50143 "KP Disabled Unique Sql"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { }
        key(U; A) { Unique = true; Enabled = false; SQLIndex = A; }
    }
}

codeunit 50108 "KP Disabled Unique Sql"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Stored_WritesRepeatTheValues()
    var
        Rec: Record "KP Disabled Unique Sql";
    begin
        Rec."Entry No." := 1;
        Rec.A := 7;
        Rec.Insert();
        Rec."Entry No." := 2;
        if not Rec.Insert() then
            Error('Insert');
        Rec."Entry No." := 3;
        Rec.A := 8;
        Rec.Insert();
        Rec.A := 7;
        if not Rec.Modify() then
            Error('Modify');
        if not Rec.Rename(4) then
            Error('Rename');
        Rec.SetRange(A, 7);
        if Rec.Count() <> 3 then
            Error('rows %1', Rec.Count());
    end;

    [Test]
    procedure Temporary_InsertRefusesTheValues()
    var
        Rec: Record "KP Disabled Unique Sql" temporary;
    begin
        Rec."Entry No." := 1;
        Rec.A := 7;
        Rec.Insert();
        Rec."Entry No." := 2;
        if Rec.Insert() then
            Error('the duplicate was stored');
    end;
}

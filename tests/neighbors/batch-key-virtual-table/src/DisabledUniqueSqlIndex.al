// A disabled unique key that also declares SQLIndex: KeyRef.Active reads false (corpus PR 2781). No probe measures its
// unique check on a write, so the write is checked as for an enabled key.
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
    procedure Insert_DuplicateOfADisabledSqlIndexKey()
    var
        Rec: Record "KP Disabled Unique Sql";
    begin
        Rec."Entry No." := 1;
        Rec.A := 7;
        Rec.Insert();
        Rec."Entry No." := 2;
        if Rec.Insert() then
            Error('the duplicate was stored')
        else
            Error('the duplicate was refused');
    end;
}

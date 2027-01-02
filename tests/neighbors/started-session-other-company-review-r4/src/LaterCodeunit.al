// A codeunit under Disabled isolation stores an empty ApplicationArea(), of which BC answers another value (issue 12841), in a
// committed row; a later codeunit starts a session in another company. Default order mode: no single instance moves.
table 50120 "NB LC Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; PK; Integer) { }
        field(2; Stored; Text[250]) { }
    }
    keys { key(PK; PK) { } }
}

codeunit 50120 "NB LC Nothing"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50121 "NB LC Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Stores_The_Area()
    var
        Row: Record "NB LC Row";
    begin
        Row.PK := 1;
        Row.Stored := CopyStr(ApplicationArea(), 1, 250);
        Row.Insert();
        Commit();
    end;
}

codeunit 50122 "NB LC Starts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts_In_A_Later_Codeunit()
    var
        Row: Record "NB LC Row";
        Id: Integer;
    begin
        Row.Get(1);
        Commit();
        if not StartSession(Id, Codeunit::"NB LC Nothing", 'NB Other Co') then
            Error('not started');
    end;
}

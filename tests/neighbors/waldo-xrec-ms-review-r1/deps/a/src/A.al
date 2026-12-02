// Stand-ins, published as "Microsoft", for three tables of corpus PR 1829 (XRecMsTablesTests.al): table ids 36, 37 and
// 27, with no code. The log keeps the tags in the order the triggers ran.

table 36 "NXR Hdr"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 37 "NXR Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

table 27 "NXR Item"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 36 "NXR Log"
{
    SingleInstance = true;
    var
        Lines: Text;

    procedure Add(T: Text)
    begin
        Lines += T + ',';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure Reset()
    begin
        Lines := '';
    end;
}

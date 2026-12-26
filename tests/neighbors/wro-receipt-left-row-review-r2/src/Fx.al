table 50100 "P2 Line"
{
    fields
    {
        field(1; "Document No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(4; "No."; Code[20]) { }
        field(5; "Planned Receipt Date"; Date) { }
        field(6; Tag; Code[10]) { }
        field(7; Amount; Decimal) { }
    }
    keys { key(PK; "Document No.", "Line No.") { Clustered = true; } }
}
table 50101 "P2 Other"
{
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}
codeunit 50102 "P2 Log"
{
    SingleInstance = true;
    var
        Buffer: Text;
    procedure Add(Token: Text)
    begin
        if Buffer <> '' then
            Buffer += ' ';
        Buffer += Token;
    end;
    procedure Take() Result: Text
    begin
        Result := Buffer;
        Buffer := '';
    end;
}

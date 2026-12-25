table 50100 "LT WR2 Line"
{
    fields
    {
        field(1; "Document No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(6; Tag; Code[10]) { }
        field(7; Amount; Decimal) { }
    }
    keys { key(PK; "Document No.", "Line No.") { Clustered = true; } }
}

codeunit 50100 "LT WR2 Log"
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

table 50100 "NB Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Content; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

interface "NB Calc"
{
    procedure Calc(): Integer;
}

codeunit 50100 "NB Impl" implements "NB Calc"
{
    procedure Calc(): Integer
    begin
        exit(7);
    end;
}

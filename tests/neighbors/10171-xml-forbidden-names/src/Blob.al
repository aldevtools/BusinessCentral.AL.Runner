codeunit 69984 "XFN Blob"
{
    var
        Row: Record "XFN Row";

    procedure CreateOutStream(var S: OutStream)
    begin
        Row.Data.CreateOutStream(S);
    end;

    procedure CreateOutStream(var S: OutStream; Encoding: TextEncoding)
    begin
        Row.Data.CreateOutStream(S, Encoding);
    end;

    procedure Size(): Integer
    begin
        exit(Row.Data.Length());
    end;

    procedure CreateInStream(var S: InStream)
    begin
        Row.Data.CreateInStream(S);
    end;
}

table 69984 "XFN Row"
{
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

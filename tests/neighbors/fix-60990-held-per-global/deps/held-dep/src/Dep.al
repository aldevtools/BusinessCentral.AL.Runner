// A table, and a SingleInstance log codeunit whose globals `Lines` and `Hits` the main app's extension triggers write;
// its globals `Aux` and `Seen` no trigger writes.

codeunit 51130 "NHM Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Hits: Integer;
        Aux: Text;
        Seen: Integer;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
        Hits += 1;
    end;

    procedure GetLines(): Text
    begin
        exit(Lines);
    end;

    procedure GetHits(): Integer
    begin
        exit(Hits);
    end;

    procedure SetAux(NewAux: Text)
    begin
        Aux := NewAux;
    end;

    procedure GetAux(): Text
    begin
        exit(Aux);
    end;

    procedure GetSeen(): Integer
    begin
        exit(Seen);
    end;
}

table 51131 "NHM Own"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

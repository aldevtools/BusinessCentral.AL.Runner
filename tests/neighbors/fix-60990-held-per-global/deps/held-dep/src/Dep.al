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

// A second log whose globals the extension triggers of "NHM Own2" write with the value the global already held (a blank
// xRec into an empty text, a Clear of an empty text) or in different triggers; `Never` and `Quiet` no trigger writes.
codeunit 51132 "NHM Log2"
{
    SingleInstance = true;

    var
        AfterInsert: Text;
        BeforeInsert: Text;
        BeforeDelete: Text;
        Cleared: Text;
        Never: Text;
        Count: Integer;
        Quiet: Integer;

    procedure SetBeforeInsert(Value: Text)
    begin
        BeforeInsert := Value;
    end;

    procedure SetAfterInsert(Value: Text)
    begin
        AfterInsert := Value;
    end;

    procedure SetBeforeDelete(Value: Text)
    begin
        BeforeDelete := Value;
    end;

    procedure ResetCleared(Unused: Text)
    begin
        Clear(Cleared);
    end;

    procedure AddZero(Value: Text)
    begin
        Count += StrLen(Value);
    end;

    procedure GetBeforeInsert(): Text
    begin
        exit(BeforeInsert);
    end;

    procedure GetAfterInsert(): Text
    begin
        exit(AfterInsert);
    end;

    procedure GetBeforeDelete(): Text
    begin
        exit(BeforeDelete);
    end;

    procedure GetCleared(): Text
    begin
        exit(Cleared);
    end;

    procedure GetNever(): Text
    begin
        exit(Never);
    end;

    procedure GetCount(): Integer
    begin
        exit(Count);
    end;

    procedure GetQuiet(): Integer
    begin
        exit(Quiet);
    end;
}

table 51133 "NHM Own2"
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

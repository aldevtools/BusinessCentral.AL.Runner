// The log of the neighbors: what each row's OnDelete or delete subscriber saw.
codeunit 70800 "NDC Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;
}

// Its own OnDelete logs the row, then (Mode 1) sets Rec's view to its own row, which ends a DeleteAll(true) of AL code on
// a Record variable (corpus PR 2032 DeleteAllTrue_SetRangeOwnRowInFirst_EndsLoop), or (Mode 2) sets Rec's load
// fields.
table 70801 "NDC Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Mode; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "NDC Log";
    begin
        Log.Add(Format("Entry No."));
        if Mode = 1 then
            SetRange("Entry No.", "Entry No.");
        if Mode = 2 then
            SetLoadFields(Mode);
    end;
}

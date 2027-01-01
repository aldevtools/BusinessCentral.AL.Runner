// Each row notes what OnModify found in Rec and xRec.
table 50100 "RC Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Amount; Decimal) { }
        field(4; Seen; Text[100]) { }
        field(5; Twice; Decimal) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    begin
        Seen := xRec.Name + '>' + Name;
    end;
}

// The same with a Blob: such a buffer is copied at once.
table 50101 "RC Blob Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Body; Blob) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 50102 "RC Callees"
{
    procedure RenameByValue(Row: Record "RC Row"): Text
    begin
        Row.Name := 'callee';
        exit(Row.Name);
    end;

    procedure RenameByVar(var Row: Record "RC Row")
    begin
        Row.Name := 'callee';
    end;

    procedure RenameTwoCopies(First: Record "RC Row"; Second: Record "RC Row"): Text
    begin
        First.Name := 'first';
        Second.Amount := 7;
        exit(First.Name + Format(First.Amount, 0, 9) + Second.Name + Format(Second.Amount, 0, 9));
    end;

    procedure RenameVariant(Value: Variant): Text
    var
        Row: Record "RC Row";
    begin
        Row := Value;
        Row.Name := 'variant';
        exit(Row.Name);
    end;
}

codeunit 50103 "RC Failing Run"
{
    TableNo = "RC Row";

    trigger OnRun()
    begin
        Rec.Name := 'run';
        Error('on purpose');
    end;
}

// Holds a copy of a record between calls.
codeunit 50104 "RC Holder"
{
    SingleInstance = true;

    var
        Held: array[2] of Record "RC Row";

    procedure Hold(Row: Record "RC Row")
    begin
        Held[1] := Row;
        Held[2] := Held[1];
        Held[2].Name := 'second';
    end;

    procedure Names(): Text
    begin
        exit(Held[1].Name + ',' + Held[2].Name);
    end;
}

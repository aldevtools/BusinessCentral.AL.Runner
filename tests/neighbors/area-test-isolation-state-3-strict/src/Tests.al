// Review round 1 (MED 1): in the sequential strict run a later codeunit that can read what a stopped codeunit could have
// changed is flagged (`strict_taint.rs`). OnRun writes carry to the later codeunits under every isolation
// (codeunits/run-onrun/RqIsolationModes.al:357-369).
table 97910 "NBS Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 97916 "NBS Other Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 97911 "NBS Refuse"
{
    procedure Stop()
    var
        D: Date;
    begin
        // A closing date plus 2 is refused mid-run by the runner (closing_date_days.rs); BC returns a date.
        D := ClosingDate(DMY2Date(31, 12, 2025));
        D := D + 2;
    end;
}

// Its OnRun adds the row the later codeunits look for; it runs to its end.
codeunit 97912 "NBS Seed"
{
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "NBS Row";
    begin
        Row.K := 1;
        Row.Insert();
    end;

    [Test]
    procedure Seeds()
    begin
    end;
}

// Its OnRun is stopped, then empties another table and truncates: BC removed the row (record/crud/TruncateGuards.al:148).
codeunit 97913 "NBS Truncate Stopped"
{
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "NBS Row";
        Other: Record "NBS Other Row";
        Stop: Codeunit "NBS Refuse";
    begin
        Stop.Stop();
        Other.DeleteAll();
        Row.Truncate();
    end;

    [Test]
    procedure NeverRuns()
    begin
    end;
}

// Finds the seeded row: passes on main, fails on BC (the Truncate before it removed the row).
codeunit 97914 "NBS After Truncate"
{
    Subtype = Test;

    [Test]
    procedure FindsTheSeededRow()
    var
        Row: Record "NBS Row";
    begin
        if not Row.Get(1) then
            Error('the seeded row is gone');
    end;
}

// Reads no table: main's result.
codeunit 97915 "NBS Reads Nothing"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}

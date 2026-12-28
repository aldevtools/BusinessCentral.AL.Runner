// Neighbors of the rule "a locking read changes nothing for a write through a stale buffer" (al-runner issue 12180). Rows
// that no cell measures answer as on main; rows main refused and a cell measures differ (differences.tsv). A few measured
// rows answer as on main too: main had their answer already.
table 60000 "NB Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 60001 "NB Side"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 60002 "NB Help"
{
    // Two Commits: the buffer's own Modify, then another variable's Modify.
    procedure MakeStale(var Row: Record "NB Row")
    var
        Old: Record "NB Row";
        Other: Record "NB Row";
        S: Record "NB Side";
    begin
        Old.DeleteAll();
        S.DeleteAll();
        S."No." := 'S';
        S.Insert();
        Old.Init();
        Old."No." := 'B';
        Old.Insert();
        Old.Init();
        Old."No." := 'A';
        Old.Insert();
        Commit();
        Row.Get('A');
        Row.Qty := 1;
        Row.Modify();
        Commit();
        Other.Get('A');
        Other.Qty := 5;
        Other.Modify();
        Commit();
    end;

    procedure Finish(var Row: Record "NB Row"; Expected: Text)
    begin
        Row.Note := 'mine';
        asserterror begin
            Row.Modify();
            Error('WRITTEN');
        end;
        Check(Expected);
    end;

    procedure FinishDelete(var Row: Record "NB Row"; Expected: Text)
    begin
        asserterror begin
            Row.Delete();
            Error('DELETED');
        end;
        Check(Expected);
    end;

    local procedure Check(Expected: Text)
    begin
        if (GetLastErrorCode() <> Expected) and (GetLastErrorText() <> Expected) then
            Error('expected %1, got %2: %3', Expected, GetLastErrorCode(), GetLastErrorText());
    end;

    procedure ReadOwnRow()
    var
        R: Record "NB Row";
    begin
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.Get('A');
    end;
}

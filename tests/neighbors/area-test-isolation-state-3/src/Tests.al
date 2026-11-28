table 97890 "NB Reach Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 97891 "NB Refuse"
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

// A test adds a row; the next test truncates the table and is stopped; the last test reads the table.
codeunit 97892 "NB Truncate Then Read"
{
    Subtype = Test;

    [Test]
    procedure InsertsARow()
    var
        Row: Record "NB Reach Row";
    begin
        Row.K := 1;
        Row.Insert();
    end;

    [Test]
    procedure TruncateThenStopped()
    var
        Row: Record "NB Reach Row";
        Stop: Codeunit "NB Refuse";
    begin
        Row.Truncate();
        Stop.Stop();
    end;

    [Test]
    procedure ReadsTheTruncatedTable()
    var
        Row: Record "NB Reach Row";
    begin
        if Row.FindFirst() then
            Error('the row is still there');
    end;
}

// An earlier test inserts a row and is stopped; the later test reads the table through a RecordRef only.
codeunit 97893 "NB Insert Then RecordRef Read"
{
    Subtype = Test;

    [Test]
    procedure InsertThenStopped()
    var
        Row: Record "NB Reach Row";
        Stop: Codeunit "NB Refuse";
    begin
        Row.K := 2;
        Row.Insert();
        Stop.Stop();
    end;

    [Test]
    procedure ReadsThroughARecordRef()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NB Reach Row");
        if not Ref.FindFirst() then
            Error('no row');
    end;
}

// The same stopped write; the later test reads no table and fails: its failure stays trusted (main's result).
codeunit 97894 "NB Insert Then No Read"
{
    Subtype = Test;

    [Test]
    procedure InsertThenStopped()
    var
        Row: Record "NB Reach Row";
        Stop: Codeunit "NB Refuse";
    begin
        Row.K := 3;
        Row.Insert();
        Stop.Stop();
    end;

    [Test]
    procedure ReadsNothingAndFails()
    begin
        Error('fails on its own');
    end;
}

// An earlier test adds a record link and is stopped; the later test reads the Record Link table.
codeunit 97895 "NB Link Then Read"
{
    Subtype = Test;

    [Test]
    procedure AddLinkThenStopped()
    var
        Row: Record "NB Reach Row";
        Stop: Codeunit "NB Refuse";
    begin
        Row.K := 4;
        Row.AddLink('https://example.invalid/');
        Stop.Stop();
    end;

    [Test]
    procedure ReadsTheRecordLinkTable()
    var
        Link: Record "Record Link";
    begin
        if Link.IsEmpty() then
            Error('no link');
    end;
}

// An earlier test reads the Record Link table only (HasLinks) and is stopped; the later test reads it: no write.
codeunit 97896 "NB HasLinks Then Read"
{
    Subtype = Test;

    [Test]
    procedure HasLinksThenStopped()
    var
        Row: Record "NB Reach Row";
        Stop: Codeunit "NB Refuse";
    begin
        if Row.HasLinks() then;
        Stop.Stop();
    end;

    [Test]
    procedure ReadsTheRecordLinkTable()
    var
        Link: Record "Record Link";
    begin
        if Link.IsEmpty() then
            Error('no link');
    end;
}

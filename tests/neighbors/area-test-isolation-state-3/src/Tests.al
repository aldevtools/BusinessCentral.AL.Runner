table 97890 "NB Reach Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 97891 "NB Refuse"
{
    procedure Stop()
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
    begin
        Client.Get('https://example.invalid/', Response);
    end;
}

// An earlier test truncates the table and is stopped; the later test reads the table and fails.
codeunit 97892 "NB Truncate Then Read"
{
    Subtype = Test;

    [Test]
    procedure TruncateThenStopped()
    var
        Row: Record "NB Reach Row";
        Stop: Codeunit "NB Refuse";
    begin
        Row.K := 1;
        Row.Insert();
        Row.Truncate();
        Stop.Stop();
    end;

    [Test]
    procedure ReadsTheTruncatedTable()
    var
        Row: Record "NB Reach Row";
    begin
        Row.FindFirst();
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
        if Ref.FindFirst() then
            Error('a row is there');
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

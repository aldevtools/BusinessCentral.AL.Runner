table 78640 "Nb JsonDt Plain"
{
    fields { field(1; "Entry No."; Integer) { } field(2; "DateTime Field"; DateTime) { } }
    keys { key(PK; "Entry No.") { } }
}

table 78641 "Nb JsonDt Blob"
{
    fields { field(1; "Entry No."; Integer) { } field(2; "DateTime Field"; DateTime) { } field(3; "Blob Field"; Blob) { } }
    keys { key(PK; "Entry No.") { } }
}

codeunit 78640 "Nb JsonDt Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadMidnightNoZone()
    begin
        Check('0001-01-01T00:00:00', 'dt= 0DT');
    end;

    [Test]
    procedure ReadMidnightPinnedZ()
    begin
        Check('0001-01-01T00:00:00Z', 'dt= 0DT');
    end;

    [Test]
    procedure ReadUnderflowWraps()
    begin
        Check('0001-01-01T00:00:00+02:00', 'dt=0001-01-01T22:00:00Z');
    end;

    [Test]
    procedure ReadSecondDay()
    begin
        Check('0001-01-02T00:00:00', 'dt=0000-01-01T00:00:00Z');
    end;

    [Test]
    procedure ReadOffsetBeyond14Hours()
    begin
        Check('0001-01-01T00:00:00+15:00', 'dt=x');
    end;

    [Test]
    procedure ReadOrdinary()
    begin
        Check('2024-01-02T00:00:00', 'dt=2024-01-02T00:00:00Z');
    end;

    [Test]
    procedure ReadDateOnly()
    begin
        Check('0001-01-01', 'dt=x');
    end;

    [Test]
    procedure EvaluateMidnightText()
    var
        D: DateTime;
    begin
        if not Evaluate(D, '0001-01-01T00:00:00', 9) then
            Error('not read');
        if D <> 0DT then
            Error('dt=%1', Format(D, 0, 9));
    end;

    [Test]
    procedure InsertEarlyBlobTable()
    var
        R: Record "Nb JsonDt Blob";
    begin
        R."Entry No." := 1;
        R."DateTime Field" := CreateDateTime(DMY2Date(3, 1, 1), 000000T);
        asserterror R.Insert(false);
    end;

    [Test]
    procedure InsertTrueEarlyBlobTable()
    var
        R: Record "Nb JsonDt Blob";
    begin
        R."Entry No." := 2;
        R."DateTime Field" := CreateDateTime(DMY2Date(3, 1, 1), 000000T);
        asserterror R.Insert(true);
    end;

    [Test]
    procedure InsertEarlyPlainTable()
    var
        R: Record "Nb JsonDt Plain";
    begin
        R."Entry No." := 3;
        R."DateTime Field" := CreateDateTime(DMY2Date(3, 1, 1), 000000T);
        asserterror R.Insert(false);
    end;

    [Test]
    procedure InsertUnmeasuredEarlyValue()
    var
        R: Record "Nb JsonDt Blob";
    begin
        R."Entry No." := 4;
        R."DateTime Field" := CreateDateTime(DMY2Date(4, 1, 1), 000000T);
        asserterror R.Insert(false);
    end;

    [Test]
    procedure InsertEarlyWithBlobContent()
    var
        R: Record "Nb JsonDt Blob";
        S: OutStream;
    begin
        R."Entry No." := 5;
        R."Blob Field".CreateOutStream(S);
        S.WriteText('x');
        R."DateTime Field" := CreateDateTime(DMY2Date(3, 1, 1), 000000T);
        asserterror R.Insert(false);
    end;

    [Test]
    procedure ModifyEarlyBlobTable()
    var
        R: Record "Nb JsonDt Blob";
    begin
        R."Entry No." := 6;
        R.Insert(false);
        R."DateTime Field" := CreateDateTime(DMY2Date(3, 1, 1), 000000T);
        asserterror R.Modify(false);
    end;

    local procedure Check(JsonText: Text; Expected: Text)
    var
        V: JsonValue;
        D: DateTime;
        Got: Text;
    begin
        V.ReadFrom('"' + JsonText + '"');
        D := V.AsDateTime();
        if D = 0DT then
            Got := 'dt= 0DT'
        else
            Got := 'dt=' + Format(D, 0, 9);
        if Got <> Expected then
            Error('%1', Got);
    end;
}

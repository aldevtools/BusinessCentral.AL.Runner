// The session-culture shapes of ADR-012 amendment 2026-12-08 in a culture no probe measured, run with `flags.txt`
// (`--culture fr-FR`). Every filter and format-string cell refuses with the typed refusal naming the builtin and the
// culture, so each test is reported not run.
table 50960 "NSCF Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; KeyNo; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; WorkDate; Date) { }
    }

    keys
    {
        key(PK; KeyNo) { Clustered = true; }
    }
}

codeunit 50961 "NSCF Neighbors"
{
    Subtype = Test;

    [Test]
    procedure SetFilter_Decimal()
    var
        R: Record "NSCF Entry";
    begin
        R.SetFilter(Amount, '>20.5');
    end;

    [Test]
    procedure GetFilter_Decimal()
    var
        R: Record "NSCF Entry";
    begin
        R.GetFilter(Amount);
    end;

    [Test]
    procedure SetFilter_Date()
    var
        R: Record "NSCF Entry";
    begin
        R.SetFilter(WorkDate, '01/04/2024');
    end;

    [Test]
    procedure GetFilter_Date()
    var
        R: Record "NSCF Entry";
    begin
        R.GetFilter(WorkDate);
    end;

    [Test]
    procedure Record_SetView()
    var
        R: Record "NSCF Entry";
    begin
        R.SetView('VERSION(1) SORTING(KeyNo) WHERE(Amount=FILTER(>20.5))');
    end;

    [Test]
    procedure RecordRef_SetView()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NSCF Entry");
        RR.SetView('VERSION(1) SORTING(KeyNo) WHERE(Amount=FILTER(>20.5))');
    end;

    [Test]
    procedure FieldRef_SetFilter()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NSCF Entry");
        RR.Field(2).SetFilter('>20.5');
    end;

    [Test]
    procedure Format_String()
    begin
        Format(13.5671, 0, '<@5,1@>');
    end;
}

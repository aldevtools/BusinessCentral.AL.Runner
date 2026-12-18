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
        field(4; Ok; Boolean) { }
        field(5; StatusEnum; Enum "NSCF Status") { }
    }

    keys
    {
        key(PK; KeyNo) { Clustered = true; }
    }
}

// A member's caption (`Brouillon`) and another member's name that spell the same: the filter parser takes the
// caption before the name, and only a culture a probe measured may serve that ordering.
enum 50962 "NSCF Status"
{
    Extensible = false;

    value(0; Draft)
    {
        Caption = 'Brouillon';
    }
    value(1; Brouillon)
    {
        Caption = 'Brouillon';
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

    local procedure SeedDecimal()
    var
        R: Record "NSCF Entry";
    begin
        R.Init();
        R.KeyNo := 1;
        R.Amount := 1;
        R.Insert();
        R.Init();
        R.KeyNo := 2;
        R.Amount := 2;
        R.Insert();
    end;

    // A comma threshold with a row on each side: no probe measured the fr-FR Decimal filter text, so the head refuses.
    [Test]
    procedure SetFilter_Decimal_Comma()
    var
        R: Record "NSCF Entry";
    begin
        SeedDecimal();
        R.SetFilter(Amount, '>1,5');
    end;

    // A point threshold with a row on each side.
    [Test]
    procedure SetFilter_Decimal_Point()
    var
        R: Record "NSCF Entry";
    begin
        SeedDecimal();
        R.SetFilter(Amount, '>1.5');
    end;

    // A French caption that spells a plain member's name: the caption-first ordering is unmeasured, so the head refuses.
    [Test]
    procedure Enum_Filter_FrenchCaption()
    var
        R: Record "NSCF Entry";
    begin
        R.SetFilter("StatusEnum", 'Brouillon');
    end;

    // A Boolean filter in the session's own language (French).
    [Test]
    procedure Boolean_Filter_StartupLanguage()
    var
        R: Record "NSCF Entry";
    begin
        R.SetFilter(Ok, 'Oui');
    end;

    // A Boolean filter after AL set the measured German language in a culture no probe measured.
    [Test]
    procedure Boolean_Filter_Language1031()
    var
        R: Record "NSCF Entry";
    begin
        GlobalLanguage(1031);
        R.SetFilter(Ok, 'Ja');
    end;
}

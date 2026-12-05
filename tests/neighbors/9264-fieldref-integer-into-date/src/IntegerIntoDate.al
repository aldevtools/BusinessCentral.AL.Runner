// The shapes next to FieldRef.Value(X) and FieldRef.Value := X with X the Integer 1 on a Date field (al-runner issue 9264).
// Corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:152-374) measured it, typed, in nine record states of a non-temporary record,
// and corpus PR 1629 (merged at 778b8fc1, FvcTemporalIntoNumberPlaces.al:832-938) on a fresh RecordRef.Open: from BC 28 the
// date-format error of '1', the field unchanged. Head gives it on BC 28 and 29, flagged with fieldref-value-integer-into-date;
// BC 27 keeps main's conversion error on every test. Same_ tests: shapes main answers and head keeps. Unmeasured_ tests: shapes
// the probes did not measure in every record state (other values, a Variant, a temporary record, other calls, types and
// fields), which refuse on both.
table 50330 "FND Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; D; Date) { }
        field(3; T; Time) { }
        field(4; Dt; DateTime) { }
        field(5; DFilter; Date) { FieldClass = FlowFilter; }
        field(6; DFlow; Date) { FieldClass = FlowField; CalcFormula = max("FND Row".D); }
        field(7; N; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

// Only the InsertedRow, FetchedRow and FoundRow tests write rows, into a table of their own, so no other test reads a table a refused test wrote.
table 50332 "FND Inserted Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; D; Date) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50333 "FND Lib"
{
    procedure DateRef(var RR: RecordRef): FieldRef
    begin
        RR.Open(Database::"FND Row");
        exit(RR.Field(2));
    end;

    procedure DateText(T: Text): Text
    begin
        exit(StrSubstNo('The format of the Date ''%1'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''.', T));
    end;

    // From BC 28 the error is `Want`; BC 27 raises the conversion error of the value's .NET type instead (corpus PR 1629,
    // FvcTemporalIntoNumberPlaces.al:847-855), so every test also compares main and head on BC 27.
    procedure Expect(Want: Text)
    begin
        if GetLastErrorText() = Want then
            exit;
        if GetLastErrorText().StartsWith('Unable to convert from Microsoft.Dynamics.Nav.Runtime.Nav') and GetLastErrorText().EndsWith(' to System.DateTime.') then
            exit;
        Error('got [%1], want [%2]', GetLastErrorText(), Want);
    end;

    // The failed write leaves the field unchanged (FvcIntegerIntoDateRecordStates.al `_after` readings).
    procedure ExpectAfter(var FR: FieldRef; Want: Text)
    begin
        if Format(FR.Value, 0, 9) <> Want then
            Error('after: got [%1], want [%2]', Format(FR.Value, 0, 9), Want);
    end;
}

codeunit 50331 "FND Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    // The issue's repro: FR.Value(I), I the Integer 1.
    [Test]
    procedure Int1_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 1;
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Int1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    // A literal is a typed Integer too.
    [Test]
    procedure Literal1_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        FR := Lib.DateRef(RR);
        asserterror FR.Value(1);
        Lib.Expect(Lib.DateText('1'));
    end;

    // No asserterror: the error ends the test (head fails it with BC's text, main refuses it).
    [Test]
    procedure Int1_Plain()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 1;
        FR.Value := I;
    end;

    // The record states of corpus PR 1979 and others next to them: the rule does not tell them apart.
    [Test]
    procedure Int1_InsertedRow()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        Row.K := 1;
        Row.D := 20260115D;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
        Lib.ExpectAfter(FR, '2026-01-15');
    end;

    [Test]
    procedure Int1_GetTableFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Int1_GetTableVariantFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        I: Integer;
    begin
        V := Row;
        RR.GetTable(V);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Int1_GetTableVariantOpenRef()
    var
        Opened: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        I: Integer;
    begin
        Opened.Open(Database::"FND Row");
        V := Opened;
        RR.GetTable(V);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Int1_Duplicate()
    var
        Opened: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        Opened.Open(Database::"FND Row");
        RR := Opened.Duplicate();
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Int1_FoundRow()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        Row.K := 2;
        Row.Insert();
        RR.Open(Database::"FND Inserted Row");
        RR.FindFirst();
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Int1_OtherFieldWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        RR.Field(1).Value := 7;
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Int1_SameFieldWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        FR.Value := 20260115D;
        I := 1;
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('1'));
        Lib.ExpectAfter(FR, '2026-01-15');
    end;

    [Test]
    procedure Int1_GetTableInit()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        Row.Init();
        RR.GetTable(Row);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
        Lib.ExpectAfter(FR, '');
    end;

    [Test]
    procedure Int1_GetTableSet()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        Row.N := 7;
        RR.GetTable(Row);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Int1_FetchedRow()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        Row.K := 3;
        Row.Insert();
        Fetched.Get(3);
        RR.GetTable(Fetched);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    // Corpus PR 1629 measured 0, 31 and a Variant on a fresh RecordRef.Open only, and the rule does not tell record states
    // apart: refused on both. Refused tests come after the served ones, so no served test runs after a refused step.
    [Test]
    procedure Unmeasured_Int0_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 0;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('0'));
    end;

    [Test]
    procedure Unmeasured_Int31_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 31;
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('31'));
    end;

    [Test]
    procedure Unmeasured_VariantInt1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        FR := Lib.DateRef(RR);
        V := 1;
        asserterror FR.Value := V;
        Lib.Expect(Lib.DateText('1'));
    end;

    // Corpus PR 1979 measured a typed Integer in a non-temporary record only: a Variant and a temporary record refuse on both.
    [Test]
    procedure Unmeasured_VariantInt1_GetTableFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        V := 1;
        asserterror FR.Value(V);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_TemporaryOpen()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row", true);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_TemporaryRecord()
    var
        TempRow: Record "FND Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.GetTable(TempRow);
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    // Values and calls the probes did not measure in every record state: refused on both.
    [Test]
    procedure Unmeasured_Int2_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 2;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('2'));
    end;

    [Test]
    procedure Unmeasured_Int30_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 30;
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('30'));
    end;

    [Test]
    procedure Unmeasured_Int1_Validate()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 1;
        asserterror FR.Validate(I);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_BigInt1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: BigInteger;
    begin
        FR := Lib.DateRef(RR);
        B := 1;
        asserterror FR.Value := B;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Decimal1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        D: Decimal;
    begin
        FR := Lib.DateRef(RR);
        D := 1;
        asserterror FR.Value := D;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_IntoTime()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(3);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect('The value "1" can''t be evaluated into type Time.');
    end;

    [Test]
    procedure Unmeasured_Int1_IntoDateTime()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(4);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect('The value "1" can''t be evaluated into type DateTime.');
    end;

    // The probe's Date field is a Normal one.
    [Test]
    procedure Unmeasured_Int1_FlowFilterField()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(5);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_FlowField()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(6);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_German()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 1;
        GlobalLanguage(1031);
        asserterror FR.Value := I;
        GlobalLanguage(1033);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_RecordValidateVariant1()
    var
        Row: Record "FND Row";
        V: Variant;
    begin
        V := 1;
        asserterror Row.Validate(D, V);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Text1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        FR := Lib.DateRef(RR);
        asserterror FR.Value := '1';
        Lib.Expect(Lib.DateText('1'));
    end;
}

// Main's answers, kept. A codeunit of their own: a pass in a codeunit where main refused a test before is flagged on main.
codeunit 50334 "FND Same Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [Test]
    procedure Same_Int32_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 32;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('32'));
    end;

    [Test]
    procedure Same_IntMinus1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := -1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('-1'));
    end;

    [Test]
    procedure Same_Int1_SetRange()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := Lib.DateRef(RR);
        I := 1;
        asserterror FR.SetRange(I);
        Lib.Expect(Lib.DateText('1'));
    end;
}

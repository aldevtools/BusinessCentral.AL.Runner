// The shapes next to FieldRef.Value(X) and FieldRef.Value := X with X an Integer of 0, 1 or 31 on a Date field (al-runner
// issue 9264). Corpus PR 1629 (merged at 778b8fc1, FvcTemporalIntoNumberPlaces.al:832-938) measured those values, typed and in a
// Variant: from BC 28 the date-format error of the value's text. Head gives it on BC 28 and 29, flagged with
// fieldref-value-integer-into-date; BC 27 keeps main's answer on every test. Same_ tests: shapes main answers and head keeps.
// Unmeasured_ tests: shapes the probe did not measure or the runtime cannot tell from a measured one, which refuse on both.
table 50330 "FND Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; D; Date) { }
        field(3; T; Time) { }
        field(4; Dt; DateTime) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50331 "FND Tests"
{
    Subtype = Test;

    local procedure DateRef(var RR: RecordRef): FieldRef
    begin
        RR.Open(Database::"FND Row");
        exit(RR.Field(2));
    end;

    local procedure DateText(T: Text): Text
    begin
        exit(StrSubstNo('The format of the Date ''%1'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''.', T));
    end;

    local procedure Expect(Want: Text)
    begin
        if GetLastErrorText() <> Want then
            Error('got [%1], want [%2]', GetLastErrorText(), Want);
    end;

    // The issue's repro: FR.Value(I), I the Integer 1.
    [Test]
    procedure Int1_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 1;
        asserterror FR.Value(I);
        Expect(DateText('1'));
    end;

    [Test]
    procedure Int1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 1;
        asserterror FR.Value := I;
        Expect(DateText('1'));
    end;

    [Test]
    procedure Int0_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 0;
        asserterror FR.Value := I;
        Expect(DateText('0'));
    end;

    [Test]
    procedure Int31_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 31;
        asserterror FR.Value(I);
        Expect(DateText('31'));
    end;

    // A literal is a typed Integer too.
    [Test]
    procedure Literal1_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        FR := DateRef(RR);
        asserterror FR.Value(1);
        Expect(DateText('1'));
    end;

    [Test]
    procedure VariantInt1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        FR := DateRef(RR);
        V := 1;
        asserterror FR.Value := V;
        Expect(DateText('1'));
    end;

    // No asserterror: the error ends the test (head fails it with BC's text, main refuses it).
    [Test]
    procedure Int1_Plain()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 1;
        FR.Value := I;
    end;

    // The record behind the FieldRef holds an inserted row: the conversion does not read the row.
    [Test]
    procedure Int1_InsertedRow_Assign()
    var
        Row: Record "FND Row";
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
        Expect(DateText('1'));
    end;

    // Main's answers, kept.
    [Test]
    procedure Same_Int32_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 32;
        asserterror FR.Value := I;
        Expect(DateText('32'));
    end;

    [Test]
    procedure Same_IntMinus1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := -1;
        asserterror FR.Value := I;
        Expect(DateText('-1'));
    end;

    [Test]
    procedure Unmeasured_Text1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        FR := DateRef(RR);
        asserterror FR.Value := '1';
        Expect(DateText('1'));
    end;

    [Test]
    procedure Same_Int1_SetRange()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 1;
        asserterror FR.SetRange(I);
        Expect(DateText('1'));
    end;

    // Values and calls the probe did not measure, or measured typed only (the runtime does not tell a typed value from a
    // Variant holding it): refused on both.
    [Test]
    procedure Unmeasured_Int2_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 2;
        asserterror FR.Value := I;
        Expect(DateText('2'));
    end;

    [Test]
    procedure Unmeasured_Int30_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 30;
        asserterror FR.Value(I);
        Expect(DateText('30'));
    end;

    [Test]
    procedure Unmeasured_Int1_Validate()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 1;
        asserterror FR.Validate(I);
        Expect(DateText('1'));
    end;

    [Test]
    procedure Unmeasured_BigInt1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: BigInteger;
    begin
        FR := DateRef(RR);
        B := 1;
        asserterror FR.Value := B;
        Expect(DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Decimal1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        D: Decimal;
    begin
        FR := DateRef(RR);
        D := 1;
        asserterror FR.Value := D;
        Expect(DateText('1'));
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
        Expect('The value "1" can''t be evaluated into type Time.');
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
        Expect('The value "1" can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Unmeasured_Int1_German()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        FR := DateRef(RR);
        I := 1;
        GlobalLanguage(1031);
        asserterror FR.Value := I;
        GlobalLanguage(1033);
        Expect(DateText('1'));
    end;

    [Test]
    procedure Unmeasured_RecordValidateVariant1()
    var
        Row: Record "FND Row";
        V: Variant;
    begin
        V := 1;
        asserterror Row.Validate(D, V);
        Expect(DateText('1'));
    end;
}

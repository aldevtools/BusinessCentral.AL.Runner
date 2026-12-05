// The shapes next to FieldRef.Value(X) and FieldRef.Value := X with X an Integer on a Date field (al-runner issue 9264).
// Corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:152-374) measured the Integer 1, typed, in nine record states, and corpus
// PR 1629 (merged at 778b8fc1, FvcTemporalIntoNumberPlaces.al:832-856, :860-884, :888-915, :919-938) 0, 1 and 31, typed and in
// a Variant, on a RecordRef.Open: from BC 28 the date-format error of the value, the field unchanged. Both write in a
// TryFunction the routine that built the record state passed its FieldRef to by var, as the tests here do. Head gives the
// error on BC 28 and 29, flagged with fieldref-value-integer-into-date; BC 27 keeps main's conversion error on every test.
// Unmeasured_ tests: one shape of each group no cell measured (other record states and ways to the write, other values,
// calls, types and fields), which refuse on both. Same_ tests: shapes main answers and head keeps.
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

// Only the tests that insert write rows, into a table of their own, so no other test reads a table a refused test wrote.
table 50332 "FND Inserted Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; D; Date) { }
        field(3; N; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

// A table with a field of a kind the probes' table has not.
table 50335 "FND Blob Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; D; Date) { }
        field(3; B; Blob) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

// A table whose key is the Date field.
table 50336 "FND Date Key Row"
{
    fields
    {
        field(1; D; Date) { }
        field(2; N; Integer) { }
    }
    keys { key(PK; D) { Clustered = true; } }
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

    // The TryFunction failed with `Want` and left the field at `After` (FvcIntegerIntoDateRecordStates.al `_try`, the error
    // and `_after` readings).
    procedure Check(Ok: Boolean; Want: Text; var FR: FieldRef; After: Text)
    begin
        if Ok then
            Error('no error, want [%1]', Want);
        Expect(Want);
        if Format(FR.Value, 0, 9) <> After then
            Error('after: got [%1], want [%2]', Format(FR.Value, 0, 9), After);
    end;
}

codeunit 50331 "FND Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";
        GRow: Record "FND Row";

    // The cells' TryFunctions (FvcIntegerIntoDateRecordStates.al:39-47, FvcTemporalIntoNumberPlaces.al:694-702, :787-795).
    [TryFunction]
    local procedure TryInt(var FR: FieldRef; Call: Text; X: Integer)
    begin
        case Call of
            'value':
                FR.Value(X);
            'assign':
                FR.Value := X;
        end;
    end;

    [TryFunction]
    local procedure TryVar(var FR: FieldRef; Call: Text; X: Variant)
    begin
        case Call of
            'value':
                FR.Value(X);
            'assign':
                FR.Value := X;
        end;
    end;

    // The issue's repro on a fresh RecordRef.Open (FvcIntegerIntoDateRecordStates.al:70-71 `control`).
    [Test]
    procedure Int1_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'value', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // A literal is a typed Integer too.
    [Test]
    procedure Literal1_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Lib.Check(TryLiteral(FR), Lib.DateText('1'), FR, '');
    end;

    // Corpus PR 1629 closes and opens again before each call (FvcTemporalIntoNumberPlaces.al:715-720).
    [Test]
    procedure Int1_Reopen()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        RR.Close();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // 0, 31 and a Variant on a fresh RecordRef.Open (FvcTemporalIntoNumberPlaces.al:832-938).
    [Test]
    procedure Int0_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 0), Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure Int31_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'value', 31), Lib.DateText('31'), FR, '');
    end;

    [Test]
    procedure VariantInt1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        V := 1;
        Lib.Check(TryVar(FR, 'assign', V), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure VariantInt0_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        V := 0;
        Lib.Check(TryVar(FR, 'value', V), Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure VariantInt31_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        V := 31;
        Lib.Check(TryVar(FR, 'assign', V), Lib.DateText('31'), FR, '');
    end;

    // The other record states of corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:72-115).
    [Test]
    procedure Int1_GetTableFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_GetTableVariantFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        V := Row;
        RR.GetTable(V);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_GetTableInit()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.Init();
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'value', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_GetTableSet()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.N := 7;
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'value', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_InsertedRow()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_FetchedRow()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        Fetched.Get(1);
        RR.GetTable(Fetched);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_OtherFieldWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := 7;
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_SameFieldWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(2);
        Other.Value := 20260115D;
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'value', 1), Lib.DateText('1'), FR, '2026-01-15');
    end;

    // One shape of each group no cell measured: refused on both. Refused tests come after the served ones, so no served test
    // runs after a refused step. A temporary record.
    [Test]
    procedure Unmeasured_Int1_TemporaryOpen()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row", true);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_TemporaryRecord()
    var
        TempRow: Record "FND Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.GetTable(TempRow);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // Another company argument.
    [Test]
    procedure Unmeasured_Int1_OtherCompany()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row", false, CompanyName());
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // A RecordRef method between.
    [Test]
    procedure Unmeasured_Int1_RecordRefMethodBetween()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.DeleteAll();
        Row.K := 2;
        Row.Insert();
        RR.Open(Database::"FND Inserted Row");
        RR.FindFirst();
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // Another field than 1979 wrote first: the key.
    [Test]
    procedure Unmeasured_Int1_KeyFieldWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(1);
        Other.Value := 7;
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // A second write before.
    [Test]
    procedure Unmeasured_Int1_TwoFieldsWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := 7;
        Other.Value := 8;
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // A RecordRef handle copied or made from another.
    [Test]
    procedure Unmeasured_Int1_Duplicate()
    var
        Opened: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
    begin
        Opened.Open(Database::"FND Row");
        RR := Opened.Duplicate();
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_RecordRefAssigned()
    var
        Opened: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
    begin
        Opened.Open(Database::"FND Row");
        RR := Opened;
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_GetTableVariantOpenRef()
    var
        Opened: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        Opened.Open(Database::"FND Row");
        V := Opened;
        RR.GetTable(V);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_FieldRefCopied()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(2);
        FR := Other;
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // A GetTable of a Record in another state.
    [Test]
    procedure Unmeasured_Int1_GetTableFiltered()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.SetRange(N, 7);
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_GetTableModified()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        Row.N := 3;
        Row.Modify();
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_GetTableGlobal()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.GetTable(GRow);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_GetTableVarParam()
    var
        Row: Record "FND Row";
    begin
        GetTableOfParam(Row);
    end;

    [Test]
    procedure Unmeasured_Int1_GetTableDateAssigned()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.D := 20260115D;
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '2026-01-15');
    end;

    // A KeyRef or Record method, or Clear, between the Field and the write.
    [Test]
    procedure Unmeasured_Int1_KeyRefBetween()
    var
        Other: RecordRef;
        KR: KeyRef;
        RR: RecordRef;
        FR: FieldRef;
    begin
        Other.Open(Database::"FND Row");
        KR := Other.KeyIndex(1);
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        if KR.FieldCount() = 0 then;
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_RecordMethodBetween()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        if Row.IsEmpty() then;
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // A table of another shape.
    [Test]
    procedure Unmeasured_Int1_BlobTable()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Blob Row");
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_DateKey()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Date Key Row");
        FR := RR.Field(1);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    // A write the cells did not make: in the frame that opened, through a FieldRef passed by value, in a callee that is
    // no TryFunction, after RR.Field ran in a callee, through a RecordRef passed to a procedure.
    [Test]
    procedure Unmeasured_Int1_SameFrame()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := 1;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_ByValueFieldRef()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryByValue(FR, 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_NotTry()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror WriteVar(FR, 1);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_FieldInCallee()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        FR := Lib.DateRef(RR);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_RecordRefParam()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"FND Row");
        asserterror WriteThrough(RR);
        Lib.Expect(Lib.DateText('1'));
    end;

    // Values and calls no cell measured in that state.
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
        Lib.Check(TryVar(FR, 'assign', V), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int0_GetTableFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 0), Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int2_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 2), Lib.DateText('2'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int30_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'value', 30), Lib.DateText('30'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_Validate()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Check(TryValidate(FR), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_BigInt1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: BigInteger;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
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
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        D := 1;
        asserterror FR.Value := D;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_IntoTime()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(3);
        Lib.Check(TryInt(FR, 'assign', 1), 'The value "1" can''t be evaluated into type Time.', FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_IntoDateTime()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(4);
        Lib.Check(TryInt(FR, 'assign', 1), 'The value "1" can''t be evaluated into type DateTime.', FR, '');
    end;

    // The probe's Date field is a Normal one.
    [Test]
    procedure Unmeasured_Int1_FlowFilterField()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(5);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_FlowField()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(6);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_German()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        GlobalLanguage(1031);
        Ok := TryInt(FR, 'assign', 1);
        GlobalLanguage(1033);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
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
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := '1';
        Lib.Expect(Lib.DateText('1'));
    end;

    // A value whose static type is no Integer: the value of another FieldRef, a FieldRef, Validate with a FieldRef.
    [Test]
    procedure Unmeasured_FieldRefValue_Assign()
    var
        Src: RecordRef;
        SrcF: FieldRef;
        RR: RecordRef;
        FR: FieldRef;
    begin
        Src.Open(Database::"FND Row");
        SrcF := Src.Field(7);
        SrcF.Value := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := SrcF.Value;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_FieldRef_Assign()
    var
        Src: RecordRef;
        SrcF: FieldRef;
        RR: RecordRef;
        FR: FieldRef;
    begin
        Src.Open(Database::"FND Row");
        SrcF := Src.Field(7);
        SrcF.Value := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := SrcF;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_FieldRef_Validate()
    var
        Src: RecordRef;
        SrcF: FieldRef;
        RR: RecordRef;
        FR: FieldRef;
    begin
        Src.Open(Database::"FND Row");
        SrcF := Src.Field(7);
        SrcF.Value := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Validate(SrcF);
        Lib.Expect(Lib.DateText('1'));
    end;

    [TryFunction]
    local procedure TryLiteral(var FR: FieldRef)
    begin
        FR.Value(1);
    end;

    [TryFunction]
    local procedure TryValidate(var FR: FieldRef)
    begin
        FR.Validate(1);
    end;

    [TryFunction]
    local procedure TryByValue(FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    local procedure WriteVar(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    local procedure GetTableOfParam(var Row: Record "FND Row")
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        Lib.Check(TryInt(FR, 'assign', 1), Lib.DateText('1'), FR, '');
    end;

    local procedure WriteThrough(RR: RecordRef)
    var
        FR: FieldRef;
    begin
        FR := RR.Field(2);
        FR.Value := 1;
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

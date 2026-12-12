// The shapes next to FieldRef.Value(X) and FieldRef.Value := X with X an Integer on a Date field (al-runner issue 9264).
// Corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:152-374) measured the Integer 1, typed, in nine record states, and corpus
// PR 1629 (merged at 778b8fc1, FvcTemporalIntoNumberPlaces.al:832-856, :860-884, :888-915, :919-938) 0, 1 and 31, typed and in
// a Variant, on a RecordRef.Open: from BC 28 the date-format error of the value, the field unchanged. Both write in a
// TryFunction the routine that built the record state passed its FieldRef to by var, after `FR := RR.Field(n);
// ClearLastError();`, as the tests here do. Corpus PR 1984 (FvcIntegerIntoDateAssertError.al:42-293) measured the issue's own
// statements: 0, 1 and 31, typed and in a Variant, as an asserterror in the test method right after RR.Field on a fresh
// RecordRef.Open. Corpus PR 2088 (merged at 245ca3a4, FvcOptionMemberVariantIntoDate.al:121-397) measured a Variant filled
// with an Option member constant, the record's (V := Row.O::B) or a local option's (V := LocalO::B): it holds the Integer 1
// and its write gives the same answers (OptionMember_ tests). Corpus PR 2097 (merged as c44561ee,
// FvcVariantIntegerSourcesIntoDate.al, observe run 48495340149, assert run 48504322887) measured nine other sources of the
// Integer (a typed Integer, an expression, a stored field, a procedure result, FieldRef.Value, Row.O::A, a Variant reassigned
// after an Option or inside the TryFunction): each writes as the Integer does (Reached_Variant tests). Corpus PR 2099
// (merged as 3dab68aa, FvcVariantIntegerSourcesIntoDate2.al, observe run 48511532335, assert run 48528383985) measured five
// more the same way: a Variant copied from a Variant, List.Get, Dictionary.Get, JsonValue.AsInteger and Date - Date. Corpus
// PR 2112 (merged as 96e19e10, FvcVariantIntegerSourcesIntoDate3.al:167-1223, observe run 48624570516, assert run
// 48645143061) six more, each in both frames and by both calls: Time - Time, Byte + 0, Byte * 1, Char + 0, a Variant
// returned by a procedure and one filled through a var parameter; DateTime - DateTime holds a Duration there, whose write
// keeps main's answer (Same_VariantDateTimeDifference_ tests). Head gives
// the error on BC 28 and 29, typed and in a Variant, flagged with fieldref-value-integer-into-date; BC 27 keeps main's
// conversion error on every test. A Variant that holds no Integer (Same_Variant tests) keeps main's answer.
// Step_ tests mirror corpus PR 2021 (FvcIntegerIntoDateSteps.al:65-607 at 9cc33b52): six steps between the Open and the
// write, each by := X in a used TryFunction and under asserterror, and by Value(X) under asserterror. State_ tests mirror
// the six RecordRef states of corpus PR 2084. Reached_ tests:
// shapes no cell ran whose facts at the write (value, receiver, field, record kind, frame) are measured ones: another record
// state, a builtin, a call, a commit or a rollback between the steps, a first write by another form, a helper codeunit, a
// table trigger; head serves them by those facts. Unmeasured_ tests: one shape of each group of facts no cell measured
// (frames, more than one trap, receivers, values, calls, types, fields, record kinds, sessions), which refuse on both. Same_ tests: shapes main answers and head keeps.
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
        field(8; O; Option) { OptionMembers = A,B,C; }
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

// The cells' steps inside a table trigger, a place no cell has.
table 50337 "FND Trigger Row"
{
    fields
    {
        field(1; K; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryW(FR, 1);
    end;

    [TryFunction]
    local procedure TryW(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
}

// The cells' frames inside the OnRun of a Codeunit.Run whose result is used: a second trap no cell has.
codeunit 50338 "FND Run Lone"
{
    trigger OnRun()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(I);
    end;
}

codeunit 50339 "FND Run Try"
{
    trigger OnRun()
    var
        Lib: Codeunit "FND Lib";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := Lib.TryW(FR, 1);
    end;
}

codeunit 50333 "FND Lib"
{
    procedure DateRef(var RR: RecordRef): FieldRef
    begin
        RR.Open(Database::"FND Row");
        exit(RR.Field(2));
    end;

    procedure Noop()
    begin
    end;

    // The cells' TryFunction, declared by another codeunit.
    [TryFunction]
    procedure TryW(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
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

    // The write of a Variant whose Format is `T` failed with one of the two answers corpus PR 2112 asserts, text and code
    // together (FvcVariantIntegerSourcesIntoDate3.al:219-225 for an Integer, :381-387 for a Duration): from BC 28 the
    // date-format error of `T` (Evaluate:Conversion), on BC 27 the conversion error of `NavType` (Conversion); and the field
    // stays blank. This app is compiled once for every major and gets no BC<n>PLUS symbol, so it accepts either pair; which
    // major gives which is checked by the Rust tests and by the 2112 file run as an app.
    procedure ExpectWrite(T: Text; NavType: Text; var FR: FieldRef)
    var
        Want: Text;
    begin
        if GetLastErrorCode() = 'Evaluate:Conversion' then
            Want := DateText(T)
        else
            if GetLastErrorCode() = 'Conversion' then
                Want := StrSubstNo('Unable to convert from Microsoft.Dynamics.Nav.Runtime.%1 to System.DateTime.', NavType)
            else
                Error('code: got [%1]', GetLastErrorCode());
        if GetLastErrorText() <> Want then
            Error('got [%1] (%2), want [%3]', GetLastErrorText(), GetLastErrorCode(), Want);
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;
}

codeunit 50331 "FND Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";
        GRow: Record "FND Row";
        GRR: RecordRef;
        GI: Integer;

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

    // The cells' way on a fresh RecordRef.Open (FvcIntegerIntoDateRecordStates.al:70-71 `control`, :116-119). The issue's own
    // statements, an asserterror in the frame that opened, are I_IssueRepro_ValueCall and I_IssueRepro_Assign below.
    [Test]
    procedure Int1_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // Corpus PR 1629 closes and opens again before each call (FvcTemporalIntoNumberPlaces.al:715-720).
    [Test]
    procedure Int1_Reopen()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        RR.Close();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // 0, 31 and a Variant on a fresh RecordRef.Open (FvcTemporalIntoNumberPlaces.al:832-938).
    [Test]
    procedure Int0_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 0);
        Lib.Check(Ok, Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure Int31_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 31);
        Lib.Check(Ok, Lib.DateText('31'), FR, '');
    end;

    [Test]
    procedure VariantInt1_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        V := 1;
        ClearLastError();
        Ok := TryVar(FR, 'assign', V);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure VariantInt0_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        V := 0;
        ClearLastError();
        Ok := TryVar(FR, 'value', V);
        Lib.Check(Ok, Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure VariantInt31_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        V := 31;
        ClearLastError();
        Ok := TryVar(FR, 'assign', V);
        Lib.Check(Ok, Lib.DateText('31'), FR, '');
    end;

    // The other record states of corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:72-115).
    [Test]
    procedure Int1_GetTableFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_GetTableInit()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.Init();
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_GetTableSet()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.N := 7;
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_InsertedRow()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_FetchedRow()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        Fetched.Get(1);
        RR.GetTable(Fetched);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_OtherFieldWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := 7;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_SameFieldWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(2);
        Other.Value := 20260115D;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-01-15');
    end;

    // A variable assignment between the steps is no builtin and no call: a RecordRef or FieldRef handle copied, a
    // field of the Record a GetTable copied. Served as the state the builtins built.
    [Test]
    procedure Int1_RecordRefAssigned()
    var
        Opened: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Opened.Open(Database::"FND Row");
        RR := Opened;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_FieldRefCopied()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(2);
        FR := Other;
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_FieldRefThroughVariant()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        V := RR.Field(2);
        FR := V;
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Int1_RowAssignedAfterGetTable()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.GetTable(Row);
        Row.N := 5;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // A GetTable of a local Variant that holds a never-used Record (FvcIntegerIntoDateRecordStates.al:74-78 `gettable_var`).
    [Test]
    procedure Int1_GetTableVariantFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        V := Row;
        RR.GetTable(V);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // The issue's own statements: the asserterror write in the test method that opened the RecordRef, with nothing between
    // RR.Field and the write (corpus PR 1984, FvcIntegerIntoDateAssertError.al:42-66).
    [Test]
    procedure I_IssueRepro_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure I_IssueRepro_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure VariantInt31_AssertErrorAssign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        V := 31;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.Expect(Lib.DateText('31'));
    end;

    // The same as a test of its own; Reached_Int1_TestMethodCalledAsHelper calls it as a procedure.
    [Test]
    procedure Int1_HelperTestMethod()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        I := 1;
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('1'));
    end;

    // One shape of each group no cell measured: refused on both. Refused tests come after the served ones, so no served test
    // runs after a refused step. A temporary record.
    [Test]
    procedure Unmeasured_Int1_TemporaryOpen()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row", true);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_TemporaryRecord()
    var
        TempRow: Record "FND Row" temporary;
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.GetTable(TempRow);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // The session's own company named as the company argument.
    [Test]
    procedure Reached_Int1_SessionCompanyName()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row", false, CompanyName());
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // A RecordRef method between.
    [Test]
    procedure Reached_Int1_RecordRefMethodBetween()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 2;
        Row.Insert();
        RR.Open(Database::"FND Inserted Row");
        RR.FindFirst();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // Another field than 1979 wrote first: the key.
    [Test]
    procedure Reached_Int1_KeyFieldWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(1);
        Other.Value := 7;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // A second write before.
    [Test]
    procedure Reached_Int1_TwoFieldsWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := 7;
        Other.Value := 8;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // A RecordRef handle copied or made from another.
    [Test]
    procedure Reached_Int1_Duplicate()
    var
        Opened: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Opened.Open(Database::"FND Row");
        RR := Opened.Duplicate();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_GetTableVariantOpenRef()
    var
        Opened: RecordRef;
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        Opened.Open(Database::"FND Row");
        V := Opened;
        RR.GetTable(V);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // A GetTable of a Record in another state.
    [Test]
    procedure Reached_Int1_GetTableFiltered()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.SetRange(N, 7);
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_GetTableModified()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        Row.N := 3;
        Row.Modify();
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_GetTableGlobal()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.GetTable(GRow);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_GetTableVarParam()
    var
        Row: Record "FND Row";
    begin
        GetTableOfParam(Row);
    end;

    [Test]
    procedure Reached_Int1_GetTableDateAssigned()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.D := 20260115D;
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-01-15');
    end;

    // A KeyRef or Record method, or Clear, between the Field and the write.
    [Test]
    procedure Reached_Int1_KeyRefBetween()
    var
        Other: RecordRef;
        KR: KeyRef;
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Other.Open(Database::"FND Row");
        KR := Other.KeyIndex(1);
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        if KR.FieldCount() = 0 then;
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_RecordMethodBetween()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        if Row.IsEmpty() then;
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // A table of another shape.
    [Test]
    procedure Reached_Int1_BlobTable()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Blob Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_DateKey()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Date Key Row");
        FR := RR.Field(1);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // A write the cells did not make: through a FieldRef passed by value or a local copy, in a callee that is no
    // TryFunction, after RR.Field ran in a callee, through a RecordRef passed to a procedure.
    [Test]
    procedure Unmeasured_Int1_ByValueFieldRef()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryByValue(FR, 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_LocalCopyInTry()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryLocalCopy(FR, 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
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

    // The six RecordRef states of corpus PR 2084 (FvcIntegerIntoDateRecordStates.al:160-222 at e8d2b4d5), each with
    // FR.Value(1) and FR.Value := 1 in a used TryFunction. Head serves five of them; the temporary RecordRef keeps main's
    // refusal (the write cannot tell it from a temporary Record handed to GetTable, which no cell measured).
    [Test]
    procedure State_FindFirst_Value()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.N := 7;
        Row.Insert();
        RR.Open(Database::"FND Inserted Row");
        RR.FindFirst();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_FindFirst_Assign()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.N := 7;
        Row.Insert();
        RR.Open(Database::"FND Inserted Row");
        RR.FindFirst();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_GetRecordId_Value()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.N := 7;
        Row.Insert();
        Id := Row.RecordId();
        RR.Open(Database::"FND Inserted Row");
        RR.Get(Id);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_GetRecordId_Assign()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.N := 7;
        Row.Insert();
        Id := Row.RecordId();
        RR.Open(Database::"FND Inserted Row");
        RR.Get(Id);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_Init_Value()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Inserted Row");
        RR.Init();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_Init_Assign()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Inserted Row");
        RR.Init();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_FieldRefIdInsert_Value()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        RR.Open(Database::"FND Inserted Row");
        Other := RR.Field(1);
        Other.Value := 1;
        RR.Insert();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_FieldRefIdInsert_Assign()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        RR.Open(Database::"FND Inserted Row");
        Other := RR.Field(1);
        Other.Value := 1;
        RR.Insert();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_Temporary_Value()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Inserted Row", true);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_Temporary_Assign()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Inserted Row", true);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure State_StoredDate_Value()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.D := 20260115D;
        Row.Insert();
        Fetched.Get(1);
        RR.GetTable(Fetched);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-01-15');
    end;

    [Test]
    procedure State_StoredDate_Assign()
    var
        Row: Record "FND Inserted Row";
        Fetched: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Id: RecordId;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.D := 20260115D;
        Row.Insert();
        Fetched.Get(1);
        RR.GetTable(Fetched);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-01-15');
    end;

    [Test]
    procedure Reached_Int1_FieldInCallee()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        FR := Lib.DateRef(RR);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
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

    // A builtin, a call or a rollback between RR.Field and the write, or the TryFunction called another way.
    [Test]
    procedure Reached_Int1_CommitBetween()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Commit();
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_InsertedThenCommit()
    var
        Row: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Insert();
        RR.GetTable(Row);
        Commit();
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_OtherCodeunitCallBetween()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Lib.Noop();
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_AssertErrorBetween()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror Error('x');
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_InsertRolledBackBetween()
    var
        Row: Record "FND Row";
        Row2: Record "FND Inserted Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        asserterror begin
            Row2.K := 9;
            Row2.Insert();
            Error('x');
        end;
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_GlobalLanguageSetBack()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        GlobalLanguage(1031);
        GlobalLanguage(1033);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_CallInsideTry()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryCallFirst(FR, 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_TryResultUnused()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        asserterror TryInt(FR, 'assign', 1);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Reached_Int1_TryInOtherCodeunit()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := Lib.TryW(FR, 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // The used TryFunction's write in a table's OnInsert trigger; the trigger keeps the error as the last one.
    [Test]
    procedure Reached_Int1_InTableTrigger()
    var
        Row: Record "FND Trigger Row";
    begin
        Row.K := 1;
        Row.Insert(true);
        Lib.Expect(Lib.DateText('1'));
    end;

    // A first write the cells do not make (they write the literal 7 or 20260115D by :=, FvcIntegerIntoDateRecordStates.al:104-115).
    [Test]
    procedure Reached_Int1_FirstWriteBoolean()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := true;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_FirstWriteBigInteger()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        B: BigInteger;
        Ok: Boolean;
    begin
        B := 7;
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := B;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_FirstWriteVariant()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        W: Variant;
        Ok: Boolean;
    begin
        W := 7;
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := W;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int1_FirstWriteDateVariant()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        W: Variant;
        Ok: Boolean;
    begin
        W := 20260115D;
        RR.Open(Database::"FND Row");
        Other := RR.Field(2);
        Other.Value := W;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-01-15');
    end;

    [Test]
    procedure Reached_Int1_FirstWriteValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value(7);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // Next to the issue's statements: an asserterror block begun before the Open, ClearLastError between, the write in a
    // block of two statements.
    [Test]
    procedure Unmeasured_Int1_AssertErrorBlockBeforeOpen()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        asserterror begin
            RR.Open(Database::"FND Row");
            FR := RR.Field(2);
            FR.Value(I);
        end;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Reached_Int1_AssertErrorClearBetween()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Reached_Int1_AssertErrorReopened()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        RR.Open(Database::"FND Row");
        RR.Close();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Reached_Int1_FirstWriteAfterReopen()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        RR.Close();
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := 7;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_AssertErrorTwoStatements()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror begin
            FR.Value(I);
            Error('x');
        end;
        Lib.Expect(Lib.DateText('1'));
    end;

    // The issue's asserterror inside an asserterror block begun before the Open (two traps), the cell in a [Test] method
    // another test calls, the write alone in a begin end block, a global RecordRef.
    [Test]
    procedure Unmeasured_Int1_AssertNestedInAssertBlock()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        asserterror begin
            RR.Open(Database::"FND Row");
            FR := RR.Field(2);
            asserterror FR.Value(I);
            Error('outer');
        end;
        Lib.Expect('outer');
    end;

    [Test]
    procedure Reached_Int1_TestMethodCalledAsHelper()
    var
    begin
        Int1_HelperTestMethod();
    end;

    [Test]
    procedure Unmeasured_Int1_AssertErrorBlockOneWrite()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror begin
            FR.Value(I);
        end;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Reached_Int1_GlobalRecordRef()
    var
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        GRR.Open(Database::"FND Row");
        FR := GRR.Field(2);
        asserterror FR.Value(I);
        Lib.Expect(Lib.DateText('1'));
    end;

    // A value no cell wrote: a literal, an expression, a global, a variable holding 7 as the first write.
    [Test]
    procedure Unmeasured_Literal1_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryLiteral(FR);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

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
    procedure Unmeasured_Int1_ExpressionOperand()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        I := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(I + 0);
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_GlobalOperand()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        GI := 1;
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := GI;
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Reached_Int1_FirstWriteVariable()
    var
        RR: RecordRef;
        FR: FieldRef;
        Other: FieldRef;
        Seven: Integer;
        Ok: Boolean;
    begin
        Seven := 7;
        RR.Open(Database::"FND Row");
        Other := RR.Field(7);
        Other.Value := Seven;
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    // Values and calls no cell measured in that state.
    [Test]
    procedure Reached_VariantInt1_GetTableFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        V := 1;
        ClearLastError();
        Ok := TryVar(FR, 'assign', V);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_Int0_GetTableFreshRecord()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 0);
        Lib.Check(Ok, Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int2_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 2);
        Lib.Check(Ok, Lib.DateText('2'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int30_ValueCall()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'value', 30);
        Lib.Check(Ok, Lib.DateText('30'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_Validate()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryValidate(FR);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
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
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(3);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, 'The value "1" can''t be evaluated into type Time.', FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_IntoDateTime()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(4);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, 'The value "1" can''t be evaluated into type DateTime.', FR, '');
    end;

    // The probe's Date field is a Normal one.
    [Test]
    procedure Unmeasured_Int1_FlowFilterField()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(5);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_FlowField()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(6);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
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
        ClearLastError();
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

    // The review's repro: the asserterror statement's receiver is a call whose own write runs one call below it.
    [Test]
    procedure Unmeasured_Int1_AssertErrorReceiverCallWrites()
    var
        RR: RecordRef;
        RR2: RecordRef;
        Outer: FieldRef;
        Inner: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"FND Row");
        Inner := RR.Field(2);
        RR2.Open(Database::"FND Row");
        Outer := RR2.Field(7);
        I := 32;
        asserterror GiveRef(Outer, Inner).Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    // Receivers no cell writes through: an array element and `RR.Field(2)`, in a used TryFunction and under asserterror.
    [Test]
    procedure Unmeasured_Int1_ArrayElementReceiver()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        ClearLastError();
        Ok := TryReceiver(RR, 'array', 1);
        FR := RR.Field(2);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_FieldCallReceiver()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        ClearLastError();
        Ok := TryReceiver(RR, 'field_call', 1);
        FR := RR.Field(2);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_AssertErrorFieldCallReceiver()
    var
        RR: RecordRef;
        I: Integer;
    begin
        I := 1;
        RR.Open(Database::"FND Row");
        asserterror RR.Field(2).Value := I;
        Lib.Expect(Lib.DateText('1'));
    end;

    // Two traps: a used TryFunction that calls a used TryFunction, and a lone asserterror in a TryFunction whose result is
    // not used.
    [Test]
    procedure Unmeasured_Int1_NestedTries()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryOuter(FR, 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Unmeasured_Int1_LoneAssertInUnusedTry()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        ClearLastError();
        LoneAssertInTry(FR, 1);
        Lib.Expect(Lib.DateText('1'));
    end;

    // Corpus PR 2088 (FvcOptionMemberVariantIntoDate.al:159-397): V := Row.O::B or V := LocalO::B, then FR.Value := V or
    // FR.Value(V) on a fresh RR.Open, in a used TryFunction (TryVar, the Variant by value) or as a lone asserterror in the test method.
    [Test]
    procedure OptionMember_Record_TryFunction_Assign()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        V := Row.O::B;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure OptionMember_Record_AssertError_Value()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        V := Row.O::B;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure OptionMember_Local_TryFunction_Value()
    var
        LocalO: Option A,B,C;
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        V := LocalO::B;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure OptionMember_Local_AssertError_Assign()
    var
        LocalO: Option A,B,C;
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        V := LocalO::B;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // Other sources of the Integer in the Variant, in the shape of corpus PR 2097 (FvcVariantIntegerSourcesIntoDate.al,
    // merged as c44561ee): a typed Integer, an Integer expression, a stored Integer field, Row.O::A, a Variant reassigned to 1
    // after an Option, and a Variant copied from another Variant, which corpus PR 2099 (merged as 3dab68aa) wrote with the value 1
    // (here 31, a value 2097 wrote typed). The write reads only the Integer the Variant holds, so head serves each. No
    // Reached_ test for `Dec div 1`: BC's Variant holds a Decimal there and the runner's an Integer (al-runner issue
    // 10643); on BC 27 main and head both answer NavInteger where BC names NavDecimal.
    [Test]
    procedure Reached_VariantTypedInteger_TryFunction_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
        V: Variant;
        Ok: Boolean;
    begin
        I := 1;
        V := I;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_VariantIntegerExpression_AssertError_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
        V: Variant;
    begin
        I := 1;
        V := I * 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Reached_VariantIntegerField_TryFunction_Value()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.N := 1;
        Row.Insert();
        Clear(Row);
        Row.Get(1);
        V := Row.N;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_VariantRecordOptionMemberA_AssertError_Assign()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        V := Row.O::A;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.Expect(Lib.DateText('0'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Reached_VariantReassignedAfterOption_TryFunction_Assign()
    var
        LocalO: Option A,B,C;
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        LocalO := LocalO::B;
        V := LocalO;
        V := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Reached_VariantCopiedFromVariant_AssertError_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        V2: Variant;
    begin
        V2 := 31;
        V := V2;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // Six more sources of the Integer 1 in the Variant, in the shape of corpus PR 2112 (merged as 96e19e10, observe run
    // 48624570516, assert run 48645143061; FvcVariantIntegerSourcesIntoDate3.al:167-326 and :490-1223): Time - Time one
    // millisecond apart, Byte + 0, Byte * 1, Char + 0, a Variant returned by a procedure and a Variant filled through a var
    // parameter, each written in both frames (a used TryFunction, a lone asserterror) and by both calls (:= V and Value(V)).
    // BC holds the Integer 1 for each and writes it as the typed Integer; the runner holds the Integer 1 too, so head serves
    // each. DateTime - DateTime holds a Duration: the Same_VariantDateTimeDifference_ tests in "FND Variant Same Tests".
    local procedure GetV(): Variant
    var
        I: Integer;
    begin
        I := 1;
        exit(I);
    end;

    local procedure Fill(var V: Variant)
    var
        I: Integer;
    begin
        I := 1;
        V := I;
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:196-228.
    [Test]
    procedure Reached_VariantTimeDifference_TryFunction_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        T1: Time;
        T2: Time;
        V: Variant;
        Ok: Boolean;
    begin
        T1 := 080000T;
        T2 := T1 + 1;
        V := T2 - T1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:230-262.
    [Test]
    procedure Reached_VariantTimeDifference_TryFunction_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        T1: Time;
        T2: Time;
        V: Variant;
        Ok: Boolean;
    begin
        T1 := 080000T;
        T2 := T1 + 1;
        V := T2 - T1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:264-294.
    [Test]
    procedure Reached_VariantTimeDifference_AssertError_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        T1: Time;
        T2: Time;
        V: Variant;
    begin
        T1 := 080000T;
        T2 := T1 + 1;
        V := T2 - T1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:296-326.
    [Test]
    procedure Reached_VariantTimeDifference_AssertError_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        T1: Time;
        T2: Time;
        V: Variant;
    begin
        T1 := 080000T;
        T2 := T1 + 1;
        V := T2 - T1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:517-547.
    [Test]
    procedure Reached_VariantByteAdd_TryFunction_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: Byte;
        V: Variant;
        Ok: Boolean;
    begin
        B := 1;
        V := B + 0;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:549-579.
    [Test]
    procedure Reached_VariantByteAdd_TryFunction_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: Byte;
        V: Variant;
        Ok: Boolean;
    begin
        B := 1;
        V := B + 0;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:581-609.
    [Test]
    procedure Reached_VariantByteAdd_AssertError_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: Byte;
        V: Variant;
    begin
        B := 1;
        V := B + 0;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:611-639.
    [Test]
    procedure Reached_VariantByteAdd_AssertError_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: Byte;
        V: Variant;
    begin
        B := 1;
        V := B + 0;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:668-698.
    [Test]
    procedure Reached_VariantByteMultiply_TryFunction_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: Byte;
        V: Variant;
        Ok: Boolean;
    begin
        B := 1;
        V := B * 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:700-730.
    [Test]
    procedure Reached_VariantByteMultiply_TryFunction_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: Byte;
        V: Variant;
        Ok: Boolean;
    begin
        B := 1;
        V := B * 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:732-760.
    [Test]
    procedure Reached_VariantByteMultiply_AssertError_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: Byte;
        V: Variant;
    begin
        B := 1;
        V := B * 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:762-790.
    [Test]
    procedure Reached_VariantByteMultiply_AssertError_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        B: Byte;
        V: Variant;
    begin
        B := 1;
        V := B * 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:819-849.
    [Test]
    procedure Reached_VariantCharAdd_TryFunction_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Char;
        V: Variant;
        Ok: Boolean;
    begin
        C := 1;
        V := C + 0;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:851-881.
    [Test]
    procedure Reached_VariantCharAdd_TryFunction_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Char;
        V: Variant;
        Ok: Boolean;
    begin
        C := 1;
        V := C + 0;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:883-911.
    [Test]
    procedure Reached_VariantCharAdd_AssertError_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Char;
        V: Variant;
    begin
        C := 1;
        V := C + 0;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:913-941.
    [Test]
    procedure Reached_VariantCharAdd_AssertError_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Char;
        V: Variant;
    begin
        C := 1;
        V := C + 0;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:968-996.
    [Test]
    procedure Reached_VariantProcedureVariant_TryFunction_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        V := GetV();
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:998-1026.
    [Test]
    procedure Reached_VariantProcedureVariant_TryFunction_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        V := GetV();
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:1028-1054.
    [Test]
    procedure Reached_VariantProcedureVariant_AssertError_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        V := GetV();
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:1056-1082.
    [Test]
    procedure Reached_VariantProcedureVariant_AssertError_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        V := GetV();
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:1109-1137.
    [Test]
    procedure Reached_VariantVarParameter_TryFunction_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        Fill(V);
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:1139-1167.
    [Test]
    procedure Reached_VariantVarParameter_TryFunction_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        Fill(V);
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:1169-1195.
    [Test]
    procedure Reached_VariantVarParameter_AssertError_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        Fill(V);
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:1197-1223.
    [Test]
    procedure Reached_VariantVarParameter_AssertError_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        Fill(V);
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.ExpectWrite('1', 'NavInteger', FR);
    end;

    // A lone asserterror and a used TryFunction in the OnRun of a Codeunit.Run whose result is used.
    [Test]
    procedure Unmeasured_Int1_LoneAssertInUsedCodeunitRun()
    begin
        ClearLastError();
        if not Codeunit.Run(Codeunit::"FND Run Lone") then
            Error('run failed: %1', GetLastErrorText());
        Lib.Expect(Lib.DateText('1'));
    end;

    [Test]
    procedure Unmeasured_Int1_UsedTryInUsedCodeunitRun()
    begin
        ClearLastError();
        if not Codeunit.Run(Codeunit::"FND Run Try") then
            Error('run failed: %1', GetLastErrorText());
        Lib.Expect(Lib.DateText('1'));
    end;

    local procedure GiveRef(var Outer: FieldRef; var Inner: FieldRef): FieldRef
    var
        X: Integer;
    begin
        X := 1;
        Inner.Value := X;
        exit(Outer);
    end;

    [TryFunction]
    local procedure TryReceiver(var RR: RecordRef; Kind: Text; X: Integer)
    var
        FRs: array[2] of FieldRef;
    begin
        case Kind of
            'array':
                begin
                    FRs[1] := RR.Field(2);
                    FRs[1].Value := X;
                end;
            'field_call':
                RR.Field(2).Value := X;
        end;
    end;

    [TryFunction]
    local procedure TryOuter(var FR: FieldRef; X: Integer)
    begin
        if not TryInt(FR, 'assign', X) then
            Error(GetLastErrorText());
    end;

    [TryFunction]
    local procedure LoneAssertInTry(var FR: FieldRef; X: Integer)
    begin
        asserterror FR.Value(X);
    end;

    local procedure Noop()
    begin
    end;

    [TryFunction]
    local procedure TryLocalCopy(var FR: FieldRef; X: Integer)
    var
        L: FieldRef;
    begin
        L := FR;
        L.Value := X;
    end;

    [TryFunction]
    local procedure TryCallFirst(var FR: FieldRef; X: Integer)
    begin
        Noop();
        FR.Value := X;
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
        Ok: Boolean;
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        ClearLastError();
        Ok := TryInt(FR, 'assign', 1);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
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
    end

    // The steps between the Open and the write that the steps probe measures (pending), one test per probe cell and in the
    // probe's shape: X := 1 a typed local, ClearLastError, RR.Open, the step and RR.Field, then the write in a used
    // TryFunction (Ok := TryW(FR, X)) or as asserterror FR.Value := X. Head serves each by the facts at the write.
    [TryFunction]
    local procedure TryW(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    local procedure DoNothing()
    begin
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Step_Commit_TryFunction()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Commit();
        Ok := TryW(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Step_Commit_AssertError()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Commit();
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Step_Commit_AssertErrorValue()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Commit();
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_Reopen_TryFunction()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        RR.Close();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryW(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Step_Reopen_AssertError()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        RR.Close();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_Reopen_AssertErrorValue()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        RR.Close();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_SecondRecordRef_TryFunction()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        RR2: RecordRef;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        RR2.Open(Database::"FND Row");
        Ok := TryW(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Step_SecondRecordRef_AssertError()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        RR2: RecordRef;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        RR2.Open(Database::"FND Row");
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_SecondRecordRef_AssertErrorValue()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        RR2: RecordRef;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        RR2.Open(Database::"FND Row");
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_DateFirst_TryFunction()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        FR.Value := 20260115D;
        Ok := TryW(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-01-15');
    end;

    [Test]
    procedure Step_DateFirst_AssertError()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        FR.Value := 20260115D;
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '2026-01-15' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_DateFirst_AssertErrorValue()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        FR.Value := 20260115D;
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '2026-01-15' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_NoOpCall_TryFunction()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        DoNothing();
        Ok := TryW(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Step_NoOpCall_AssertError()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        DoNothing();
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_NoOpCall_AssertErrorValue()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        DoNothing();
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_RolledBackError_TryFunction()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror Error('x');
        Ok := TryW(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Step_RolledBackError_AssertError()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror Error('x');
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Step_RolledBackError_AssertErrorValue()
    var
        Row: Record "FND Row";
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        Row.DeleteAll();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror Error('x');
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

}

// A Variant that holds no Integer when written: main's answers, kept. An Option, an Enum, a Duration or a Boolean keeps main's
// error; a Byte, a Char, a BigInteger or a Decimal keeps main's refusal. A codeunit of its own, so those refusals, on both
// binaries, flag no test of another codeunit.
codeunit 50335 "FND Variant Same Tests"
{
    Subtype = Test;

    [TryFunction]
    local procedure TryVar(var FR: FieldRef; Call: Text; V: Variant)
    begin
        if Call = 'value' then
            FR.Value(V)
        else
            FR.Value := V;
    end;

    // A Variant that holds no Integer, written the same way: main's answer. The write fails on both binaries or refuses on both.
    local procedure VariantNoInteger(Kind: Text; Frame: Text)
    var
        Row: Record "FND Row";
        LocalO: Option A,B,C;
        E: Enum "FND Enum";
        B: Byte;
        Bi: BigInteger;
        C: Char;
        Dec: Decimal;
        Du: Duration;
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Ok: Boolean;
    begin
        case Kind of
            'option_variable':
                begin
                    LocalO := LocalO::B;
                    V := LocalO;
                end;
            'option_field':
                begin
                    Row.O := Row.O::B;
                    V := Row.O;
                end;
            'enum':
                begin
                    E := E::B;
                    V := E;
                end;
            'byte':
                begin
                    B := 1;
                    V := B;
                end;
            'biginteger':
                begin
                    Bi := 1;
                    V := Bi;
                end;
            'char':
                begin
                    C := 1;
                    V := C;
                end;
            'decimal':
                begin
                    Dec := 1;
                    V := Dec;
                end;
            'duration':
                begin
                    Du := 1;
                    V := Du;
                end;
            'boolean':
                V := true;
            'enum_literal':
                V := "FND Enum"::B;
            'integer_then_option':
                begin
                    V := 1;
                    LocalO := LocalO::B;
                    V := LocalO;
                end;
        end;
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        if Frame = 'try' then
            Ok := TryVar(FR, 'assign', V)
        else
            asserterror FR.Value := V;
        if Ok then
            Error('no error');
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Same_VariantOptionVariable_TryFunction()
    begin
        VariantNoInteger('option_variable', 'try');
    end;

    [Test]
    procedure Same_VariantOptionField_AssertError()
    begin
        VariantNoInteger('option_field', 'asserterror');
    end;

    [Test]
    procedure Same_VariantEnum_TryFunction()
    begin
        VariantNoInteger('enum', 'try');
    end;

    [Test]
    procedure Same_VariantByte_AssertError()
    begin
        VariantNoInteger('byte', 'asserterror');
    end;

    [Test]
    procedure Same_VariantBigInteger_TryFunction()
    begin
        VariantNoInteger('biginteger', 'try');
    end;

    [Test]
    procedure Same_VariantChar_TryFunction()
    begin
        VariantNoInteger('char', 'try');
    end;

    [Test]
    procedure Same_VariantDecimal_AssertError()
    begin
        VariantNoInteger('decimal', 'asserterror');
    end;

    [Test]
    procedure Same_VariantDuration_TryFunction()
    begin
        VariantNoInteger('duration', 'try');
    end;

    [Test]
    procedure Same_VariantBoolean_AssertError()
    begin
        VariantNoInteger('boolean', 'asserterror');
    end;

    [Test]
    procedure Same_VariantEnumLiteral_TryFunction()
    begin
        VariantNoInteger('enum_literal', 'try');
    end;

    // DateTime - DateTime one millisecond apart, in both frames and by both calls: BC's Variant holds a Duration (IsDuration
    // Yes, Format '1 millisecond'; FvcVariantIntegerSourcesIntoDate3.al:328-356), and its write gives the date-format error of
    // '1 millisecond' (Evaluate:Conversion) from BC 28, the NavDuration conversion error (Conversion) on BC 27, the TryFunction
    // returning false and the field blank (corpus PR 2112, merged as 96e19e10, observe run 48624570516, assert run
    // 48645143061). The runner holds a Duration too; the entry reads only an Integer, so main's answer, which is BC's, is kept.
    // FvcVariantIntegerSourcesIntoDate3.al:358-390.
    [Test]
    procedure Same_VariantDateTimeDifference_TryFunction_Assign()
    var
        Lib: Codeunit "FND Lib";
        RR: RecordRef;
        FR: FieldRef;
        DT1: DateTime;
        DT2: DateTime;
        V: Variant;
        Ok: Boolean;
    begin
        DT1 := CreateDateTime(20240101D, 080000T);
        DT2 := CreateDateTime(20240101D, 080000.001T);
        V := DT2 - DT1;
        if not V.IsDuration() or (Format(V) <> '1 millisecond') then
            Error('held: [%1]', Format(V));
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'assign', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1 millisecond', 'NavDuration', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:392-424.
    [Test]
    procedure Same_VariantDateTimeDifference_TryFunction_Value()
    var
        Lib: Codeunit "FND Lib";
        RR: RecordRef;
        FR: FieldRef;
        DT1: DateTime;
        DT2: DateTime;
        V: Variant;
        Ok: Boolean;
    begin
        DT1 := CreateDateTime(20240101D, 080000T);
        DT2 := CreateDateTime(20240101D, 080000.001T);
        V := DT2 - DT1;
        if not V.IsDuration() or (Format(V) <> '1 millisecond') then
            Error('held: [%1]', Format(V));
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        Ok := TryVar(FR, 'value', V);
        if Ok then
            Error('no error');
        Lib.ExpectWrite('1 millisecond', 'NavDuration', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:426-456.
    [Test]
    procedure Same_VariantDateTimeDifference_AssertError_Assign()
    var
        Lib: Codeunit "FND Lib";
        RR: RecordRef;
        FR: FieldRef;
        DT1: DateTime;
        DT2: DateTime;
        V: Variant;
    begin
        DT1 := CreateDateTime(20240101D, 080000T);
        DT2 := CreateDateTime(20240101D, 080000.001T);
        V := DT2 - DT1;
        if not V.IsDuration() or (Format(V) <> '1 millisecond') then
            Error('held: [%1]', Format(V));
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value := V;
        Lib.ExpectWrite('1 millisecond', 'NavDuration', FR);
    end;

    // FvcVariantIntegerSourcesIntoDate3.al:458-488.
    [Test]
    procedure Same_VariantDateTimeDifference_AssertError_Value()
    var
        Lib: Codeunit "FND Lib";
        RR: RecordRef;
        FR: FieldRef;
        DT1: DateTime;
        DT2: DateTime;
        V: Variant;
    begin
        DT1 := CreateDateTime(20240101D, 080000T);
        DT2 := CreateDateTime(20240101D, 080000.001T);
        V := DT2 - DT1;
        if not V.IsDuration() or (Format(V) <> '1 millisecond') then
            Error('held: [%1]', Format(V));
        ClearLastError();
        RR.Open(Database::"FND Row");
        FR := RR.Field(2);
        asserterror FR.Value(V);
        Lib.ExpectWrite('1 millisecond', 'NavDuration', FR);
    end;

    [Test]
    procedure Same_VariantIntegerThenOption_AssertError()
    begin
        VariantNoInteger('integer_then_option', 'asserterror');
    end;
}

enum 50330 "FND Enum"
{
    value(0; A) { }
    value(1; B) { }
}

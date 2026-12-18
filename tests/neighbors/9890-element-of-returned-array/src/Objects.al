interface "R Source"
{
    procedure Values(): array[3] of Integer;
}

table 50301 "R Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure GetInts() Result: array[3] of Integer
    begin
        Result[1] := 61;
        Result[2] := 62;
        Result[3] := 63;
    end;
}

codeunit 50302 "R Source Impl" implements "R Source"
{
    procedure Values() Result: array[3] of Integer
    begin
        Result[1] := 41;
        Result[2] := 42;
        Result[3] := 43;
    end;

    procedure ViaInterface(): Interface "R Source"
    var
        Impl: Codeunit "R Source Impl";
    begin
        exit(Impl);
    end;
}

// The receiver: procedures that return an array as exit(Global) (Get*) and as a named result (GetNamed*).
codeunit 50300 "R Provider"
{
    var
        Ints: array[3] of Integer;
        Guids: array[2] of Guid;
        Texts: array[2] of Text[10];
        Decs: array[2] of Decimal;
        Bools: array[2] of Boolean;
        Dates: array[2] of Date;
        Grid: array[2, 3] of Integer;
        Codes: array[2] of Code[10];
        Log: Text;
        Counter: Integer;

    procedure Seed()
    begin
        Ints[1] := 10;
        Ints[2] := 20;
        Ints[3] := 30;
        Evaluate(Guids[1], '{11111111-1111-1111-1111-111111111111}');
        Evaluate(Guids[2], '{22222222-2222-2222-2222-222222222222}');
        Texts[1] := 'ab';
        Texts[2] := 'cdefghij';
        Decs[1] := 1.5;
        Decs[2] := 2.25;
        Bools[1] := false;
        Bools[2] := true;
        Dates[1] := 20260101D;
        Dates[2] := 20260202D;
        Grid[1, 1] := 11;
        Grid[1, 2] := 12;
        Grid[1, 3] := 13;
        Grid[2, 1] := 21;
        Grid[2, 2] := 22;
        Grid[2, 3] := 23;
        Codes[1] := 'A';
        Codes[2] := 'B';
        Log := '';
        Counter := 0;
    end;

    procedure TakeLog() Result: Text
    begin
        Result := Log;
        Log := '';
    end;

    procedure GetInts(): array[3] of Integer
    begin
        Log += 'G';
        exit(Ints);
    end;

    procedure GetNamedInts() Result: array[3] of Integer
    begin
        Log += 'R';
        CopyArray(Result, Ints, 1);
    end;

    procedure GetIntsArg(Dummy: Integer): array[3] of Integer
    begin
        Log += 'G';
        exit(Ints);
    end;

    procedure GetGuids(): array[2] of Guid
    begin
        exit(Guids);
    end;

    procedure GetTexts(): array[2] of Text[10]
    begin
        exit(Texts);
    end;

    procedure GetDecimals(): array[2] of Decimal
    begin
        exit(Decs);
    end;

    procedure GetBooleans(): array[2] of Boolean
    begin
        exit(Bools);
    end;

    procedure GetDates(): array[2] of Date
    begin
        exit(Dates);
    end;

    procedure GetGrid(): array[2, 3] of Integer
    begin
        exit(Grid);
    end;

    procedure GetCodes(): array[2] of Code[10]
    begin
        exit(Codes);
    end;

    procedure GetJson() Result: array[2] of JsonObject
    begin
    end;

    procedure GetRecs() Result: array[2] of Record "R Row"
    begin
    end;

    // Changes the array the Get procedures return, and says it ran.
    procedure Bump(): Integer
    begin
        Log += 'B';
        Ints[2] := 99;
        exit(2);
    end;

    procedure Next(): Integer
    begin
        Log += 'A';
        Counter += 1;
        exit(Counter);
    end;

    procedure Current(): Integer
    begin
        Log += 'C';
        exit(Counter);
    end;

    procedure ViaThis(): Integer
    begin
        exit(this.GetInts()[2]);
    end;

    procedure ViaOwnCall(): Integer
    begin
        exit(GetInts()[2]);
    end;
}

codeunit 50310 "R Tests"
{
    Subtype = Test;

    var
        Global: Codeunit "R Provider";

    [Test]
    procedure MethodResult()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[2], 20);
    end;

    [Test]
    procedure GuidResult()
    var
        P: Codeunit "R Provider";
        G: Guid;
    begin
        P.Seed();
        Evaluate(G, '{11111111-1111-1111-1111-111111111111}');
        if P.GetGuids()[1] <> G then Error('guid');
    end;

    [Test]
    procedure GlobalVariableReceiver()
    begin
        Global.Seed();
        Check(Global.GetInts()[2], 20);
    end;

    [Test]
    procedure ParameterByValueReceiver()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(ByValue(P), 20);
    end;

    [Test]
    procedure ParameterByVarReceiver()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(ByVar(P), 20);
    end;

    [Test]
    procedure ThisReceiver()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.ViaThis(), 20);
    end;

    [Test]
    procedure OwnCall()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.ViaOwnCall(), 20);
    end;

    [Test]
    procedure ArrayElementReceiver()
    var
        Ps: array[2] of Codeunit "R Provider";
    begin
        Ps[1].Seed();
        Check(Ps[1].GetInts()[2], 20);
    end;

    [Test]
    procedure NamedResult()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetNamedInts()[2], 20);
    end;

    [Test]
    procedure InterfaceVariableReceiver()
    var
        Impl: Codeunit "R Source Impl";
        S: Interface "R Source";
    begin
        S := Impl;
        Check(S.Values()[2], 42);
    end;

    [Test]
    procedure InterfaceCallResultReceiver()
    var
        Impl: Codeunit "R Source Impl";
    begin
        Check(Impl.ViaInterface().Values()[2], 42);
    end;

    [Test]
    procedure RecordMethodReceiver()
    var
        Rec: Record "R Row" temporary;
    begin
        Check(Rec.GetInts()[2], 62);
    end;

    [Test]
    procedure TextElement()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetTexts()[2] <> 'cdefghij' then Error('text');
        Check(StrLen(P.GetTexts()[2]), 8);
    end;

    [Test]
    procedure TextElementMethod()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetTexts()[2].ToUpper() <> 'CDEFGHIJ' then Error('text');
    end;

    [Test]
    procedure DecimalBooleanDateElements()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetDecimals()[2] <> 2.25 then Error('decimal');
        if not P.GetBooleans()[2] then Error('boolean');
        if P.GetDates()[2] <> 20260202D then Error('date');
    end;

    [Test]
    procedure GridTwoIndexes()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetGrid()[2, 3], 23);
        Check(P.GetGrid()[1, 1], 11);
    end;

    [Test]
    procedure GridRowThenCell()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetGrid()[2][3], 23);
        Check(P.GetGrid()[1][2], 12);
    end;

    [Test]
    procedure IndexFromVariable()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 3;
        Check(P.GetInts()[I], 30);
    end;

    [Test]
    procedure IndexFromExpression()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 1;
        Check(P.GetInts()[I + 1], 20);
    end;

    [Test]
    procedure InArithmetic()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[1] + P.GetInts()[3], 40);
    end;

    [Test]
    procedure FirstAndLastElement()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[1], 10);
        Check(P.GetInts()[3], 30);
    end;

    [Test]
    procedure IndexPastTheEnd()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 4;
        asserterror Check(P.GetInts()[I], 0);
        CheckError();
        if P.TakeLog() <> 'G' then Error('the procedure runs before the index error');
    end;

    [Test]
    procedure IndexZeroAndNegative()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 0;
        asserterror Check(P.GetInts()[I], 0);
        CheckError();
        I := -1;
        asserterror Check(P.GetInts()[I], 0);
        CheckError();
    end;

    [Test]
    procedure GridIndexPastTheEnd()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 4;
        asserterror Check(P.GetGrid()[2, I], 0);
        CheckError();
        asserterror Check(P.GetGrid()[3, 1], 0);
        CheckError();
    end;

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure CheckError()
    begin
        if GetLastErrorText() <> 'Index out of bounds.' then Error('wrong error: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'IndexOutOfBounds' then Error('wrong code: %1', GetLastErrorCode());
    end;

    local procedure ByValue(P: Codeunit "R Provider"): Integer
    begin
        exit(P.GetInts()[2]);
    end;

    local procedure ByVar(var P: Codeunit "R Provider"): Integer
    begin
        exit(P.GetInts()[2]);
    end;
}

// Shapes the corpus probe does not measure: each stays main's answer (refused).
codeunit 50311 "R Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure IndexCallInsideIndex()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[P.GetInts()[1] div 5], 20);
    end;

    // Measured only when the index call sets one element of an exit(Global) or CopyArray result; no other return form is
    // measured (corpus PR 2367 cells to add: var-parameter echo, exit(Global) in a named-result procedure, an index call that
    // assigns or clears the whole global).
    [Test]
    procedure IndexCallExitGlobal()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[P.Bump()], 99);
        if P.TakeLog() <> 'GB' then Error('order');
    end;

    [Test]
    procedure IndexCallNamedResult()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetNamedInts()[P.Bump()], 20);
        if P.TakeLog() <> 'RB' then Error('order');
    end;

    [Test]
    procedure IndexCallAfterArgument()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetIntsArg(P.Next())[P.Current()], 10);
        if P.TakeLog() <> 'AGC' then Error('order');
    end;

    [Test]
    procedure GridRow()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if ArrayLen(P.GetGrid()[2]) <> 3 then Error('row');
    end;

    [Test]
    procedure RecordElementField()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetRecs()[1].Id <> 0 then Error('rec');
    end;

    [Test]
    procedure JsonElementAdd()
    var
        P: Codeunit "R Provider";
    begin
        P.GetJson()[1].Add('a', 1);
    end;

    [Test]
    procedure CodeElement()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetCodes()[2] <> 'B' then Error('code');
    end;

    [Test]
    procedure DecimalIndex()
    var
        P: Codeunit "R Provider";
        D: Decimal;
    begin
        P.Seed();
        D := 2;
        if P.GetInts()[D] <> 20 then Error('decimal index');
    end;

    [Test]
    procedure TextIndex()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetInts()['2'] <> 20 then Error('text index');
    end;

    [Test]
    procedure ElementAssign()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        P.GetInts()[2] := 5;
    end;

    [Test]
    procedure ElementAsVarParameter()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Set(P.GetInts()[2]);
    end;

    local procedure Set(var X: Integer)
    begin
        X := 77;
    end;

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then Error('expected %1, got %2', Expected, Actual);
    end;
}

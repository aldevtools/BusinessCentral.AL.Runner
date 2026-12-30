interface "R Source"
{
    procedure Values(): array[3] of Integer;
}

table 50301 "R Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30])
        {
            trigger OnValidate()
            begin
                Touched += 1;
            end;
        }
        field(3; Touched; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure SetName(NewName: Text[30])
    begin
        Name := NewName;
    end;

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
        Other: array[3] of Integer;
        OtherGuids: array[2] of Guid;
        Guids: array[2] of Guid;
        Texts: array[2] of Text[10];
        Decs: array[2] of Decimal;
        Bools: array[2] of Boolean;
        Dates: array[2] of Date;
        Grid: array[2, 3] of Integer;
        Cube: array[2, 3, 4] of Integer;
        Ten: array[2, 2, 2, 2, 2, 2, 2, 2, 2, 2] of Integer;
        Codes: array[2] of Code[10];
        LiveRows: array[2] of Record "R Row" temporary;
        RowGrid: array[2, 2] of Record "R Row" temporary;
        LiveObjects: array[2] of JsonObject;
        LiveImpls: array[2] of Codeunit "R Source Impl";
        LiveVariants: array[2] of Variant;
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
        Other[1] := 1;
        Other[2] := 2;
        Other[3] := 3;
        Evaluate(OtherGuids[1], '{AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA}');
        Evaluate(OtherGuids[2], '{BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB}');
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
        Result[2].Add('n', 2);
    end;

    procedure GetRecs() Result: array[2] of Record "R Row"
    begin
        Result[1].Id := 5;
        Result[2].Id := 6;
    end;

    procedure BumpText(): Integer
    begin
        Texts[2] := 'zz';
        exit(2);
    end;

    procedure BumpDecimal(): Integer
    begin
        Decs[2] := 9.125;
        exit(2);
    end;

    procedure BumpBoolean(): Integer
    begin
        Bools[2] := false;
        exit(2);
    end;

    procedure BumpDate(): Integer
    begin
        Dates[2] := 20090909D;
        exit(2);
    end;

    procedure CopiedTexts() Result: array[2] of Text[10]
    begin
        CopyArray(Result, Texts, 1);
    end;

    procedure CopiedDecimals() Result: array[2] of Decimal
    begin
        CopyArray(Result, Decs, 1);
    end;

    procedure CopiedBooleans() Result: array[2] of Boolean
    begin
        CopyArray(Result, Bools, 1);
    end;

    procedure CopiedDates() Result: array[2] of Date
    begin
        CopyArray(Result, Dates, 1);
    end;

    procedure GetIntsNamedExit() Result: array[3] of Integer
    begin
        Log += 'N';
        exit(Ints);
    end;

    procedure Echo(var A: array[3] of Integer): array[3] of Integer
    begin
        exit(A);
    end;

    procedure EchoVarNamed(var A: array[3] of Integer) Result: array[3] of Integer
    begin
        CopyArray(Result, A, 1);
    end;

    procedure EchoVal(A: array[3] of Integer): array[3] of Integer
    begin
        exit(A);
    end;

    procedure ClearAll(): Integer
    begin
        Log += 'X';
        Clear(Ints);
        exit(2);
    end;

    procedure AssignAll(): Integer
    begin
        Log += 'S';
        Ints[1] := 1;
        Ints[2] := 2;
        Ints[3] := 3;
        exit(2);
    end;

    procedure FillCube()
    var
        I: Integer;
        J: Integer;
        K: Integer;
    begin
        for I := 1 to 2 do
            for J := 1 to 3 do
                for K := 1 to 4 do
                    Cube[I, J, K] := I * 100 + J * 10 + K;
        Ten[1, 1, 1, 1, 1, 1, 1, 1, 1, 1] := 5;
        Ten[2, 2, 2, 2, 2, 2, 2, 2, 2, 2] := 7;
    end;

    procedure GetCube(): array[2, 3, 4] of Integer
    begin
        exit(Cube);
    end;

    procedure GetTen(): array[2, 2, 2, 2, 2, 2, 2, 2, 2, 2] of Integer
    begin
        exit(Ten);
    end;

    // What the caller does with an element (corpus PR 2556, ReturnedArrayConsumers.al).
    procedure LiveRecs(): array[2] of Record "R Row" temporary
    begin
        exit(LiveRows);
    end;

    procedure NamedRecs() Result: array[2] of Record "R Row" temporary
    var
        I: Integer;
    begin
        for I := 1 to 2 do
            Result[I] := LiveRows[I];
    end;

    // A named result filled by CopyArray holds copies of the records (al-runner issue 11229).
    procedure CopiedRecs() Result: array[2] of Record "R Row" temporary
    begin
        CopyArray(Result, LiveRows, 1);
    end;

    // An array that holds the elements of a by-value parameter after its procedure returned (corpus PR 2570,
    // ReturnedArrayByValueParam.al): BC ends the test with an exception no AL code catches.
    procedure EchoRecs(A: array[2] of Record "R Row" temporary): array[2] of Record "R Row" temporary
    begin
        exit(A);
    end;

    procedure ByValueRecs(): array[2] of Record "R Row" temporary
    begin
        exit(EchoRecs(LiveRows));
    end;

    procedure EchoNamedRecs(A: array[2] of Record "R Row" temporary) Result: array[2] of Record "R Row" temporary
    begin
        CopyArray(Result, A, 1);
    end;

    procedure ByValueNamedRecs(): array[2] of Record "R Row" temporary
    begin
        exit(EchoNamedRecs(LiveRows));
    end;

    procedure CopyOfEchoRecs() Result: array[2] of Record "R Row" temporary
    begin
        CopyArray(Result, EchoRecs(LiveRows), 1);
    end;

    procedure DirectEchoRec(): Text
    begin
        exit(EchoRecs(LiveRows)[2].Name);
    end;

    procedure EchoImpls(A: array[2] of Codeunit "R Source Impl"): array[2] of Codeunit "R Source Impl"
    begin
        exit(A);
    end;

    procedure ByValueImpls(): array[2] of Codeunit "R Source Impl"
    begin
        exit(EchoImpls(LiveImpls));
    end;

    procedure EchoSources(A: array[2] of Interface "R Source"): array[2] of Interface "R Source"
    begin
        exit(A);
    end;

    procedure EchoVariants(A: array[2] of Variant): array[2] of Variant
    begin
        exit(A);
    end;

    procedure ByValueVariants(): array[2] of Variant
    begin
        LiveVariants[2] := 2;
        exit(EchoVariants(LiveVariants));
    end;

    procedure EchoIntegers(A: array[3] of Integer): array[3] of Integer
    begin
        exit(A);
    end;

    procedure LiveGrid(): array[2, 2] of Record "R Row" temporary
    begin
        exit(RowGrid);
    end;

    procedure LiveJsons(): array[2] of JsonObject
    begin
        exit(LiveObjects);
    end;

    procedure RowState(): Text
    begin
        exit(LiveRows[2].Name + '|' + Format(LiveRows[2].Touched));
    end;

    procedure GridState(): Text
    begin
        exit(Log + RowGrid[1, 2].Name);
    end;

    procedure JsonState() Result: Text
    begin
        LiveObjects[2].WriteTo(Result);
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


    // Return forms of the second round (corpus PR 2367, ReturnedArrayIndexCall.al forms of local commit f642b47f4).
    // A live array: the result of another call that itself exits a live array, and a var parameter passed on.
    procedure GetFwd(): array[3] of Integer
    begin
        exit(GetInts());
    end;

    procedure GetFwd2(): array[3] of Integer
    begin
        exit(GetFwd());
    end;

    procedure GetEchoVar(): array[3] of Integer
    begin
        exit(Echo(Ints));
    end;

    // A copy: a by-value parameter of the global, a named result filled element by element, a local array.
    procedure GetEchoVal(): array[3] of Integer
    begin
        exit(EchoVal(Ints));
    end;

    procedure GetNamedByElement() Result: array[3] of Integer
    var
        I: Integer;
    begin
        for I := 1 to 3 do
            Result[I] := Ints[I];
    end;

    procedure GetLocal(): array[3] of Integer
    var
        L: array[3] of Integer;
        I: Integer;
    begin
        for I := 1 to 3 do
            L[I] := Ints[I];
        exit(L);
    end;

    // The index call that changes the whole source array (CopyArray; `Ints := Other` does not compile, AL0145).
    procedure Whole(): Integer
    begin
        CopyArray(Ints, Other, 1);
        exit(2);
    end;

    procedure EchoShortVar(var A: array[3] of Integer): array[3] of Integer
    begin
        exit(A);
    end;

    // The same forms for Guid.
    procedure GuidBump(): Integer
    begin
        Evaluate(Guids[2], '{99999999-9999-9999-9999-999999999999}');
        exit(2);
    end;

    procedure GuidWhole(): Integer
    begin
        CopyArray(Guids, OtherGuids, 1);
        exit(2);
    end;

    procedure GetFwdGuids(): array[2] of Guid
    begin
        exit(GetGuids());
    end;

    procedure GetNamedGuidsByElement() Result: array[2] of Guid
    var
        I: Integer;
    begin
        for I := 1 to 2 do
            Result[I] := Guids[I];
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

    // al-runner issue 11508: Clear of a whole array of Variant leaves every element empty.
    [Test]
    procedure ClearVariantArray()
    var
        V: array[3] of Variant;
    begin
        V[1] := 5;
        V[2] := 'x';
        Clear(V);
        if V[1].IsInteger() or V[2].IsText() or (Format(V[1]) <> '') then Error('kept %1|%2', V[1], V[2]);
    end;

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
    procedure TextElementRead()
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

    // The index runs a procedure (corpus PR 2367, ReturnedArrayIndexCall.al). The receiver call runs first, then the index; the
    // element is read off the array as it is then.
    [Test]
    procedure IndexCallInsideIndex()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[P.GetInts()[1] div 5], 20);
    end;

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
    procedure IndexCallWithoutParentheses()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[P.Bump], 99);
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
    procedure IndexCallExitGlobalInNamedResultProcedure()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetIntsNamedExit()[P.Bump()], 99);
    end;

    [Test]
    procedure IndexCallClearsTheGlobal()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[P.ClearAll()], 0);
    end;

    [Test]
    procedure IndexCallAssignsTheGlobal()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[P.AssignAll()], 2);
    end;

    [Test]
    procedure IndexCallClearsTheGlobalNamedResult()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetNamedInts()[P.ClearAll()], 20);
    end;

    [Test]
    procedure IndexCallVarParameterReturned()
    var
        P: Codeunit "R Provider";
        A: array[3] of Integer;
    begin
        A[2] := 20;
        Check(P.Echo(A)[BumpCaller(A)], 99);
    end;

    [Test]
    procedure IndexCallVarParameterToNamedResult()
    var
        P: Codeunit "R Provider";
        A: array[3] of Integer;
    begin
        A[2] := 20;
        Check(P.EchoVarNamed(A)[BumpCaller(A)], 20);
    end;

    [Test]
    procedure IndexCallByValueParameterReturned()
    var
        P: Codeunit "R Provider";
        A: array[3] of Integer;
    begin
        A[2] := 20;
        Check(P.EchoVal(A)[BumpCaller(A)], 20);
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

    // The return forms measured in the second round (ReturnedArrayIndexCall.al): a live array shows the index call's change
    // (Bump: one element, Whole: CopyArray of the whole array), a built array is a copy made before the exit.
    [Test]
    procedure IndexCallForwardedExit()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetFwd()[P.Bump()], 99);
        P.Seed();
        Check(P.GetFwd2()[P.Bump()], 99);
        P.Seed();
        Check(P.GetFwd()[P.Whole()], 2);
        P.Seed();
        Check(P.GetFwd2()[P.Whole()], 2);
    end;

    [Test]
    procedure IndexCallVarParameterPassedOnFromGlobal()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetEchoVar()[P.Bump()], 99);
        P.Seed();
        Check(P.GetEchoVar()[P.Whole()], 2);
    end;

    [Test]
    procedure IndexCallWholeLiveForms()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetInts()[P.Whole()], 2);
        P.Seed();
        Check(P.GetIntsNamedExit()[P.Whole()], 2);
    end;

    [Test]
    procedure IndexCallByValueParameterOfGlobal()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetEchoVal()[P.Bump()], 20);
        P.Seed();
        Check(P.GetEchoVal()[P.Whole()], 20);
    end;

    [Test]
    procedure IndexCallNamedResultByElement()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetNamedByElement()[P.Bump()], 20);
        P.Seed();
        Check(P.GetNamedByElement()[P.Whole()], 20);
    end;

    [Test]
    procedure IndexCallNamedResultCopyArrayWhole()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetNamedInts()[P.Whole()], 20);
    end;

    [Test]
    procedure IndexCallLocalArray()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        Check(P.GetLocal()[P.Bump()], 20);
        P.Seed();
        Check(P.GetLocal()[P.Whole()], 20);
    end;

    [Test]
    procedure IndexCallVarParameterWhole()
    var
        P: Codeunit "R Provider";
        A: array[3] of Integer;
        B: array[3] of Integer;
    begin
        A[2] := 20;
        B[2] := 2;
        Check(P.Echo(A)[WholeCaller(A, B)], 2);
    end;

    [Test]
    procedure ShortVarArrayPassedLengthGoverns()
    var
        P: Codeunit "R Provider";
        S: array[2] of Integer;
    begin
        S[1] := 5;
        S[2] := 6;
        Check(P.EchoShortVar(S)[2], 6);
        asserterror Check(P.EchoShortVar(S)[3], 0);
        CheckError();
        asserterror Check(P.EchoShortVar(S)[4], 0);
        CheckError();
        Check(ArrayLen(S), 2);
    end;

    [Test]
    procedure IndexCallGuidForms()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        CheckGuid(P.GetGuids()[P.GuidBump()], '{99999999-9999-9999-9999-999999999999}');
        P.Seed();
        CheckGuid(P.GetGuids()[P.GuidWhole()], '{BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB}');
        P.Seed();
        CheckGuid(P.GetFwdGuids()[P.GuidBump()], '{99999999-9999-9999-9999-999999999999}');
        P.Seed();
        CheckGuid(P.GetFwdGuids()[P.GuidWhole()], '{BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB}');
        P.Seed();
        CheckGuid(P.GetNamedGuidsByElement()[P.GuidBump()], '{22222222-2222-2222-2222-222222222222}');
        P.Seed();
        CheckGuid(P.GetNamedGuidsByElement()[P.GuidWhole()], '{22222222-2222-2222-2222-222222222222}');
    end;

    [Test]
    procedure RecordElementMethodLive()
    var
        P: Codeunit "R Provider";
    begin
        P.LiveRecs()[2].SetName('proc');
        CheckText(P.RowState(), 'proc|0');
        P.LiveRecs()[2].Validate(Name, 'val');
        CheckText(P.RowState(), 'val|1');
    end;

    [Test]
    procedure RecordElementMethodNamed()
    var
        P: Codeunit "R Provider";
    begin
        P.NamedRecs()[2].SetName('proc');
        CheckText(P.RowState(), '|0');
    end;

    [Test]
    procedure RecordElementMethodCopied()
    var
        P: Codeunit "R Provider";
    begin
        P.CopiedRecs()[2].SetName('proc');
        CheckText(P.RowState(), '|0');
    end;

    [Test]
    procedure IntegerOfByValueParameter()
    var
        P: Codeunit "R Provider";
        L: array[3] of Integer;
    begin
        L[2] := 7;
        if P.EchoIntegers(L)[2] <> 7 then Error('integer');
    end;

    [Test]
    procedure JsonAddElementLive()
    var
        P: Codeunit "R Provider";
    begin
        P.LiveJsons()[2].Add('new', 1);
        CheckText(P.JsonState(), '{"new":1}');
    end;

    [Test]
    procedure TwoIndexCallsMethodOrder()
    var
        P: Codeunit "R Provider";
    begin
        // Next() answers 1, then 2: the element is [1, 2] only when the calls run left to right.
        P.LiveGrid()[P.Next(), P.Next()].SetName('dim');
        CheckText(P.GridState(), 'AAdim');
    end;

    local procedure CheckText(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure CheckGuid(Actual: Guid; Expected: Text)
    var
        G: Guid;
    begin
        Evaluate(G, Expected);
        if Actual <> G then Error('expected %1, got %2', G, Actual);
    end;

    local procedure WholeCaller(var A: array[3] of Integer; var B: array[3] of Integer): Integer
    begin
        CopyArray(A, B, 1);
        exit(2);
    end;

    // Three and ten dimensions: each dimension is its own bound (ReturnedArrayIndexCall.al, Dims3_*, Dims10_*).
    [Test]
    procedure ThreeDimensions()
    var
        P: Codeunit "R Provider";
    begin
        P.FillCube();
        Check(P.GetCube()[2, 3, 4], 234);
        Check(P.GetCube()[1, 1, 1], 111);
        Check(P.GetCube()[2][3][4], 234);
        Check(P.GetCube()[2, 3][4], 234);
        Check(P.GetCube()[2][3, 4], 234);
    end;

    [Test]
    procedure ThreeDimensionsOutOfBounds()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.FillCube();
        asserterror I := P.GetCube()[0, 1, 1];
        CheckError();
        asserterror I := P.GetCube()[3, 1, 1];
        CheckError();
        asserterror I := P.GetCube()[1, 4, 1];
        CheckError();
        asserterror I := P.GetCube()[1, 1, 5];
        CheckError();
    end;

    [Test]
    procedure TenDimensions()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.FillCube();
        Check(P.GetTen()[1, 1, 1, 1, 1, 1, 1, 1, 1, 1], 5);
        Check(P.GetTen()[2, 2, 2, 2, 2, 2, 2, 2, 2, 2], 7);
        asserterror I := P.GetTen()[2, 2, 2, 2, 2, 3, 2, 2, 2, 2];
        CheckError();
        asserterror I := P.GetTen()[2, 2, 2, 2, 2, 2, 2, 2, 2, 0];
        CheckError();
    end;

    [Test]
    procedure RecordElementField()
    var
        P: Codeunit "R Provider";
    begin
        Check(P.GetRecs()[2].Id, 6);
        Check(P.GetRecs()[P.Next()].Id, 5);
    end;

    [Test]
    procedure JsonElement()
    var
        P: Codeunit "R Provider";
    begin
        if not P.GetJson()[2].Contains('n') then Error('json');
        P.GetJson()[1].Add('a', 1);
        if P.GetJson()[1].Contains('a') then Error('a copy is made per call');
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
    procedure IndexCallTextDecimalBooleanDateLive()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetTexts()[P.BumpText()] <> 'zz' then Error('text');
        if P.GetDecimals()[P.BumpDecimal()] <> 9.125 then Error('decimal');
        if P.GetBooleans()[P.BumpBoolean()] then Error('boolean');
        if P.GetDates()[P.BumpDate()] <> 20090909D then Error('date');
    end;

    [Test]
    procedure IndexCallTextDecimalBooleanDateCopied()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.CopiedTexts()[P.BumpText()] <> 'cdefghij' then Error('text');
        if P.CopiedDecimals()[P.BumpDecimal()] <> 2.25 then Error('decimal');
        if not P.CopiedBooleans()[P.BumpBoolean()] then Error('boolean');
        if P.CopiedDates()[P.BumpDate()] <> 20260202D then Error('date');
    end;

    local procedure BumpCaller(var A: array[3] of Integer): Integer
    begin
        A[2] := 99;
        exit(2);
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

// Shapes the corpus probes do not measure: each stays main's answer (refused).
codeunit 50311 "R Refused Tests"
{
    Subtype = Test;

    // An element of an array that holds the elements of a by-value parameter whose procedure returned (corpus PR 2570).
    [Test]
    procedure ByValueParamRecord()
    var
        P: Codeunit "R Provider";
    begin
        if P.ByValueRecs()[2].Name <> '' then Error('name');
    end;

    [Test]
    procedure ByValueParamRecordNamed()
    var
        P: Codeunit "R Provider";
    begin
        if P.ByValueNamedRecs()[2].Name <> '' then Error('name');
    end;

    [Test]
    procedure ByValueParamRecordCopyEcho()
    var
        P: Codeunit "R Provider";
    begin
        if P.CopyOfEchoRecs()[2].Name <> '' then Error('name');
    end;

    [Test]
    procedure ByValueParamRecordDirect()
    var
        P: Codeunit "R Provider";
    begin
        if P.DirectEchoRec() <> '' then Error('name');
    end;

    [Test]
    procedure ByValueParamRecordPublic()
    var
        P: Codeunit "R Provider";
        L: array[2] of Record "R Row" temporary;
    begin
        if P.EchoRecs(L)[2].Name <> '' then Error('name');
    end;

    [Test]
    procedure ByValueParamCodeunit()
    var
        P: Codeunit "R Provider";
    begin
        if P.ByValueImpls()[2].Values()[2] <> 42 then Error('codeunit');
    end;

    [Test]
    procedure ByValueParamInterface()
    var
        P: Codeunit "R Provider";
        L: array[2] of Interface "R Source";
    begin
        if P.EchoSources(L)[2].Values()[2] <> 42 then Error('interface');
    end;

    [Test]
    procedure ByValueParamVariant()
    var
        P: Codeunit "R Provider";
    begin
        if Format(P.ByValueVariants()[2]) <> '2' then Error('variant');
    end;

    // BC ends this one with an exception no AL code catches, so the test fails. It passed on main.
    [Test]
    procedure ByValueParamCopyArrayToLocal()
    var
        P: Codeunit "R Provider";
        L: array[2] of Record "R Row" temporary;
    begin
        CopyArray(L, P.ByValueRecs(), 1);
        if L[2].Name <> '' then Error('name');
    end;

    [Test]
    procedure GridRow()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if ArrayLen(P.GetGrid()[2]) <> 3 then Error('row');
    end;

    // The row of a result of three dimensions: only its length is measured (ReturnedArrayIndexCall.al), not the row as a value.
    [Test]
    procedure CubeRowLength()
    var
        P: Codeunit "R Provider";
    begin
        P.FillCube();
        if ArrayLen(P.GetCube()[2]) <> 12 then Error('row');
    end;

    [Test]
    procedure PageProcedureResult()
    var
        Pg: Page "R Page";
    begin
        if Pg.GetInts()[1] <> 0 then Error('page');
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

page 50320 "R Page"
{
    PageType = Card;

    procedure GetInts(): array[3] of Integer
    var
        Ints: array[3] of Integer;
    begin
        exit(Ints);
    end;
}

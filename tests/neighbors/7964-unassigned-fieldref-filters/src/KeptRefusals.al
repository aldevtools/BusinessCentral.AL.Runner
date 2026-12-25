// Shapes next to the measured ones that no corpus test runs: they keep main's refusal.
table 79642 "FUN Proc Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
    }

    procedure SetIt()
    var
        F: FieldRef;
    begin
        F.SetRange(1);
    end;
}

codeunit 79643 "FUN OnRun"
{
    trigger OnRun()
    var
        F: FieldRef;
    begin
        F.SetRange(1);
    end;
}

codeunit 79649 "FUN Kept Refusals"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GF: FieldRef;

    [Test]
    procedure Cleared_SetRangeInteger()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure Cleared_SetRangeTwoTexts()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror F.SetRange('A', 'B');
        NotInitialized();
    end;

    [Test]
    procedure Cleared_SetRangeTwoIntegers()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror F.SetRange(1, 2);
        NotInitialized();
    end;

    [Test]
    procedure Cleared_SetFilterEmpty()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror F.SetFilter('');
        NotInitialized();
    end;

    [Test]
    procedure Cleared_GetRangeMax()
    var
        F: FieldRef;
        RR: RecordRef;
        R: Text;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror R := Format(F.GetRangeMax());
        NotInitialized();
    end;

    [Test]
    procedure ClearedNeverAssigned_SetRangeInteger()
    var
        F: FieldRef;
    begin
        Clear(F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure ClearedByVarCall_SetRangeInteger()
    var
        F: FieldRef;
    begin
        ClearIt(F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
    begin
        F := G;
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AssignedToItself_SetRangeInteger()
    var
        F: FieldRef;
    begin
        F := F;
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromCleared_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
    begin
        Clear(G);
        F := G;
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromVariant_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
        V: Variant;
    begin
        V := G;
        F := V;
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromFunction_SetRangeInteger()
    var
        F: FieldRef;
    begin
        F := Give();
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromArrayElement_SetRangeInteger()
    var
        F: FieldRef;
        A: array[2] of FieldRef;
    begin
        F := A[1];
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AssignedByVarCall_SetRangeInteger()
    var
        F: FieldRef;
    begin
        Assign(F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AfterAVarCallThatLeftIt_SetRangeInteger()
    var
        F: FieldRef;
    begin
        Leave(F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure HandedOutByListGet_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
        L: List of [FieldRef];
    begin
        L.Add(G);
        L.Get(1, F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure HandedOutByListSetOldValue_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
        L: List of [FieldRef];
    begin
        L.Add(G);
        L.Set(1, G, F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure HandedOutByDictionaryGet_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
        D: Dictionary of [Integer, FieldRef];
    begin
        D.Add(1, G);
        D.Get(1, F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure HandedOutByDictionarySetOldValue_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
        D: Dictionary of [Integer, FieldRef];
    begin
        D.Add(1, G);
        D.Set(1, G, F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure HandedOutByForEach_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
        L: List of [FieldRef];
    begin
        L.Add(G);
        foreach F in L do begin
            asserterror F.SetRange(1);
            NotInitialized();
        end;
    end;

    [Test]
    procedure Global_SetRangeInteger()
    var
        Dummy: Integer;
    begin
        asserterror GF.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure GlobalAfterClearAll_SetRangeInteger()
    var
        Dummy: Integer;
    begin
        ClearAll();
        asserterror GF.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure ArrayElement_SetRangeInteger()
    var
        A: array[2] of FieldRef;
    begin
        asserterror A[1].SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure VarParameter_SetRangeInteger()
    var
        F: FieldRef;
    begin
        asserterror VarSet(F);
        NotInitialized();
    end;

    [Test]
    procedure ValueParameter_SetRangeInteger()
    var
        F: FieldRef;
    begin
        asserterror ValueSet(F);
        NotInitialized();
    end;

    [Test]
    procedure NamedReturnValue_SetRangeInteger()
    var
        F: FieldRef;
    begin
        asserterror F := Named();
        NotInitialized();
    end;

    [Test]
    procedure FunctionResult_SetRangeInteger()
    var
        Dummy: Integer;
    begin
        asserterror Give().SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure TriggerLocal_SetRangeInteger()
    var
        Dummy: Integer;
    begin
        asserterror Codeunit.Run(Codeunit::"FUN OnRun");
        NotInitialized();
    end;

    [Test]
    procedure TableProcedureLocal_SetRangeInteger()
    var
        Row: Record "FUN Proc Row";
    begin
        asserterror Row.SetIt();
        NotInitialized();
    end;

    [Test]
    procedure VariantInteger_SetRange()
    var
        F: FieldRef;
        V: Variant;
    begin
        V := 1;
        asserterror F.SetRange(V);
        NotInitialized();
    end;

    [Test]
    procedure VariantText_SetRangeTwo()
    var
        F: FieldRef;
        V: Variant;
    begin
        V := 'A';
        asserterror F.SetRange(V, 'B');
        NotInitialized();
    end;

    [Test]
    procedure Code_SetRange()
    var
        F: FieldRef;
        X: Code[20];
    begin
        asserterror F.SetRange(X);
        NotInitialized();
    end;

    [Test]
    procedure BigInteger_SetRange()
    var
        F: FieldRef;
        X: BigInteger;
    begin
        asserterror F.SetRange(X);
        NotInitialized();
    end;

    [Test]
    procedure Decimal_SetRange()
    var
        F: FieldRef;
        X: Decimal;
    begin
        asserterror F.SetRange(X);
        NotInitialized();
    end;

    [Test]
    procedure Boolean_SetRange()
    var
        F: FieldRef;
        X: Boolean;
    begin
        asserterror F.SetRange(X);
        NotInitialized();
    end;

    [Test]
    procedure Date_SetRange()
    var
        F: FieldRef;
        X: Date;
    begin
        asserterror F.SetRange(X);
        NotInitialized();
    end;

    [Test]
    procedure EmptyText_SetRange()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange('');
        NotInitialized();
    end;

    [Test]
    procedure FirstTextEmpty_SetRangeTwo()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange('', 'B');
        NotInitialized();
    end;

    [Test]
    procedure SecondTextEmpty_SetRangeTwo()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange('A', '');
        NotInitialized();
    end;

    [Test]
    procedure IntegerAndText_SetRangeTwo()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange(1, 'B');
        NotInitialized();
    end;

    [Test]
    procedure Placeholder_SetFilterText()
    var
        F: FieldRef;
    begin
        asserterror F.SetFilter('%1', 'A');
        NotInitialized();
    end;

    [Test]
    procedure Placeholder_SetFilterVariantInteger()
    var
        F: FieldRef;
        V: Variant;
    begin
        V := 1;
        asserterror F.SetFilter('>%1', V);
        NotInitialized();
    end;

    [Test]
    procedure Placeholder_SetFilterBigInteger()
    var
        F: FieldRef;
        B: BigInteger;
    begin
        B := 1;
        asserterror F.SetFilter('>%1', B);
        NotInitialized();
    end;

    [Test]
    procedure Placeholder_SetFilterTwoIntegers()
    var
        F: FieldRef;
    begin
        asserterror F.SetFilter('%1..%2', 1, 2);
        NotInitialized();
    end;

    [Test]
    procedure Placeholder_SetFilterEmptyTextAndInteger()
    var
        F: FieldRef;
    begin
        asserterror F.SetFilter('', 1);
        NotInitialized();
    end;

    [Test]
    procedure Cleared_SetFilterPlaceholderInteger()
    var
        F: FieldRef;
    begin
        Clear(F);
        asserterror F.SetFilter('>%1', 1);
        NotInitialized();
    end;

    [Test]
    procedure Statement_GetRangeMax()
    var
        F: FieldRef;
    begin
        asserterror F.GetRangeMax();
        NotInitialized();
    end;

    [Test]
    procedure ValueOfAnotherField_SetRange()
    var
        F: FieldRef;
        G: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        G := RR.Field(1);
        asserterror F.SetRange(G.Value());
        NotInitialized();
    end;

    [Test]
    procedure AnotherFieldRef_SetRange()
    var
        F: FieldRef;
        G: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        G := RR.Field(1);
        asserterror F.SetRange(G);
        NotInitialized();
    end;

    local procedure Leave(var P: FieldRef)
    begin
    end;

    local procedure ClearIt(var P: FieldRef)
    begin
        Clear(P);
    end;

    local procedure Assign(var P: FieldRef)
    var
        G: FieldRef;
    begin
        P := G;
    end;

    local procedure VarSet(var P: FieldRef)
    begin
        P.SetRange(1);
    end;

    local procedure ValueSet(P: FieldRef)
    begin
        P.SetRange(1);
    end;

    local procedure Give(): FieldRef
    var
        G: FieldRef;
    begin
        exit(G);
    end;

    local procedure Named() P: FieldRef
    begin
        P.SetRange(1);
    end;

    local procedure NotInitialized()
    begin
        if GetLastErrorText() <> 'Microsoft.Dynamics.Nav.Runtime.NavFieldRef variable not initialized.' then
            Error('text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'NotInitialized' then
            Error('code: %1', GetLastErrorCode());
    end;
}

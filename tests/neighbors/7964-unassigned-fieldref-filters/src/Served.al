// What a declared local FieldRef nobody assigned answers, one shape per test (served).
table 79640 "FUN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

codeunit 79641 "FUN Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Local_SetRangeInteger()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure Local_SetRangeTwoTexts()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange('A', 'B');
        NotInitialized();
    end;

    [Test]
    procedure Local_SetRangeTwoIntegers()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange(1, 2);
        NotInitialized();
    end;

    [Test]
    procedure Local_SetFilterEmpty()
    var
        F: FieldRef;
    begin
        asserterror F.SetFilter('');
        NotInitialized();
    end;

    [Test]
    procedure Placeholder_SetFilterInteger()
    var
        F: FieldRef;
    begin
        asserterror F.SetFilter('>%1', 1);
        NotInitialized();
    end;

    [Test]
    procedure Local_GetRangeMax()
    var
        F: FieldRef;
        R: Text;
    begin
        asserterror R := Format(F.GetRangeMax());
        NotInitialized();
    end;

    [Test]
    procedure IntegerVariable_SetRange()
    var
        F: FieldRef;
        I: Integer;
    begin
        I := 7;
        asserterror F.SetRange(I);
        NotInitialized();
    end;

    [Test]
    procedure SecondCall_SetRangeInteger()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange(1);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AfterItsValueWentToAnotherVariable_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
    begin
        G := F;
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AfterAFailedAssignment_SetRangeInteger()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        asserterror F := RR.Field(99);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AfterAByValueCallThatClearedItsCopy_SetRangeInteger()
    var
        F: FieldRef;
    begin
        ClearCopy(F);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    [Test]
    procedure AfterClearOfAnotherVariable_SetRangeInteger()
    var
        F: FieldRef;
        G: FieldRef;
    begin
        Clear(G);
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    // Two steps: ClearAll leaves the locals alone (al-vm interp.rs `clear_all`), so the variable is still never assigned.
    [Test]
    procedure AfterClearAll_SetRangeInteger()
    var
        F: FieldRef;
    begin
        ClearAll();
        asserterror F.SetRange(1);
        NotInitialized();
    end;

    local procedure ClearCopy(P: FieldRef)
    begin
        Clear(P);
    end;

    local procedure NotInitialized()
    begin
        if GetLastErrorText() <> 'Microsoft.Dynamics.Nav.Runtime.NavFieldRef variable not initialized.' then
            Error('text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'NotInitialized' then
            Error('code: %1', GetLastErrorCode());
    end;
}

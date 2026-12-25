// Shapes main answers already, on a cleared FieldRef and on one assigned from a FieldRef that holds no field: unchanged.
codeunit 79644 "FUN Answered By Main"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GF: FieldRef;

    [Test]
    procedure Cleared_SetRangeNone()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror F.SetRange();
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_SetRangeNone()
    var
        F: FieldRef;
        G: FieldRef;
    begin
        F := G;
        asserterror F.SetRange();
        NotInitialized();
    end;

    [Test]
    procedure Cleared_SetRangeText()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror F.SetRange('A');
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_SetRangeText()
    var
        F: FieldRef;
        G: FieldRef;
    begin
        F := G;
        asserterror F.SetRange('A');
        NotInitialized();
    end;

    [Test]
    procedure Cleared_SetFilterText()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror F.SetFilter('A');
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_SetFilterText()
    var
        F: FieldRef;
        G: FieldRef;
    begin
        F := G;
        asserterror F.SetFilter('A');
        NotInitialized();
    end;

    [Test]
    procedure Cleared_GetFilter()
    var
        F: FieldRef;
        RR: RecordRef;
        R: Text;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror R := F.GetFilter();
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_GetFilter()
    var
        F: FieldRef;
        G: FieldRef;
        R: Text;
    begin
        F := G;
        asserterror R := F.GetFilter();
        NotInitialized();
    end;

    [Test]
    procedure Cleared_GetRangeMin()
    var
        F: FieldRef;
        RR: RecordRef;
        R: Text;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror R := Format(F.GetRangeMin());
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_GetRangeMin()
    var
        F: FieldRef;
        G: FieldRef;
        R: Text;
    begin
        F := G;
        asserterror R := Format(F.GetRangeMin());
        NotInitialized();
    end;

    [Test]
    procedure Cleared_ValueInteger()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror F.Value(5);
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_ValueInteger()
    var
        F: FieldRef;
        G: FieldRef;
    begin
        F := G;
        asserterror F.Value(5);
        NotInitialized();
    end;

    [Test]
    procedure Cleared_Name()
    var
        F: FieldRef;
        RR: RecordRef;
        R: Text;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror R := F.Name();
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_Name()
    var
        F: FieldRef;
        G: FieldRef;
        R: Text;
    begin
        F := G;
        asserterror R := F.Name();
        NotInitialized();
    end;

    [Test]
    procedure Cleared_ValueRead()
    var
        F: FieldRef;
        RR: RecordRef;
        R: Text;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror R := Format(F.Value());
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_ValueRead()
    var
        F: FieldRef;
        G: FieldRef;
        R: Text;
    begin
        F := G;
        asserterror R := Format(F.Value());
        NotInitialized();
    end;

    [Test]
    procedure Cleared_Number()
    var
        F: FieldRef;
        RR: RecordRef;
        R: Text;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror R := Format(F.Number());
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_Number()
    var
        F: FieldRef;
        G: FieldRef;
        R: Text;
    begin
        F := G;
        asserterror R := Format(F.Number());
        NotInitialized();
    end;

    [Test]
    procedure Cleared_Record()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        RR.Open(Database::"FUN Row");
        F := RR.Field(2);
        Clear(F);
        asserterror RR := F.Record();
        NotInitialized();
    end;

    [Test]
    procedure AssignedFromUnassigned_Record()
    var
        F: FieldRef;
        G: FieldRef;
        RR: RecordRef;
    begin
        F := G;
        asserterror RR := F.Record();
        NotInitialized();
    end;

    [Test]
    procedure ClearedThenAssigned_SetRangeInteger()
    var
        F: FieldRef;
        RR: RecordRef;
    begin
        Clear(F);
        RR.Open(Database::"FUN Row");
        F := RR.Field(1);
        F.SetRange(1);
        if F.GetFilter() <> '1' then
            Error(F.GetFilter());
    end;

    [Test]
    procedure CleanAndClearedVariant_IsFieldRef()
    var
        F: FieldRef;
        V: Variant;
    begin
        Clear(F);
        V := F;
        if not V.IsFieldRef() then
            Error('no FieldRef');
    end;

    [Test]
    procedure ClearedGlobal_SetRangeText()
    var
        Dummy: Integer;
    begin
        Clear(GF);
        asserterror GF.SetRange('A');
        NotInitialized();
    end;

    [Test]
    procedure ClearedArray_SetRangeText()
    var
        A: array[2] of FieldRef;
    begin
        Clear(A);
        asserterror A[1].SetRange('A');
        NotInitialized();
    end;

    local procedure NotInitialized()
    begin
        if GetLastErrorText() <> 'Microsoft.Dynamics.Nav.Runtime.NavFieldRef variable not initialized.' then
            Error('text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'NotInitialized' then
            Error('code: %1', GetLastErrorCode());
    end;
}

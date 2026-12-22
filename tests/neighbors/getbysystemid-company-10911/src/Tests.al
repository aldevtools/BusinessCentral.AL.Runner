// GetBySystemId on a record of another company (al-runner issue 10911). R1 to R4, F1 to F5, C1 and T1 are the cells of corpus PR 2351.
// Same_ tests give the same answer on main and here. After_, With_ and Ref_ tests: what comes with
// the lookup, the cells of corpus PR 2454 (GetBySystemIdOtherCompanyEffects.al).
table 53100 "NSC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("NSC Line".Amount where("Row Id" = field(Id))); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 53101 "NSC Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Row Id"; Integer) { }
        field(3; Amount; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 53102 "NSC Shared"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 53103 "NSC Tests"
{
    Subtype = Test;

    var
        OtherCo: Label 'NSC Other Co', Locked = true;

    [Test]
    procedure R1_RowOnlyInOther()
    begin
        Setup(false, true);
        CheckRecord(OtherCo, true, 'other');
    end;

    [Test]
    procedure R2_RowOnlyInOwn()
    begin
        Setup(true, false);
        CheckRecord(OtherCo, false, '');
    end;

    [Test]
    procedure R3_SameSystemIdInBoth()
    begin
        Setup(true, true);
        CheckRecord(OtherCo, true, 'other');
    end;

    // The SystemId of no row: a miss in both companies.
    [Test]
    procedure Same_MissInBoth()
    var
        Row: Record "NSC Row";
        RR: RecordRef;
    begin
        Setup(true, true);
        Row.ChangeCompany(OtherCo);
        RR.Open(Database::"NSC Row", false, OtherCo);
        Equal(Format(Row.GetBySystemId(CreateGuid())) + Format(RR.GetBySystemId(CreateGuid())), 'NoNo');
    end;

    // The other company has the SystemId under another primary key: which row the write reaches tells the two lookups apart.
    [Test]
    procedure OtherKey_Delete()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        MoveOther();
        Row.ChangeCompany(OtherCo);
        Row.GetBySystemId(TheId());
        Row.Delete();
        Equal(RowsIn(CompanyName()) + '|' + RowsIn(OtherCo), '1=own|1=second');
    end;

    [Test]
    procedure OtherKey_RefModify()
    var
        RR: RecordRef;
    begin
        Setup(true, true);
        MoveOther();
        RR.Open(Database::"NSC Row", false, OtherCo);
        RR.GetBySystemId(TheId());
        RR.Field(2).Value := 'changed';
        RR.Modify();
        Equal(RowsIn(CompanyName()) + '|' + RowsIn(OtherCo), '1=own|1=second2=changed');
    end;

    [Test]
    procedure R4_MissUnused()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, false);
        Row.ChangeCompany(OtherCo);
        asserterror Row.GetBySystemId(TheId());
        Equal(GetLastErrorCode(), 'DB:RecordNotFound');
    end;

    [Test]
    procedure F1_RefOpenedInOther_RowOnlyThere()
    begin
        Setup(false, true);
        CheckRef(true, 'other');
    end;

    [Test]
    procedure F2_RefOpenedInOther_RowOnlyInOwn()
    begin
        Setup(true, false);
        CheckRef(false, '');
    end;

    [Test]
    procedure F3_RefOpenedInOther_SameSystemIdInBoth()
    begin
        Setup(true, true);
        CheckRef(true, 'other');
    end;

    [Test]
    procedure F5_RefChangedToOther()
    var
        RR: RecordRef;
    begin
        Setup(true, true);
        RR.Open(Database::"NSC Row");
        RR.ChangeCompany(OtherCo);
        RR.GetBySystemId(TheId());
        Equal(Format(RR.Field(2).Value), 'other');
    end;

    [Test]
    procedure Same_C1_ChangedToOwnCompany()
    begin
        Setup(true, true);
        CheckRecord(CompanyName(), true, 'own');
    end;

    [Test]
    procedure Same_NoChangeCompany()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.GetBySystemId(TheId());
        Equal(Row.Name, 'own');
    end;

    [Test]
    procedure Same_T1_TemporaryRecord()
    var
        Temp: Record "NSC Row" temporary;
        NullId: Guid;
    begin
        Temp.Id := 1;
        Temp.Name := 'temp';
        Temp.Insert();
        Temp.ChangeCompany(OtherCo);
        Temp.GetBySystemId(NullId);
        Equal(Temp.Name, 'temp');
    end;

    [Test]
    procedure Same_SharedTable()
    var
        Row: Record "NSC Shared";
    begin
        Row.Id := 1;
        Row.Name := 'shared';
        Row.SystemId := TheId();
        Row.Insert(false, true);
        Clear(Row);
        Row.ChangeCompany(OtherCo);
        Row.GetBySystemId(TheId());
        Equal(Row.Name, 'shared');
    end;

    [Test]
    procedure Same_GetByKeyInOther()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.ChangeCompany(OtherCo);
        Row.Get(1);
        Equal(Row.Name, 'other');
    end;

    [Test]
    procedure After_Modify()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.ChangeCompany(OtherCo);
        Row.GetBySystemId(TheId());
        Row.Name := Row.Name + ' changed';
        Row.Modify();
        Equal(NameIn(CompanyName()) + '|' + NameIn(OtherCo), 'own|other changed');
    end;

    [Test]
    procedure After_CalcFields()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.ChangeCompany(OtherCo);
        Row.GetBySystemId(TheId());
        Row.CalcFields(Total);
        Equal(Row.Name + Format(Row.Total), 'other20');
    end;

    [Test]
    procedure With_SetAutoCalcFields()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.ChangeCompany(OtherCo);
        Row.SetAutoCalcFields(Total);
        Row.GetBySystemId(TheId());
        Equal(Row.Name + Format(Row.Total), 'other20');
    end;

    [Test]
    procedure With_AFilterThatExcludesTheRow()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.ChangeCompany(OtherCo);
        Row.SetRange(Id, 7);
        Row.GetBySystemId(TheId());
        Equal(Row.Name, 'other');
    end;

    [Test]
    procedure After_Delete()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.ChangeCompany(OtherCo);
        Row.GetBySystemId(TheId());
        Row.Delete();
        Equal(RowsIn(CompanyName()) + '|' + RowsIn(OtherCo), '1=own|');
    end;

    [Test]
    procedure With_SetLoadFields()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.SetLoadFields(Name);
        Row.ChangeCompany(OtherCo);
        Row.GetBySystemId(TheId());
        Equal(Row.Name, 'other');
    end;

    [Test]
    procedure With_CommittedRows()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Commit();
        Row.ChangeCompany(OtherCo);
        Row.GetBySystemId(TheId());
        Equal(Row.Name, 'other');
    end;

    [Test]
    procedure With_TheOwnRowReadFirst()
    var
        Row: Record "NSC Row";
    begin
        Setup(true, true);
        Row.Get(1);
        Row.ChangeCompany(OtherCo);
        Row.GetBySystemId(TheId());
        Equal(Row.Name, 'other');
    end;

    [Test]
    procedure Ref_CalcField()
    var
        RR: RecordRef;
    begin
        Setup(true, true);
        RR.Open(Database::"NSC Row", false, OtherCo);
        RR.GetBySystemId(TheId());
        RR.Field(3).CalcField();
        Equal(Format(RR.Field(2).Value) + Format(RR.Field(3).Value), 'other20');
    end;

    [Test]
    procedure Ref_Modify()
    var
        RR: RecordRef;
    begin
        Setup(true, true);
        RR.Open(Database::"NSC Row", false, OtherCo);
        RR.GetBySystemId(TheId());
        RR.Field(2).Value := 'changed';
        RR.Modify();
        Equal(RowsIn(CompanyName()) + '|' + RowsIn(OtherCo), '1=own|1=changed');
    end;

    [Test]
    procedure Ref_GetTableOfAChangedRecord()
    var
        Row: Record "NSC Row";
        RR: RecordRef;
    begin
        Setup(true, true);
        Row.ChangeCompany(OtherCo);
        RR.GetTable(Row);
        RR.GetBySystemId(TheId());
        Equal(Format(RR.Field(2).Value), 'other');
    end;

    local procedure CheckRecord(Name: Text; Found: Boolean; RowName: Text)
    var
        Row: Record "NSC Row";
    begin
        Row.ChangeCompany(Name);
        Equal(Format(Row.GetBySystemId(TheId())), Format(Found));
        Equal(Row.Name, RowName);
    end;

    local procedure CheckRef(Found: Boolean; RowName: Text)
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NSC Row", false, OtherCo);
        Equal(Format(RR.GetBySystemId(TheId())), Format(Found));
        Equal(Format(RR.Field(2).Value), RowName);
    end;

    local procedure NameIn(Name: Text): Text
    var
        Row: Record "NSC Row";
    begin
        Row.ChangeCompany(Name);
        Row.Get(1);
        exit(Row.Name);
    end;

    // In the other company the SystemId belongs to row 2, and row 1 is another row.
    local procedure MoveOther()
    var
        Row: Record "NSC Row";
    begin
        Row.ChangeCompany(OtherCo);
        Row.Get(1);
        Row.Delete();
        Row.Init();
        Row.Id := 2;
        Row.Name := 'other';
        Row.SystemId := TheId();
        Row.Insert(false, true);
        Clear(Row.SystemId);
        Row.Id := 1;
        Row.Name := 'second';
        Row.Insert();
    end;

    // Id=Name of every row of the company.
    local procedure RowsIn(Name: Text) Rows: Text
    var
        Row: Record "NSC Row";
    begin
        Row.ChangeCompany(Name);
        if Row.FindSet() then
            repeat
                Rows += Format(Row.Id) + '=' + Row.Name;
            until Row.Next() = 0;
    end;

    // One row with the same key and SystemId in each company asked for, with a line of 10 (own) or 20 (other).
    local procedure Setup(InOwn: Boolean; InOther: Boolean)
    begin
        DeleteRowsIn(CompanyName());
        DeleteRowsIn(OtherCo);
        if InOwn then
            InsertIn(CompanyName(), 'own', 10);
        if InOther then
            InsertIn(OtherCo, 'other', 20);
    end;

    local procedure DeleteRowsIn(Name: Text)
    var
        Row: Record "NSC Row";
        Line: Record "NSC Line";
    begin
        Row.ChangeCompany(Name);
        Row.DeleteAll();
        Line.ChangeCompany(Name);
        Line.DeleteAll();
    end;

    local procedure InsertIn(Name: Text; RowName: Text; Amount: Integer)
    var
        Row: Record "NSC Row";
        Line: Record "NSC Line";
    begin
        Row.ChangeCompany(Name);
        Row.Id := 1;
        Row.Name := CopyStr(RowName, 1, 30);
        Row.SystemId := TheId();
        Row.Insert(false, true);
        Line.ChangeCompany(Name);
        Line.Id := 1;
        Line."Row Id" := 1;
        Line.Amount := Amount;
        Line.Insert();
    end;

    local procedure TheId() G: Guid
    begin
        Evaluate(G, '{6D1C2B6E-4A1F-4E1B-9C3A-7A51D0A11911}');
    end;

    local procedure Equal(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, expected %2', Got, Want);
    end;
}

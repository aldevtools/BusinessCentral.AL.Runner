// Every reader of SQLIndex and MaintainSQLIndex that takes the field by its position, not by its name in AL code.
codeunit 50104 "KP Readers"
{
    Subtype = Test;

    var
        Assert: Codeunit "KP Assert";

    local procedure FindKeyRow(var Ref: RecordRef)
    begin
        Ref.Open(Database::"Key");
        Ref.Field(1).SetRange(Database::"KP Spell");
        Ref.Field(2).SetRange(2);
        Ref.FindFirst();
    end;

    [Test]
    procedure RecordRef_TestFieldOfSqlIndex()
    var
        Ref: RecordRef;
    begin
        FindKeyRow(Ref);
        Ref.Field(6).TestField('City,Name');
    end;

    [Test]
    procedure RecordRef_TestFieldOfMaintainSqlIndex()
    var
        Ref: RecordRef;
    begin
        FindKeyRow(Ref);
        Ref.Field(8).TestField(true);
    end;

    [Test]
    procedure RecordRef_TestFieldWithoutValue()
    var
        Ref: RecordRef;
    begin
        FindKeyRow(Ref);
        Ref.Field(6).TestField();
    end;

    [Test]
    procedure RecordRef_FieldErrorOfSqlIndex()
    var
        Ref: RecordRef;
    begin
        FindKeyRow(Ref);
        asserterror Ref.Field(6).FieldError();
        if StrPos(GetLastErrorText(), 'City,Name') = 0 then
            Error('the value is not in the text');
    end;

    [Test]
    procedure RecordRef_FormatOfTheFieldRef()
    var
        Ref: RecordRef;
    begin
        FindKeyRow(Ref);
        Assert.AreEqual('City,Name', Format(Ref.Field(6)), 'Format(FieldRef)');
    end;

    [Test]
    procedure RecordRef_FormatNineOfTheFieldRef()
    var
        Ref: RecordRef;
    begin
        FindKeyRow(Ref);
        Assert.AreEqual('City,Name', Format(Ref.Field(6), 0, 9), 'Format(FieldRef, 0, 9)');
    end;

    [Test]
    procedure RecordRef_StrSubstNoOfTheFieldRef()
    var
        Ref: RecordRef;
    begin
        FindKeyRow(Ref);
        Assert.AreEqual('City,Name', StrSubstNo('%1', Ref.Field(6)), 'StrSubstNo');
    end;

    [Test]
    procedure RecordRef_GetTableThenTestField()
    var
        KeyRow: Record "Key";
        Ref: RecordRef;
    begin
        KeyRow.Get(Database::"KP Spell", 2);
        Ref.GetTable(KeyRow);
        Ref.Field(6).TestField('City,Name');
    end;

    [Test]
    procedure RecordRef_ValueIntoAnotherField()
    var
        Copy: Record "KP Copy";
        Ref: RecordRef;
        Target: RecordRef;
    begin
        FindKeyRow(Ref);
        Target.GetTable(Copy);
        Target.Field(6).Value := Ref.Field(6).Value;
        Assert.AreEqual('City,Name', Format(Target.Field(6).Value), 'copied value');
    end;

    [Test]
    procedure RecordRef_ValidateIntoAnotherField()
    var
        Copy: Record "KP Copy";
        Ref: RecordRef;
        Target: RecordRef;
    begin
        FindKeyRow(Ref);
        Target.GetTable(Copy);
        Target.Field(6).Validate(Ref.Field(6).Value);
        Assert.AreEqual('City,Name', Format(Target.Field(6).Value), 'validated value');
    end;

    [Test]
    procedure RecordRef_FilterFromTheValue()
    var
        Copy: Record "KP Copy";
        Ref: RecordRef;
    begin
        FindKeyRow(Ref);
        Copy.SetFilter(SqlIdx, '%1', Ref.Field(6).Value);
        Assert.AreEqual('City,Name', Copy.GetFilter(SqlIdx), 'filter');
    end;

    [Test]
    procedure FlowField_LookupOfSqlIndex()
    var
        Flow: Record "KP Flow";
    begin
        Flow.TableNo := Database::"KP Spell";
        Flow.CalcFields(SqlIdx, Maintained);
        Assert.AreEqual('City,Name', Flow.SqlIdx, 'Lookup of SQLIndex');
        if not Flow.Maintained then
            Error('Exist with a filter on MaintainSQLIndex');
    end;

    [Test]
    procedure FlowField_LookupOfClustered()
    var
        Flow: Record "KP Flow";
    begin
        Flow.TableNo := Database::"KP B";
        Flow.CalcFields(PrimaryClustered);
        Assert.AreEqual(false, Flow.PrimaryClustered, 'Lookup of Clustered');
    end;

    [Test]
    procedure FlowField_ExistOnClustered()
    var
        Flow: Record "KP Flow";
    begin
        Flow.TableNo := Database::"KP B";
        Flow.CalcFields(PrimaryNotClustered);
        Assert.AreEqual(true, Flow.PrimaryNotClustered, 'Exist with a filter on Clustered');
    end;
}

table 50134 "KP Flow"
{
    fields
    {
        field(1; TableNo; Integer) { }
        field(6; SqlIdx; Text[250])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Key".SQLIndex where(TableNo = field(TableNo), "No." = const(2)));
        }
        field(8; Maintained; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("Key" where(TableNo = field(TableNo), "No." = const(2), MaintainSQLIndex = const(true)));
        }
        field(10; PrimaryClustered; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Key".Clustered where(TableNo = field(TableNo), "No." = const(1)));
        }
        field(12; PrimaryNotClustered; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("Key" where(TableNo = field(TableNo), "No." = const(1), Clustered = const(false)));
        }
    }

    keys
    {
        key(PK; TableNo) { }
    }
}

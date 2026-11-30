// Field.RelationTableNo and RelationFieldNo of a TableRelation that names no field, from a source table keyed by one
// Integer field (issue 8592), one test per shape.
codeunit 50150 "NBI RFN Tests"
{
    Subtype = Test;

    local procedure Check(TableNo: Integer; FieldNo: Integer; RelTable: Integer; RelField: Integer)
    var
        F: Record Field;
    begin
        F.Get(TableNo, FieldNo);
        if (F.RelationTableNo <> RelTable) or (F.RelationFieldNo <> RelField) then
            Error('got %1/%2, expected %3/%4', F.RelationTableNo, F.RelationFieldNo, RelTable, RelField);
    end;

    [Test]
    procedure Measured_CodeToIntCode()
    begin
        Check(Database::"NBI Int Src", 10, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Measured_CodeToCodeInt()
    begin
        Check(Database::"NBI Int Src", 11, Database::"NBI Code Int", 0);
    end;

    [Test]
    procedure Measured_IntToIntCode()
    begin
        Check(Database::"NBI Int Src", 12, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Measured_IntToCodeInt()
    begin
        Check(Database::"NBI Int Src", 13, Database::"NBI Code Int", 0);
    end;

    [Test]
    procedure Measured_Code10ToIntCode()
    begin
        Check(Database::"NBI Int Src", 14, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Measured_Code10ToCodeInt()
    begin
        Check(Database::"NBI Int Src", 15, Database::"NBI Code Int", 0);
    end;

    [Test]
    procedure Control_OneCode()
    begin
        Check(Database::"NBI Int Src", 20, Database::"NBI One Code", 0);
    end;

    [Test]
    procedure Control_NamedK2()
    begin
        Check(Database::"NBI Int Src", 21, Database::"NBI Int Code", 2);
    end;

    [Test]
    procedure Main_CodeToCodeCode()
    begin
        Check(Database::"NBI Int Src", 22, Database::"NBI Code Code", 0);
    end;

    [Test]
    procedure Neighbor_KeyFieldToIntCode()
    begin
        Check(Database::"NBI Int Src", 1, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Neighbor_TextToIntCode()
    begin
        Check(Database::"NBI Int Src", 30, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Neighbor_Code30ToIntCode()
    begin
        Check(Database::"NBI Int Src", 31, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Neighbor_NotBlankCodeToIntCode()
    begin
        Check(Database::"NBI Int Src", 32, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Neighbor_CodeToIntCode10()
    begin
        Check(Database::"NBI Int Src", 33, Database::"NBI Int Code10", 0);
    end;

    [Test]
    procedure Neighbor_IntToIntInt()
    begin
        Check(Database::"NBI Int Src", 34, Database::"NBI Int Int", 0);
    end;

    [Test]
    procedure Neighbor_ConstWhereCodeToIntCode()
    begin
        Check(Database::"NBI Int Src", 35, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Neighbor_BigIntToIntCode()
    begin
        Check(Database::"NBI Int Src", 36, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Neighbor_BigIntKeySource()
    begin
        Check(Database::"NBI BigInt Src", 10, Database::"NBI Int Code", 0);
    end;

    [Test]
    procedure Neighbor_IntIntKeySource()
    begin
        Check(Database::"NBI Int Int Src", 10, Database::"NBI Int Code", 0);
    end;
}

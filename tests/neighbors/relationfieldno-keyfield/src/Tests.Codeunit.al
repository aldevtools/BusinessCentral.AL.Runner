// Field.RelationTableNo and RelationFieldNo of a TableRelation that names no field, when the related field is its table's
// only key field (issue 8592), one test per shape.
codeunit 50150 "NBK RFN Tests"
{
    Subtype = Test;

    local procedure Check(TableNo: Integer; RelTable: Integer)
    var
        F: Record Field;
    begin
        F.Get(TableNo, 1);
        if (F.RelationTableNo <> RelTable) or (F.RelationFieldNo <> 0) then
            Error('got %1/%2, expected %3/0', F.RelationTableNo, F.RelationFieldNo, RelTable);
    end;

    [Test]
    procedure Measured_IntKeyToIntCode()
    begin
        Check(Database::"NBK IntPK IntCode", Database::"NBK Int Code");
    end;

    [Test]
    procedure Measured_IntKeyToCodeInt()
    begin
        Check(Database::"NBK IntPK CodeInt", Database::"NBK Code Int");
    end;

    [Test]
    procedure Measured_IntKeyNotBlankToIntCode()
    begin
        Check(Database::"NBK IntPK IntCode NB", Database::"NBK Int Code");
    end;

    [Test]
    procedure Measured_IntKeyNotBlankToCodeInt()
    begin
        Check(Database::"NBK IntPK CodeInt NB", Database::"NBK Code Int");
    end;

    [Test]
    procedure Measured_CodeKeyToIntCode()
    begin
        Check(Database::"NBK CodePK IntCode", Database::"NBK Int Code");
    end;

    [Test]
    procedure Measured_CodeKeyToCodeInt()
    begin
        Check(Database::"NBK CodePK CodeInt", Database::"NBK Code Int");
    end;

    [Test]
    procedure Control_IntKeyToKeyFive()
    begin
        Check(Database::"NBK IntPK KeyFive", Database::"NBK Key Five");
    end;

    [Test]
    procedure Rule_IntKeyToKeyOne()
    begin
        Check(Database::"NBK IntPK KeyOne", Database::"NBK Key One");
    end;

    [Test]
    procedure Rule_IntKeyNotBlankToKeyFive()
    begin
        Check(Database::"NBK IntPK KeyFive NB", Database::"NBK Key Five");
    end;

    [Test]
    procedure Rule_Code10KeyToIntCode()
    begin
        Check(Database::"NBK Code10PK IntCode", Database::"NBK Int Code");
    end;

    [Test]
    procedure Rule_TextKeyToIntCode()
    begin
        Check(Database::"NBK TextPK IntCode", Database::"NBK Int Code");
    end;

    [Test]
    procedure Rule_CodeKeyNotBlankToIntCode()
    begin
        Check(Database::"NBK CodePK IntCode NB", Database::"NBK Int Code");
    end;

    [Test]
    procedure Rule_IntKeyConstWhereToIntCode()
    begin
        Check(Database::"NBK IntPK IntCode Where", Database::"NBK Int Code");
    end;

    [Test]
    procedure Rule_IntKeyToIntCode10()
    begin
        Check(Database::"NBK IntPK IntCode10", Database::"NBK Int Code10");
    end;

    [Test]
    procedure Rule_CodeKeyToCodeCode()
    begin
        Check(Database::"NBK CodePK CodeCode", Database::"NBK Code Code");
    end;

    [Test]
    procedure Rule_FirstOfIntCodeKeyToIntCode()
    begin
        Check(Database::"NBK IntCodePK First", Database::"NBK Int Code");
    end;

    [Test]
    procedure Rule_FirstOfIntIntKeyToIntCode()
    begin
        Check(Database::"NBK IntIntPK First", Database::"NBK Int Code");
    end;

    // Not measured: refused on both, last so that no test runs after it.
    [Test]
    procedure Refused_BigIntKeyToIntCode()
    begin
        Check(Database::"NBK BigIntPK IntCode", Database::"NBK Int Code");
    end;
}

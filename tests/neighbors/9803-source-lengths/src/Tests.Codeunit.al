// Field.RelationFieldNo of a TableRelation that names no field (issue 9803), one test per shape.
codeunit 50250 "NB SL Tests"
{
    Subtype = Test;

    local procedure Check(FieldNo: Integer; RelTable: Integer; RelField: Integer)
    var
        F: Record Field;
    begin
        F.Get(Database::"NB SL Source", FieldNo);
        if (F.RelationTableNo <> RelTable) or (F.RelationFieldNo <> RelField) then
            Error('got %1/%2, expected %3/%4', F.RelationTableNo, F.RelationFieldNo, RelTable, RelField);
    end;

    [Test]
    procedure Measured_FlowFilter2048()
    begin
        Check(10, Database::"NB SL Target", 0);
    end;

    [Test]
    procedure Measured_FlowFilter250()
    begin
        Check(11, Database::"NB SL Target", 0);
    end;

    [Test]
    procedure Measured_Normal50()
    begin
        Check(12, Database::"NB SL Target", 0);
    end;

    [Test]
    procedure Measured_FlowFilter2048ToCode20()
    begin
        Check(13, Database::"NB SL Target Code20", 0);
    end;

    [Test]
    procedure Measured_FlowFilter2048ConstWhere()
    begin
        Check(14, Database::"NB SL Target", 0);
    end;

    [Test]
    procedure Control_NamedField()
    begin
        Check(15, Database::"NB SL Target", 1);
    end;

    [Test]
    procedure NotMeasured_FlowFilter40()
    begin
        Check(20, Database::"NB SL Target", 0);
    end;

    [Test]
    procedure NotMeasured_Normal50Where()
    begin
        Check(21, Database::"NB SL Target", 0);
    end;

    [Test]
    procedure NotMeasured_FlowFilter2048NotBlank()
    begin
        Check(22, Database::"NB SL Target", 0);
    end;
}

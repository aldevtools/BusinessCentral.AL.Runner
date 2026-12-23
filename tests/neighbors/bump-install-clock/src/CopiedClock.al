// Table "ICD Own" of the dependency app is written by one install routine, which fills At with CurrentDateTime.
table 50330 "IC At Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Latest; DateTime)
        {
            FieldClass = FlowField;
            CalcFormula = max("ICD Own".At);
        }
    }
    keys { key(PK; Id) { } }
}

query 50341 "IC At"
{
    elements
    {
        dataitem(Own; "ICD Own")
        {
            column(At; At) { }
        }
    }
}

codeunit 50331 "IC Copied Clock Tests"
{
    Subtype = Test;

    [Test]
    procedure OneRoutineTable_ModifiedAt()
    var
        Own: Record "ICD Own";
    begin
        Own.Get(1);
        if Own.SystemModifiedAt >= CurrentDateTime() then
            Error('modified %1', Own.SystemModifiedAt);
    end;

    [Test]
    procedure FilledField_Read()
    var
        Own: Record "ICD Own";
    begin
        Own.Get(1);
        if Own.At >= CurrentDateTime() then
            Error('at %1', Own.At);
    end;

    [Test]
    procedure FilledField_Filter()
    var
        Own: Record "ICD Own";
    begin
        Own.SetFilter(At, '<%1', CurrentDateTime());
        if Own.Count() <> 2 then
            Error('%1 rows', Own.Count());
    end;

    [Test]
    procedure FilledField_Sort()
    var
        Own: Record "ICD Own";
    begin
        Own.SetCurrentKey(At);
        Own.FindFirst();
    end;

    [Test]
    procedure FilledField_Query()
    var
        At: Query "IC At";
    begin
        At.Open();
        At.Read();
        if At.At >= CurrentDateTime() then
            Error('at %1', At.At);
    end;

    [Test]
    procedure FilledField_FlowField()
    var
        Host: Record "IC At Host";
    begin
        Host.Insert();
        Host.CalcFields(Latest);
        if Host.Latest >= CurrentDateTime() then
            Error('latest %1', Host.Latest);
    end;
}

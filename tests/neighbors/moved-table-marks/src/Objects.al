// The Moved stub of the dependency's table 50600: a pair whose live table comes from a dependency package, which the pinned
// corpus does not measure (assumption moved-table-stub-of-dependency).
table 50600 "MTM Row"
{
    DataClassification = SystemMetadata;
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to the live app';
    ObsoleteTag = '1.0';
    MovedTo = '0b6f2a71-5c3d-4e18-9a47-1f7d3c5e9b02';
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50601 "MTM Reader"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Row Id"; Integer) { TableRelation = "MTM Row".Id; }
        field(3; Rows; Integer) { FieldClass = FlowField; CalcFormula = count("MTM Row"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50602 "MTM Plain"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 50603 "MTM Page"
{
    SourceTable = "MTM Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
}
query 50604 "MTM Query"
{
    elements { dataitem(Row; "MTM Row") { column(Id; Id) { } } }
}
report 50605 "MTM Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(Row; "MTM Row") { } }
}
codeunit 50606 "MTM Single"
{
    SingleInstance = true;
    var
        Row: Record "MTM Row";

    procedure Fill()
    begin
        Row.Name := 'held';
    end;

    procedure Held(): Text
    begin
        exit(Row.Name);
    end;
}

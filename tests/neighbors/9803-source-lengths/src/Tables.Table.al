// Invented tables: a source keyed by one Code[10] field with fields that relate to a target without naming a field (issue 9803).
table 50200 "NB SL Target"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Name; Text[50]) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50201 "NB SL Target Code20"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50202 "NB SL Source"
{
    fields
    {
        field(1; "Primary Key"; Code[10]) { }
        field(10; FlowFilter2048; Code[2048]) { FieldClass = FlowFilter; TableRelation = "NB SL Target"; }
        field(11; FlowFilter250; Code[250]) { FieldClass = FlowFilter; TableRelation = "NB SL Target"; }
        field(12; Normal50; Code[50]) { TableRelation = "NB SL Target"; }
        field(13; FlowFilter2048ToCode20; Code[2048]) { FieldClass = FlowFilter; TableRelation = "NB SL Target Code20"; }
        field(14; FlowFilter2048Where; Code[2048]) { FieldClass = FlowFilter; TableRelation = "NB SL Target" where(Name = const('X')); }
        field(15; FlowFilterNamed; Code[2048]) { FieldClass = FlowFilter; TableRelation = "NB SL Target".Code; }
        // Not measured: main refused them, the rule covers them.
        field(20; FlowFilter40; Code[40]) { FieldClass = FlowFilter; TableRelation = "NB SL Target"; }
        field(21; Normal50Where; Code[50]) { TableRelation = "NB SL Target" where(Name = const('X')); }
        field(22; FlowFilter2048NotBlank; Code[2048]) { FieldClass = FlowFilter; NotBlank = true; TableRelation = "NB SL Target"; }
    }
    keys { key(PK; "Primary Key") { Clustered = true; } }
}

table 79850 "NB G1 Parent"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Integer) { }
    }
    keys { key(PK; Id) { } }
}

table 79851 "NB G1 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Kind; Integer) { }
        field(4; Amount; Integer) { }
        field(5; "Lookup Kind"; Integer) { FieldClass = FlowField; CalcFormula = lookup("NB G1 Parent".Kind where(Id = field(Id))); }
        field(6; "Has Parent"; Boolean) { FieldClass = FlowField; CalcFormula = exist("NB G1 Parent" where(Id = field(Id), Kind = const(1))); }
        field(7; "Parent Count"; Integer) { FieldClass = FlowField; CalcFormula = count("NB G1 Parent" where(Id = field(Id), Kind = const(1))); }
        field(8; "Parent Sum"; Integer) { FieldClass = FlowField; CalcFormula = sum("NB G1 Parent".Kind where(Id = field(Id))); }
        field(9; Rate; Decimal) { }
    }
    keys { key(PK; Id) { } }
}

// Key fields of three more types.
table 79853 "NB G1 Code Key"
{
    fields { field(1; K; Code[10]) { } }
    keys { key(PK; K) { } }
}

table 79854 "NB G1 Text Key"
{
    fields { field(1; K; Text[10]) { } }
    keys { key(PK; K) { } }
}

table 79855 "NB G1 Guid Key"
{
    fields { field(1; K; Guid) { } }
    keys { key(PK; K) { } }
}

// One table per test of a set of views: such a set exists only on a table with no set before it.
table 79856 "NB G1 View Delete"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}

table 79857 "NB G1 View Modify"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}

table 79858 "NB G1 View Empty"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}

table 79859 "NB G1 View Range"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}

table 79860 "NB G1 View Filter"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { } }
}

// The global database triggers are on for one table of a set of views.
codeunit 79861 "NB G1 Trigger Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if not (TableId in [Database::"NB G1 View Modify", Database::"NB G1 Triggered"]) then
            exit;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
    end;
}

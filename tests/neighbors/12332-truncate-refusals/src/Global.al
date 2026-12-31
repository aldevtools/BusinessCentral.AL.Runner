// A table with the OnDatabaseDelete event enabled and a FlowField: a filter on it there is not measured.
table 50112 "TR Global"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("TR Before");
        }
    }
    keys { key(PK; Id) { } }
}

codeunit 50112 "TR Global Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"TR Global" then
            OnDatabaseDelete := true;
    end;
}

codeunit 50152 "TR Noop"
{
    trigger OnRun()
    begin
    end;
}

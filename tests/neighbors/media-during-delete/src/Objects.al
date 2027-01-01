// One table per route, so that a subscriber on one table cannot change what another test reads.
table 97100 "NB MDD Watched"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 97101 "NB MDD Plain"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 97102 "NB MDD Two Media"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Media) { }
        field(3; Other; Media) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 97103 "NB MDD Blob"
{
    TableType = Temporary;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 97104 "NB MDD Seen"
{
    SingleInstance = true;

    var
        Text: TextBuilder;

    procedure Reset()
    begin
        Text.Clear();
    end;

    procedure Add(Value: Text)
    begin
        Text.Append(Value);
    end;

    procedure Get(): Text
    begin
        exit(Text.ToText());
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Watched", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "NB MDD Watched")
    begin
        Add('d' + Format(Rec.Content.HasValue()) + Format(Rec.Pics.Count()) + ';');
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Watched", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "NB MDD Watched"; var xRec: Record "NB MDD Watched")
    begin
        Add('m' + Format(xRec.Content.HasValue()) + ';');
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Two Media", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterTwo(var Rec: Record "NB MDD Two Media")
    begin
        Add('t' + Format(Rec.Content.HasValue()) + Format(Rec.Other.HasValue()) + ';');
    end;
}

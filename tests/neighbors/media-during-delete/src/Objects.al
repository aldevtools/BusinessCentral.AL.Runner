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
        field(4; Note; Text[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 97108 "NB MDD Two Sets"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Pics; MediaSet) { }
        field(3; More; MediaSet) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 97109 "NB MDD Set Only"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Pics; MediaSet) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 97110 "NB MDD Card"
{
    PageType = Card;
    SourceTable = "NB MDD Plain";

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note)
            {
                trigger OnValidate()
                begin
                    Clear(Rec.Content);
                end;
            }
        }
    }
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

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Two Sets", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterTwoSets(var Rec: Record "NB MDD Two Sets")
    begin
        Add('s' + Format(Rec.Pics.Count()) + Format(Rec.More.Count()) + ';');
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Set Only", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterSetOnly(var Rec: Record "NB MDD Set Only")
    begin
        Add('o' + Format(Rec.Pics.Count()) + ';');
    end;
}

// The delete event of row 1 clears the Media of row 2, which holds the same one.
table 97111 "NB MDD Nested"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Media) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 97112 "NB MDD Nested Clear"
{
    SingleInstance = true;

    var
        ByRecordRef: Boolean;

    procedure Reset(NewByRecordRef: Boolean)
    begin
        ByRecordRef := NewByRecordRef;
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Nested", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "NB MDD Nested")
    var
        Second: Record "NB MDD Nested";
        Ref: RecordRef;
    begin
        if Rec."No." <> 1 then
            exit;
        Second.Get(2);
        Clear(Second.Content);
        if ByRecordRef then begin
            Ref.GetTable(Second);
            Ref.Modify();
        end else
            Second.Modify();
    end;
}

// The delete event of row 1 clears, through a RecordRef, the MediaSet of row 2, which holds the same one.
table 97113 "NB MDD Nested Set"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Pics; MediaSet) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 97115 "NB MDD Nested Set Clear"
{
    [EventSubscriber(ObjectType::Table, Database::"NB MDD Nested Set", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "NB MDD Nested Set")
    var
        Second: Record "NB MDD Nested Set";
        Ref: RecordRef;
    begin
        if Rec."No." <> 1 then
            exit;
        Second.Get(2);
        Clear(Second.Pics);
        Ref.GetTable(Second);
        Ref.Modify();
    end;
}

// The OnDelete trigger clears the Media of a row of another table, which holds the same one.
table 97114 "NB MDD Trigger"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Media) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnDelete()
    var
        Holder: Record "NB MDD Plain";
    begin
        Holder.Get(1);
        Clear(Holder.Content);
        Holder.Modify();
    end;
}

// A row of Tenant Report Layout needs the report it belongs to.
report 97118 "NB MDD Report"
{
}

codeunit 97117 "NB MDD More Events"
{
    var
        Seen: Codeunit "NB MDD Seen";

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Trigger", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterTrigger(var Rec: Record "NB MDD Trigger")
    begin
        Seen.Add('d' + Format(Rec.Content.HasValue()) + ';');
    end;

    [EventSubscriber(ObjectType::Table, Database::"Tenant Report Layout", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterPlatformRow(var Rec: Record "Tenant Report Layout")
    begin
        Seen.Add('d' + Format(Rec.Layout.HasValue()) + ';');
    end;
}

// Delete and Modify events that read no media, unless a test asks for the Tenant Media count.
table 97106 "NB MDD Silent"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Media) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 97107 "NB MDD Quiet"
{
    SingleInstance = true;

    var
        CountMedia: Boolean;
        Calls: Integer;

    procedure Reset(NewCountMedia: Boolean)
    begin
        CountMedia := NewCountMedia;
        Calls := 0;
    end;

    procedure Get(): Integer
    begin
        exit(Calls);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Silent", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "NB MDD Silent")
    var
        TenantMedia: Record "Tenant Media";
    begin
        Calls += 1;
        if CountMedia then
            Calls := 100 + TenantMedia.Count();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB MDD Silent", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "NB MDD Silent")
    begin
        Calls += 1;
    end;
}

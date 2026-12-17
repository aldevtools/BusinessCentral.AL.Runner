// Neighbor app of al-runner issue 10842: the Media and MediaSet items a DeleteAll lets go of (delete-all-media-set-first-row).
// Every table has a Media and a MediaSet field unless its name says otherwise.
table 50230 "NB DAM Plain"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Grp; Integer) { }
        field(5; Other; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByGrp; Grp) { }
    }
}

table 50231 "NB DAM Trig"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    begin
    end;
}

table 50232 "NB DAM Sub"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50233 "NB DAM Ext"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50234 "NB DAM Ext X" extends "NB DAM Ext"
{
    trigger OnAfterDelete()
    begin
    end;
}

table 50235 "NB DAM PicOnly"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50236 "NB DAM TwoSets"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; PicsA; MediaSet) { }
        field(4; PicsB; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50237 "NB DAM Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB DAM Sub", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure OnBeforeDelete(var Rec: Record "NB DAM Sub")
    begin
    end;
}

// Neighbors of the round that bounds the rule (filter group, load list, OnDelete callee with a dialog): main's answer.
table 50246 "NB DAM Sr"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    begin
        Rec.SetRange(Id, Rec.Id);
    end;
}

table 50247 "NB DAM Confirm"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    var
        Asker: Codeunit "NB DAM Asker";
    begin
        Asker.Ask();
    end;
}

codeunit 50248 "NB DAM Asker"
{
    procedure Ask()
    begin
        if Confirm('Delete the row?') then;
    end;
}

table 50254 "NB DAM CountConfirm"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    var
        Asker: Codeunit "NB DAM CountAsker";
    begin
        Asker.Ask();
    end;
}

// The Confirm of `NB DAM Asker`, after a read of a list held by a global variable of the codeunit.
codeunit 50255 "NB DAM CountAsker"
{
    var
        Seen: List of [Text];

    procedure Ask()
    var
        N: Integer;
    begin
        N := Seen.Count();
        if Confirm('Delete the row?') then;
    end;
}

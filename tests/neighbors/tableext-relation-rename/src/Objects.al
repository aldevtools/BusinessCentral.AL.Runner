table 50100 "TR Target A" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "TR Target B" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50102 "TR Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y; }
        field(3; Ref; Code[20]) { }
        field(4; Named; Code[20]) { TableRelation = "TR Target A".Code; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
tableextension 50110 "TR Host Named Ext" extends "TR Host"
{
    fields { modify(Named) { TableRelation = if (Kind = const(Y)) "TR Target B"; } }
}
tableextension 50103 "TR Host Ext" extends "TR Host"
{
    fields
    {
        modify(Ref) { TableRelation = if (Kind = const(X)) "TR Target A"; }
    }
}
tableextension 50104 "TR Host Ext 2" extends "TR Host"
{
    fields
    {
        modify(Ref) { TableRelation = "TR Target B"; }
    }
}
// A trigger that fills the referencing table during the rename.
table 50105 "TR Trigger Target"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }

    trigger OnRename()
    var
        Host: Record "TR Trigger Host";
    begin
        Host.Id := 1;
        Host.Ref := 'OLD';
        Host.Insert();
    end;
}
table 50106 "TR Trigger Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y; }
        field(3; Ref; Code[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
tableextension 50107 "TR Trigger Host Ext" extends "TR Trigger Host"
{
    fields { modify(Ref) { TableRelation = if (Kind = const(X)) "TR Target B"; } }
}
tableextension 50108 "TR Trigger Host Ext 2" extends "TR Trigger Host"
{
    fields { modify(Ref) { TableRelation = "TR Trigger Target"; } }
}

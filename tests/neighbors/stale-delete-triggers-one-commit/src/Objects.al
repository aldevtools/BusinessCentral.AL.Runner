table 51300 "SDN Trigger"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('trigger');
    end;
}

table 51301 "SDN Events"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 51302 "SDN Writes Own"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Other: Record "SDN Writes Own";
    begin
        Other."No." := 'Z';
        Other.Insert();
    end;
}

table 51303 "SDN Commits"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Commit();
    end;
}

table 51304 "SDN Locks"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Other: Record "SDN Dependent";
    begin
        Other.LockTable();
        if Other.FindFirst() then;
    end;
}

table 51305 "SDN Reloads"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Rec.Get("No.");
    end;
}

table 51306 "SDN Extended"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('trigger');
    end;
}

table 51309 "SDN Dependent"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

tableextension 51310 "SDN Extension" extends "SDN Extended"
{
    trigger OnDelete()
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('extension');
    end;
}

codeunit 51311 "SDN Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Reset()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Get(): Text
    begin
        exit(Entries);
    end;
}

codeunit 51312 "SDN Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"SDN Events", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure Before(var Rec: Record "SDN Events"; RunTrigger: Boolean)
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('before');
    end;

    [EventSubscriber(ObjectType::Table, Database::"SDN Events", 'OnAfterDeleteEvent', '', false, false)]
    local procedure After(var Rec: Record "SDN Events"; RunTrigger: Boolean)
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('after');
    end;
}

table 51307 "SDN Inserts Other"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Dependent: Record "SDN Dependent";
    begin
        Dependent.Init();
        Dependent."No." := 'NEW';
        Dependent.Insert();
    end;
}

table 51313 "SDN Db All"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('trigger');
    end;
}

table 51314 "SDN Db Others"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('trigger');
    end;
}

table 51315 "SDN Db Raises"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('trigger');
    end;
}

table 51325 "SDN Db Some"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "SDN Log";
    begin
        Log.Add('trigger');
    end;
}

// "SDN Db All": the four database triggers on, as Base Application sets them for many tables. "SDN Db Others": all but delete. "SDN Db Some": modify only.
codeunit 51316 "SDN Database Triggers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if (TableId = Database::"SDN Db All") or (TableId = Database::"SDN Db Others") then begin
            OnDatabaseInsert := true;
            OnDatabaseModify := true;
            OnDatabaseRename := true;
        end;
        if (TableId = Database::"SDN Db All") or (TableId = Database::"SDN Db Raises") then
            OnDatabaseDelete := true;
        if TableId = Database::"SDN Db Some" then
            OnDatabaseModify := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure Deleted(RecRef: RecordRef)
    var
        Log: Codeunit "SDN Log";
    begin
        if RecRef.Number() = Database::"SDN Db All" then
            Log.Add('db(' + Format(RecRef.Field(2).Value()) + ')');
        if RecRef.Number() = Database::"SDN Db Raises" then
            Error('SDN database subscriber refuses.');
    end;
}

table 51330 "SDN Raise"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Error('x');
    end;
}

table 51331 "SDN Commit Raise"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Commit();
        Error('x');
    end;
}

table 51332 "SDN Write Commit Raise"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Other: Record "SDN Dependent";
    begin
        Other."No." := 'Z';
        Other.Insert();
        Commit();
        Error('x');
    end;
}

table 51333 "SDN Lock Raise"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Other: Record "SDN Dependent";
    begin
        Other.LockTable();
        if Other.FindFirst() then;
        Error('x');
    end;
}

table 51334 "SDN Own Raise"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Other: Record "SDN Own Raise";
    begin
        Other."No." := 'Z';
        Other.Insert();
        Error('x');
    end;
}

table 51335 "SDN Sub Raise"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 51336 "SDN Sub Commit Raise"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 51340 "SDN Sub Raise S"
{
    [EventSubscriber(ObjectType::Table, Database::"SDN Sub Raise", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure Before(var Rec: Record "SDN Sub Raise"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() then
            exit;
        Error('sub');
    end;
}

codeunit 51341 "SDN Sub Commit Raise S"
{
    [EventSubscriber(ObjectType::Table, Database::"SDN Sub Commit Raise", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure Before(var Rec: Record "SDN Sub Commit Raise"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() then
            exit;
        Commit();
        Error('sub');
    end;
}

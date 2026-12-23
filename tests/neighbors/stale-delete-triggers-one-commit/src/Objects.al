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

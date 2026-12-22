// Neighbors of review round 2 of the xRec call shape of records/insert_delete_xrec.rs (corpus PR 1794): every cell's table
// extension declares all six insert and delete triggers and is in the app under test; the record had no Record.Copy; the call
// stands in a test method or a procedure it called, not in a handler.
codeunit 50950 "NXR Log"
{
    SingleInstance = true;
    var
        Lines: Text;
        Mode: Text;

    procedure Add(Line: Text)
    begin
        Lines += Line + '|';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure Reset(NewMode: Text)
    begin
        Lines := '';
        Mode := NewMode;
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;
}

// An extension without OnBefore... (only OnAfterInsert), and the table's OnInsert reads xRec.
table 50951 "NXR Calm"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('T.OnInsert x=' + xRec.Name);
    end;
}

tableextension 50952 "NXR Calm Ext" extends "NXR Calm"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('E.OnAfterInsert');
    end;
}

// An extension that declares the insert triggers only, and reads xRec there.
table 50953 "NXR Part"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 50954 "NXR Part Ext" extends "NXR Part"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('E.OnBeforeInsert x=' + xRec.Name);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('E.OnInsert x=' + xRec.Name);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('E.OnAfterInsert x=' + xRec.Name);
    end;
}

// An extension that declares all six triggers and reads xRec in each, as every cell of corpus PR 1794.
table 50955 "NXR Full"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('T.OnInsert x=' + xRec.Name);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('T.OnDelete x=' + xRec.Name);
    end;
}

tableextension 50956 "NXR Full Ext" extends "NXR Full"
{
    trigger OnBeforeInsert()
    begin
        Probe('E.OnBeforeInsert');
    end;

    trigger OnInsert()
    begin
        Probe('E.OnInsert');
    end;

    trigger OnAfterInsert()
    begin
        Probe('E.OnAfterInsert');
    end;

    trigger OnBeforeDelete()
    begin
        Probe('E.OnBeforeDelete');
    end;

    trigger OnDelete()
    begin
        Probe('E.OnDelete');
    end;

    trigger OnAfterDelete()
    begin
        Probe('E.OnAfterDelete');
    end;

    local procedure Probe(TriggerName: Text)
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add(TriggerName + ' x=' + xRec.Name);
    end;
}

// One extension whose OnBeforeInsert counts Rec and does not read xRec (part (2), corpus PR 1611); the table reads xRec.
table 50957 "NXR Quiet"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('T.OnInsert x=' + xRec.Name);
    end;
}

tableextension 50958 "NXR Quiet Ext" extends "NXR Quiet"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('E.OnBeforeInsert count=' + Format(Rec.Count()));
    end;
}

table 50959 "NXR Kick"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 50960 "NXR Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"NXR Calm", 'OnBeforeInsertEvent', '', false, false)]
    local procedure CalmBeforeInsert(var Rec: Record "NXR Calm"; RunTrigger: Boolean)
    var
        Log: Codeunit "NXR Log";
    begin
        if Log.GetMode() = 'calmwrite' then
            Rec.Name := 'B';
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXR Kick", 'OnAfterInsertEvent', '', false, false)]
    local procedure KickAfterInsert(var Rec: Record "NXR Kick"; RunTrigger: Boolean)
    var
        Log: Codeunit "NXR Log";
        Quiet: Record "NXR Quiet";
    begin
        if Log.GetMode() <> 'kick' then
            exit;
        Quiet."Entry No." := 1;
        Quiet.Name := 'A';
        Quiet.Insert(true);
    end;
}

page 50961 "NXR Page"
{
    PageType = Card;
    SourceTable = "NXR Kick";

    layout
    {
        area(Content)
        {
            field(EntryNo; Rec."Entry No.") { }
        }
    }
}

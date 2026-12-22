// Neighbor shapes of the same-dependency-app cell (not in corpus PR 1812): a table with a subscriber, Rename triggers, two
// extensions in the table's app, and a trigger only some extensions declare.

table 78353 "XA XSD Sub"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78354 "XA XSD Sub Ext" extends "XA XSD Sub"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('A.I x=' + xRec.Name);
    end;
}

table 78355 "XA XSD Ren"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78356 "XA XSD Ren Ext" extends "XA XSD Ren"
{
    trigger OnBeforeRename()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('A.BR x=' + Format(xRec."Entry No."));
    end;

    trigger OnRename()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('A.R x=' + Format(xRec."Entry No."));
    end;
}

table 78357 "XA XSD Two"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78358 "XA XSD Two Ext 1" extends "XA XSD Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('A1.I x=' + xRec.Name);
    end;
}

tableextension 78359 "XA XSD Two Ext 2" extends "XA XSD Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('A2.I x=' + xRec.Name);
    end;
}

table 78360 "XA XSD Part"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78361 "XA XSD Part Ext" extends "XA XSD Part"
{
    trigger OnModify()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('A.M');
    end;
}

table 78362 "XA XSD Three"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78363 "XA XSD Three Ext" extends "XA XSD Three"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('A.I x=' + xRec.Name);
    end;
}

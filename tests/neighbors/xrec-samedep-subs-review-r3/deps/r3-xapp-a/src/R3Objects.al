// Tables of XApp A placed as the Same tables of corpus PR 1812 XRecSameDepTests.al (the table and one extension in XApp A,
// one more in the app under test, with a lower id), no subscriber. Every extension declares the three rename triggers;
// which bodies hold code differs per table.
codeunit 78450 "XA R3 Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure Reset()
    begin
        Lines := '';
    end;
}

// XApp A's triggers are empty; the app under test's OnRename logs.
table 78451 "XA R3 One"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78452 "XA R3 One Ext" extends "XA R3 One"
{
    trigger OnBeforeRename()
    begin
    end;

    trigger OnRename()
    begin
    end;

    trigger OnAfterRename()
    begin
    end;
}

// XApp A's OnBeforeRename logs, the app under test's OnAfterRename logs: never two bodies with code on one trigger.
table 78453 "XA R3 Split"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78454 "XA R3 Split Ext" extends "XA R3 Split"
{
    trigger OnBeforeRename()
    var
        Log: Codeunit "XA R3 Log";
    begin
        Log.Add('A before');
    end;

    trigger OnRename()
    begin
    end;

    trigger OnAfterRename()
    begin
    end;
}

// Every trigger has an empty body; XApp A's declare a local variable.
table 78455 "XA R3 Locals"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78456 "XA R3 Locals Ext" extends "XA R3 Locals"
{
    trigger OnBeforeRename()
    var
        Log: Codeunit "XA R3 Log";
    begin
    end;

    trigger OnRename()
    var
        Log: Codeunit "XA R3 Log";
    begin
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "XA R3 Log";
    begin
    end;
}

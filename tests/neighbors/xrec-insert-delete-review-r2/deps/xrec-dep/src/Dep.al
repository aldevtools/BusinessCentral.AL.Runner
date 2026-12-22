// A dependency app of the neighbor app (not Microsoft's): a table with its table extension, and a table whose extension is in
// the app under test.
table 50980 "NXR Dep Row"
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
    begin
        LastXRecName := xRec.Name;
    end;

    var
        LastXRecName: Text;
}

tableextension 50981 "NXR Dep Row Ext" extends "NXR Dep Row"
{
    trigger OnBeforeInsert()
    begin
        Seen := xRec.Name;
    end;

    trigger OnInsert()
    begin
        Seen := xRec.Name;
    end;

    trigger OnAfterInsert()
    begin
        Seen := xRec.Name;
    end;

    trigger OnBeforeDelete()
    begin
        Seen := xRec.Name;
    end;

    trigger OnDelete()
    begin
        Seen := xRec.Name;
    end;

    trigger OnAfterDelete()
    begin
        Seen := xRec.Name;
    end;

    var
        Seen: Text;
}

table 50982 "NXR Dep Table"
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
    begin
        LastXRecName := xRec.Name;
    end;

    var
        LastXRecName: Text;
}

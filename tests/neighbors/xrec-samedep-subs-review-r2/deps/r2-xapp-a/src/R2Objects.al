// Tables of XApp A placed as the Same tables of corpus PR 1812 XRecSameDepTests.al (the table and one extension in XApp A),
// with no subscriber of any event. The extensions' triggers read what the cells do not log in a trigger: the row record's
// filters and current key (the cells log them in subscribers only).
codeunit 78430 "XA R2 Log"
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

table 78431 "XA R2 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78432 "XA R2 Row Ext" extends "XA R2 Row"
{
    trigger OnDelete()
    var
        Log: Codeunit "XA R2 Log";
    begin
        Log.Add('D f=' + Rec.GetFilters());
    end;

    trigger OnModify()
    var
        Log: Codeunit "XA R2 Log";
    begin
        Log.Add('M k=' + Rec.CurrentKey());
    end;
}

table 78433 "XA R2 Plain"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 78434 "XA R2 Plain Ext" extends "XA R2 Plain"
{
    trigger OnDelete()
    begin
    end;
}

table 78435 "XA R2 Ren"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 78436 "XA R2 Ren Ext" extends "XA R2 Ren"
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

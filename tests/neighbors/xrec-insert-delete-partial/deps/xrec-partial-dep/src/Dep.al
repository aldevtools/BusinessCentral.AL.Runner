// A dependency app of the neighbor app (not Microsoft's, given to the runner as a package): tables with table extensions
// that declare only some insert and delete triggers, as in corpus PR 1812 (XApp A and B), and the log they write to.

codeunit 51030 "NXP Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        On: Boolean;

    procedure Start()
    begin
        Lines := '';
        On := true;
    end;

    procedure Stop()
    begin
        On := false;
    end;

    procedure Add(Line: Text)
    begin
        if On then
            Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;
}

table 51031 "NXP Own"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Serial; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
    trigger OnInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('T.I x=' + xRec.Name + '/' + Format(xRec.Serial));
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('T.D x=' + xRec.Name + '/' + Format(xRec.Serial));
    end;
}

// Only OnAfterInsert and OnBeforeDelete; OnBeforeDelete writes Rec.
tableextension 51032 "NXP Own Ext" extends "NXP Own"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('B.AI x=' + xRec.Name + '/' + Format(xRec.Serial) + ' f=[' + xRec.GetFilters() + ']');
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('B.BD x=' + xRec.Name + '/' + Format(xRec.Serial) + ' f=[' + xRec.GetFilters() + ']');
        Serial += 100;
    end;
}

// Five extensions in all: two here, three in the neighbor app.
table 51033 "NXP Five"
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

tableextension 51034 "NXP Five Ext 1" extends "NXP Five"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('1.AI x=' + xRec.Name);
    end;
}

tableextension 51035 "NXP Five Ext 2" extends "NXP Five"
{
    fields
    {
        field(51035; "NXP Note 2"; Text[10]) { }
    }
}

// The table's own OnInsert writes its xRec; the extension's OnAfterInsert reads xRec after it.
table 51036 "NXP XWrite"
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
        xRec.Name := 'WRITTEN';
    end;
}

tableextension 51037 "NXP XWrite Ext" extends "NXP XWrite"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('B.AI x=' + xRec.Name);
    end;
}

// Base Application tables: Customer (measured) and Reason Code (not measured), each with one extension of OnAfterInsert only.
tableextension 51038 "NXP Cust Ext" extends Customer
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('B.AI x=' + xRec."No." + '/' + xRec.Name);
    end;

    procedure NxpReadXRec(): Text
    begin
        exit(xRec.Name);
    end;
}

tableextension 51039 "NXP Reason Ext" extends "Reason Code"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('B.AI x=' + xRec.Code + '/' + xRec.Description);
    end;
}

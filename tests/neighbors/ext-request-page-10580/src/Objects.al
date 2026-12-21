table 71400 "NRT Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }

table 71401 "SH Trace Entry"
{
    fields
    {
        field(1; Seq; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }
    keys { key(PK; Seq) { } }
}

// The shared trace of the corpus fixture, `Add` token for token.
codeunit 71402 "NRT Trace"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;

    procedure Add(Line: Text)
    var
        Entry: Record "SH Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Take() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        Clear(Lines);
    end;
}

// The same `Add` with one more statement: not the fixture's.
codeunit 71403 "NRT Trace Counting"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;
        Count: Integer;

    procedure Add(Line: Text)
    var
        Entry: Record "SH Trace Entry";
    begin
        Lines.Add(Line);
        Count += 1;
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;

    procedure Take() Result: Text
    var
        Line: Text;
    begin
        foreach Line in Lines do
            Result += Line + ';';
        Clear(Lines);
    end;
}

// The fixture's `Add` without SingleInstance.
codeunit 71404 "NRT Trace Plain"
{
    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure Add(Line: Text)
    var
        Entry: Record "SH Trace Entry";
    begin
        Lines.Add(Line);
        if AlsoToTable then begin
            Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line));
            Entry.Insert();
        end;
    end;
}

// The log append of the pins (`G += text`).
codeunit 71405 "NRT Text Log"
{
    SingleInstance = true;

    var
        E: Text;

    procedure Add(X: Text)
    begin
        E += X + ';';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := E;
        E := '';
        exit(R);
    end;
}

report 71410 "NRT Shared"
{
    ProcessingOnly = true;

    dataset { dataitem(Row; "NRT Row") { } }

    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage() begin L.Add('base open'); end;
    }

    trigger OnPreReport() begin L.Add('base pre'); end;

    var
        L: Codeunit "NRT Trace";
        Opt: Boolean;
}

reportextension 71411 "NRT Shared Ext" extends "NRT Shared"
{
    requestpage { trigger OnOpenPage() begin L.Add('ext open'); end; }
    trigger OnPreReport() begin L.Add('ext pre'); end;
    var L: Codeunit "NRT Trace";
}

report 71412 "NRT Counting"
{
    ProcessingOnly = true;

    dataset { dataitem(Row; "NRT Row") { } }

    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage() begin L.Add('base open'); end;
    }

    var
        L: Codeunit "NRT Trace Counting";
        Opt: Boolean;
}

reportextension 71413 "NRT Counting Ext" extends "NRT Counting"
{
    requestpage { trigger OnOpenPage() begin L.Add('ext open'); end; }
    trigger OnPreReport() begin L.Add('ext pre'); end;
    var L: Codeunit "NRT Trace Counting";
}

report 71414 "NRT Plain"
{
    ProcessingOnly = true;

    dataset { dataitem(Row; "NRT Row") { } }

    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage() begin L.Add('base open'); end;
    }

    var
        L: Codeunit "NRT Trace Plain";
        Opt: Boolean;
}

reportextension 71415 "NRT Plain Ext" extends "NRT Plain"
{
    requestpage { trigger OnOpenPage() begin L.Add('ext open'); end; }
    trigger OnPreReport() begin L.Add('ext pre'); end;
    var L: Codeunit "NRT Trace Plain";
}

report 71416 "NRT Text"
{
    ProcessingOnly = true;

    dataset { dataitem(Row; "NRT Row") { } }

    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage() begin L.Add('base open'); end;
    }

    var
        L: Codeunit "NRT Text Log";
        Opt: Boolean;
}

reportextension 71417 "NRT Text Ext" extends "NRT Text"
{
    requestpage { trigger OnOpenPage() begin L.Add('ext open'); end; }
    trigger OnPreReport() begin L.Add('ext pre'); end;
    var L: Codeunit "NRT Text Log";
}

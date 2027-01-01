table 50100 "NB Rel"
{
    fields
    {
        field(1; Code; Code[10]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

table 50101 "NB Line"
{
    fields
    {
        field(1; "Doc No."; Code[10]) { }
        field(2; Amount; Decimal) { }
        field(3; Flag; Boolean) { }
    }
    keys
    {
        key(PK; "Doc No.") { Clustered = true; }
    }
}

table 50102 "NB Text"
{
    fields
    {
        field(1; Name; Text[10]) { }
    }
    keys
    {
        key(PK; Name) { Clustered = true; }
    }
}

table 50103 "NB Child"
{
    fields
    {
        field(1; "Rel Code"; Code[10]) { TableRelation = "NB Rel"; }
    }
    keys
    {
        key(PK; "Rel Code") { Clustered = true; }
    }
}

codeunit 50100 "NB Log"
{
    SingleInstance = true;

    var
        Seen: Text;
        Mode: Integer;

    procedure Reset(NewMode: Integer)
    begin
        Seen := '';
        Mode := NewMode;
    end;

    procedure Add(Value: Text)
    begin
        Seen += Value + ';';
    end;

    procedure Get(): Text
    begin
        exit(Seen);
    end;

    procedure Fail(var Line: Record "NB Line")
    begin
        case Mode of
            1:
                Error('NB boom');
            2:
                Line.TestField(Flag);
        end;
    end;
}

page 50100 "NB List"
{
    PageType = List;
    SourceTable = "NB Line";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(Flag; Rec.Flag) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB Log";
    begin
        Log.Fail(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('qc=' + Rec."Doc No.");
        exit(true);
    end;
}

page 50101 "NB Insertable"
{
    PageType = List;
    SourceTable = "NB Line";
    layout { area(Content) { repeater(R) { field(Flag; Rec.Flag) { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('qc=' + Rec."Doc No.");
        exit(true);
    end;
}

page 50102 "NB Text List"
{
    PageType = List;
    SourceTable = "NB Text";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(Name; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('qc=' + Rec.Name);
        exit(true);
    end;
}

page 50103 "NB Child List"
{
    PageType = List;
    SourceTable = "NB Child";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field("Rel Code"; Rec."Rel Code") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('qc=' + Rec."Rel Code");
        exit(true);
    end;
}

page 50104 "NB Part"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    layout { area(Content) { repeater(R) { field(Flag; Rec.Flag) { ApplicationArea = All; } } } }
}

page 50105 "NB With Part"
{
    PageType = List;
    SourceTable = "NB Line";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(R) { field(Flag; Rec.Flag) { ApplicationArea = All; } }
            part(Lines; "NB Part") { ApplicationArea = All; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('qc=' + Rec."Doc No.");
        exit(true);
    end;
}

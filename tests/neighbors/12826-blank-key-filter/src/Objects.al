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
    LookupPageId = "NB List";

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
            3:
                InsertExisting();
            4:
                Codeunit.Run(50199);
        end;
    end;

    // Mode 6: DateInvalid, held. Mode 7: TypeConversion:Overflow, a code no cell of the landing measures.
    procedure FailInValidate()
    var
        Big: BigInteger;
        Any: Variant;
        Letter: Char;
        Span: Integer;
    begin
        case Mode of
            6:
                Span := Today() - 0D;
            7:
                begin
                    Big := 3000000000L;
                    Any := Big;
                    Letter := Any;
                end;
        end;
    end;

    local procedure InsertExisting()
    var
        Row: Record "NB Line" temporary;
    begin
        Row."Doc No." := 'Z';
        Row.Insert();
        Row.Insert();
    end;
}

table 50104 "NB Three"
{
    fields
    {
        field(1; "Group"; Code[10]) { }
        field(2; Code; Code[10]) { }
        field(3; Sub; Code[10]) { }
    }
    keys
    {
        key(PK; "Group", Code, Sub) { Clustered = true; }
    }
}

table 50105 "NB Arm"
{
    fields
    {
        field(1; "Rel Code"; Code[10])
        {
            TableRelation = if (Kind = const(1)) "NB Rel" else "NB Three".Code where("Group" = const('X'));
        }
        field(2; Kind; Integer) { }
    }
    keys
    {
        key(PK; "Rel Code") { Clustered = true; }
    }
}

table 50106 "NB Pair"
{
    fields
    {
        field(1; "Field One"; Code[10])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB Log";
            begin
                Log.Add('one');
            end;
        }
        field(2; "Field Two"; Code[10])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB Log";
            begin
                Log.Add('two');
            end;
        }
    }
    keys
    {
        key(PK; "Field Two", "Field One") { Clustered = true; }
    }
}

table 50107 "NB Num"
{
    fields
    {
        field(1; No; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB Log";
            begin
                Log.Add('val=' + Format(No));
                Log.FailInValidate();
            end;
        }
    }
    keys
    {
        key(PK; No) { Clustered = true; }
    }
}

table 50108 "NB Code"
{
    fields
    {
        field(1; "Code"; Code[10])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB Log";
            begin
                Log.Add('val=' + "Code");
                Log.FailInValidate();
            end;
        }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

page 50110 "NB Sheet"
{
    PageType = Worksheet;
    SourceTable = "NB Code";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('qc=' + Rec."Code");
        exit(true);
    end;
}

page 50106 "NB Arm List"
{
    PageType = List;
    SourceTable = "NB Arm";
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

page 50107 "NB Pair List"
{
    PageType = List;
    SourceTable = "NB Pair";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field("Field One"; Rec."Field One") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('qc=' + Rec."Field One" + ',' + Rec."Field Two");
        exit(true);
    end;
}

page 50108 "NB Num List"
{
    PageType = List;
    SourceTable = "NB Num";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec.No) { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB Log";
    begin
        Log.Add('qc=' + Format(Rec.No));
        exit(true);
    end;
}

page 50109 "NB Bare"
{
    PageType = List;
    SourceTable = "NB Line";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(Flag; Rec.Flag) { ApplicationArea = All; } } } }
}

page 50111 "NB Plus"
{
    PageType = ListPlus;
    SourceTable = "NB Line";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(Flag; Rec.Flag) { ApplicationArea = All; } } } }
}

page 50100 "NB List"
{
    PageType = List;
    SourceTable = "NB Line";
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(Flag; Rec.Flag) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(CloseIt) { ApplicationArea = All; trigger OnAction() begin CurrPage.Close(); end; } } }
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

// The error of the landing is raised by OnAfterGetCurrRecord.
page 50112 "NB Curr"
{
    PageType = List;
    SourceTable = "NB Line";
    SourceTableView = where("Doc No." = const('D'));
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(Flag; Rec.Flag) { ApplicationArea = All; } } } }
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB Log";
    begin
        Log.Fail(Rec);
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

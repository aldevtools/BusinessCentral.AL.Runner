table 78620 "NB OVL Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Plain; Text[10]) { }
        field(3; CodeF; Code[10]) { }
        field(4; Trig; Text[10]) { trigger OnValidate() begin end; }
        field(5; Other; Text[10]) { }
        field(6; Numr; Code[10]) { Numeric = true; }
        field(7; Tiny; Text[2]) { }
    }
    keys { key(PK; "No.") { } }
}

page 78620 "NB OVL Card"
{
    PageType = Card;
    SourceTable = "NB OVL Row";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Plain; Rec.Plain) { ApplicationArea = All; }
            field(CodeF; Rec.CodeF) { ApplicationArea = All; }
            field(Trig; Rec.Trig) { ApplicationArea = All; }
            field(Other; Rec.Other) { ApplicationArea = All; }
            field(Numr; Rec.Numr) { ApplicationArea = All; }
            field(Tiny; Rec.Tiny) { ApplicationArea = All; }
            field(VarCode; VarCode) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Other := 'ACT';
                    Rec.Modify();
                end;
            }
        }
    }
    var
        VarCode: Code[10];
}

page 78621 "NB OVL No Source"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(GCode; GRow.CodeF) { ApplicationArea = All; }
        }
    }
    var
        GRow: Record "NB OVL Row";
}

page 78622 "NB OVL Part"
{
    PageType = ListPart;
    SourceTable = "NB OVL Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Plain; Rec.Plain) { ApplicationArea = All; }
            }
        }
    }
}

page 78623 "NB OVL Host"
{
    PageType = Card;
    SourceTable = "NB OVL Row";
    layout
    {
        area(Content)
        {
            field(Other; Rec.Other) { ApplicationArea = All; }
            part(Lines; "NB OVL Part") { ApplicationArea = All; }
        }
    }
}

report 78620 "NB OVL Report"
{
    ProcessingOnly = true;
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(VarText; VarText) { ApplicationArea = All; }
                field(VarCode; VarCode) { ApplicationArea = All; }
                field(GCode; GRow.CodeF) { ApplicationArea = All; }
            }
        }
    }
    var
        GRow: Record "NB OVL Row";
        VarText: Text[10];
        VarCode: Code[10];
}

table 78624 "NB OVH Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Note; Text[10]) { }
    }
    keys { key(PK; "No.") { } }
}

table 78625 "NB OVH Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Plain; Text[10]) { }
        field(3; Other; Text[10]) { }
        field(4; Trig; Text[10]) { trigger OnValidate() begin end; }
        field(5; Shrt; Text[2]) { }
        field(6; Numr; Text[10]) { Numeric = true; }
        field(7; NumrC; Code[10]) { Numeric = true; }
        field(8; FFlt; Code[10]) { FieldClass = FlowFilter; }
        field(9; Flow; Text[10]) { FieldClass = FlowField; CalcFormula = lookup("NB OVH Head".Note where("No." = field(Doc))); }
        field(10; Doc; Code[10]) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnInsert()
    var
        Log: Codeunit "NB OVH Log";
    begin
        Log.Add('INS');
    end;
}

codeunit 78624 "NB OVH Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(E: Text)
    begin
        Entries += E;
    end;

    procedure Take() T: Text
    begin
        T := Entries;
        Entries := '';
    end;
}

page 78624 "NB OVH Card"
{
    PageType = Card;
    SourceTable = "NB OVH Row";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Plain; Rec.Plain) { ApplicationArea = All; }
            field(Other; Rec.Other) { ApplicationArea = All; }
            field(Trig; Rec.Trig) { ApplicationArea = All; }
            field(Shrt; Rec.Shrt) { ApplicationArea = All; }
            field(Numr; Rec.Numr) { ApplicationArea = All; }
            field(NumrC; Rec.NumrC) { ApplicationArea = All; }
            field(FFlt; Rec.FFlt) { ApplicationArea = All; }
            field(Flow; Rec.Flow) { ApplicationArea = All; }
            field(Look; Rec.Doc) { ApplicationArea = All; trigger OnLookup(var T: Text): Boolean begin end; }
        }
    }
}

page 78625 "NB OVH Conf"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB OVH Row";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Plain; Rec.Plain) { ApplicationArea = All; }
            field(Other; Rec.Other) { ApplicationArea = All; }
            field(Trig; Rec.Trig) { ApplicationArea = All; }
        }
    }
}

page 78626 "NB OVH Lines"
{
    PageType = ListPart;
    SourceTable = "NB OVH Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Plain; Rec.Plain) { ApplicationArea = All; }
                field(Other; Rec.Other) { ApplicationArea = All; }
            }
        }
    }
}

page 78627 "NB OVH Host"
{
    PageType = Card;
    SourceTable = "NB OVH Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Lines; "NB OVH Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }
            part(LinB; "NB OVH Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }
        }
    }
}

report 78624 "NB OVH Report"
{
    ProcessingOnly = true;
    requestpage
    {
        SourceTable = "NB OVH Row";
        layout
        {
            area(Content)
            {
                field(Plain; Rec.Plain) { ApplicationArea = All; }
            }
        }
    }
}

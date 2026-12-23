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

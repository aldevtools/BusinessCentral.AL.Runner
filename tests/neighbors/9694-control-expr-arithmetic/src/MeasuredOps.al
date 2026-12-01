// The operators corpus PR 1706 has no cell for in a place it measures (its header's "Not measured" line): a field on a Card,
// Enabled with /, mod or a binary -; a field in a List repeater, Visible with /, mod, * or -, Editable with anything but div,
// Enabled with anything but +; an action of a Card, Enabled with anything but +. Each keeps main's way: codeunit 50199 edits
// the row and checks what was saved, with an expression that raises nothing and no read of the property.

page 50150 "Repro Op Card Enabled Slash"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Enabled = (Rec."Entry No." / 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50151 "Repro Op Card Enabled Mod"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Enabled = (Rec."Entry No." mod 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50152 "Repro Op Card Enabled Minus"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Enabled = (Rec."Entry No." - 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50153 "Repro Op List Visible Slash"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Visible = (Rec."Entry No." / 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50154 "Repro Op List Visible Mod"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Visible = (Rec."Entry No." mod 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50155 "Repro Op List Visible Times"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Visible = (Rec."Entry No." * 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50156 "Repro Op List Visible Minus"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Visible = (Rec."Entry No." - 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50157 "Repro Op List Editable Slash"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Editable = (Rec."Entry No." / 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50158 "Repro Op List Editable Mod"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Editable = (Rec."Entry No." mod 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50159 "Repro Op List Editable Times"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Editable = (Rec."Entry No." * 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50160 "Repro Op List Editable Plus"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Editable = (Rec."Entry No." + 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50161 "Repro Op List Editable Minus"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Editable = (Rec."Entry No." - 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50162 "Repro Op List Enabled Div"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Enabled = (Rec."Entry No." div 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50163 "Repro Op List Enabled Slash"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Enabled = (Rec."Entry No." / 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50164 "Repro Op List Enabled Mod"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Enabled = (Rec."Entry No." mod 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50165 "Repro Op List Enabled Times"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Enabled = (Rec."Entry No." * 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50166 "Repro Op List Enabled Minus"
{
    PageType = List;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Enabled = (Rec."Entry No." - 2) <> 99;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50167 "Repro Op Action Enabled Div"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                Caption = 'Go';
                Enabled = (Rec."Entry No." div 2) <> 99;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50168 "Repro Op Action Enabled Slash"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                Caption = 'Go';
                Enabled = (Rec."Entry No." / 2) <> 99;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50169 "Repro Op Action Enabled Mod"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                Caption = 'Go';
                Enabled = (Rec."Entry No." mod 2) <> 99;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50170 "Repro Op Action Enabled Times"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                Caption = 'Go';
                Enabled = (Rec."Entry No." * 2) <> 99;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50171 "Repro Op Action Enabled Minus"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                Caption = 'Go';
                Enabled = (Rec."Entry No." - 2) <> 99;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

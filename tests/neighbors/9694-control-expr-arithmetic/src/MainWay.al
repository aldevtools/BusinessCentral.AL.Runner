// The shapes the probe did not measure, with an expression that raises nothing as AL code: they keep main's way (the page
// opens, the expression runs as AL code). Codeunit 50144 edits a row on each and checks what was saved; none reads Visible.

// A Card with OnAfterGetRecord (the review's example).
page 50108 "Repro Trigger Times"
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
                    Visible = (Rec."Entry No." * 2) > 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Loaded := Rec."Entry No.";
    end;

    var
        Loaded: Integer;
}

// A field in a group inside a group.
page 50109 "Repro Nested Group Plus"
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
                group(Inner)
                {
                    field(Description; Rec.Description)
                    {
                        ApplicationArea = All;
                        Visible = (Rec."Entry No." + 1) > 0;
                    }
                }
            }
        }
    }
}

// A group's own Visible.
page 50117 "Repro Group Visible Times"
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
            group(Details)
            {
                Visible = (Rec."Entry No." * 2) > 0;
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }
}

// A control bound to a page variable.
page 50118 "Repro Variable Times"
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
                field(Shown; ShownText)
                {
                    ApplicationArea = All;
                    Editable = false;
                    Visible = (Rec."Entry No." * 2) > 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        ShownText: Text;
}

// An action's own Visible.
page 50119 "Repro Action Visible Minus"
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
                Visible = (Rec."Entry No." - 1) >= 0;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

// A Worksheet's repeater.
page 50125 "Repro Worksheet Times"
{
    PageType = Worksheet;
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
                    Visible = (Rec."Entry No." * 2) > 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

// A ListPart whose repeater has the expression, on a Card.
page 50145 "Repro Part Times"
{
    PageType = ListPart;
    SourceTable = "Repro Entry";
    ApplicationArea = All;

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
                    Visible = (Rec."Entry No." * 2) > 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50146 "Repro Part Times Host"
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
            }
            part(Lines; "Repro Part Times") { ApplicationArea = All; }
        }
    }
}

// The Card's own field has the expression, and the page has a part.
page 50147 "Repro With Part Times"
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
                    Visible = (Rec."Entry No." * 2) > 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
            part(Lines; "Repro Entry Plain Part") { ApplicationArea = All; }
        }
    }
}

page 50149 "Repro Entry Plain Part"
{
    PageType = ListPart;
    SourceTable = "Repro Entry";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }
}

// Next to a control of al-runner issue 8660 (bound to an expression, its Visible names a field of Rec).
page 50148 "Repro 8660 Times"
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
                    Visible = (Rec."Entry No." * 2) > 0;
                }
                field(NextNo; Rec."Entry No." + 1)
                {
                    ApplicationArea = All;
                    Visible = Rec."Entry No." > 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

// A page extension's control.
pageextension 50136 "Repro Ext Times" extends "Repro Entry Plain"
{
    layout
    {
        addlast(Content)
        {
            field(ExtEntryNo; Rec."Entry No.")
            {
                ApplicationArea = All;
                Caption = 'Ext Entry No.';
                Editable = false;
                Visible = (Rec."Entry No." * 2) > 0;
            }
        }
    }
}

codeunit 50145 "Repro Main Way Opener"
{
    procedure RunModalUsed(EntryNo: Integer): Text
    var
        Entry: Record "Repro Entry";
    begin
        Entry.SetRange("Entry No.", EntryNo);
        exit(Format(Page.RunModal(Page::"Repro Trigger Times", Entry)));
    end;
}

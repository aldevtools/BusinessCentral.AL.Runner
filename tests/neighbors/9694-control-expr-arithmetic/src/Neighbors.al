// Neighbors of al-runner issues 9694 and 9695: the shapes next to the reporters' repros. Codeunit 50140 holds the shapes
// that run (an answer of main kept, or the new rule on a route or form the repros do not have); codeunit 50141, last, the
// shapes the probe did not measure where main fails: they keep main's way, and the runner refuses where the expression
// raises as AL code (a division by zero) or where main's way is what the test reads.

// A unary minus is no arithmetic for the client: evaluated, No (corpus PR 1706 VisibleNegateFalse).
page 50120 "Repro Negate Visible"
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
                    Visible = -Rec."Entry No." > 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

// A negative literal in an Editable: evaluated, the page opens.
page 50121 "Repro Neg Literal Editable"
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
                    Editable = Rec."Entry No." > -1;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

// The Visible of 9694 in a group, as real cards have it.
page 50122 "Repro Group Div Zero"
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
                Caption = 'General';
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    Visible = (Rec."Entry No." div Zero) >= 0;
                }
                field(Note; Rec.Note)
                {
                    ApplicationArea = All;
                    Visible = Rec."Entry No." < Zero;
                }
            }
        }
    }

    var
        Zero: Integer;
}

// An action's Enabled with arithmetic.
page 50123 "Repro Action Enabled Plus"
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
                field(Description; Rec.Description) { ApplicationArea = All; }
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
                Enabled = (Rec."Entry No." + One) >= 0;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// The page triggers around the failed open of an Editable with arithmetic.
page 50124 "Repro Editable Logged"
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
                    Editable = (Rec."Entry No." div One) >= 0;
                }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
        Log.Add('OnInit');
    end;

    trigger OnOpenPage()
    begin
        Log.Add('OnOpenPage');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('OnAfterGetRecord');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('OnAfterGetCurrRecord');
    end;

    trigger OnClosePage()
    begin
        Log.Add('OnClosePage');
    end;

    var
        Log: Codeunit "Repro Arith Log";
        One: Integer;
}

// Not measured: HideValue with arithmetic.
page 50126 "Repro HideValue Div"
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
                    HideValue = (Rec."Entry No." div One) < 0;
                }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// Not measured: a field in a group inside a group.
page 50127 "Repro Nested Group Div"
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
                group(Inner)
                {
                    field(Description; Rec.Description)
                    {
                        ApplicationArea = All;
                        Visible = (Rec."Entry No." div Zero) >= 0;
                    }
                }
            }
        }
    }

    var
        Zero: Integer;
}

// Not measured by the runner: a group's own Visible with arithmetic (the probe reads its field Yes).
page 50128 "Repro Group Visible Div"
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
                Visible = (Rec."Entry No." div Zero) >= 0;
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Zero: Integer;
}

// Not measured: a Worksheet's repeater.
page 50129 "Repro Worksheet Div"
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
                    Visible = (Rec."Entry No." div One) >= 0;
                }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// Not measured by the runner: a ListPart's repeater on a Card (the probe reads No).
page 50130 "Repro Part Div"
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
                    Visible = (Rec."Entry No." div One) >= 0;
                }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

page 50131 "Repro Part Host"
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
            part(Lines; "Repro Part Div") { ApplicationArea = All; }
        }
    }
}

// Not measured: a control bound to a page variable.
page 50132 "Repro Variable Div"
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
                    Visible = (Rec."Entry No." div Zero) >= 0;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ShownText := Rec.Description;
    end;

    var
        ShownText: Text;
        Zero: Integer;
}

// Not measured: an Editable with arithmetic in a List repeater opened by OpenView.
page 50133 "Repro List Editable Div"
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
                    Editable = (Rec."Entry No." div One) >= 0;
                }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// Not measured: an Editable with arithmetic on a page with OnFindRecord.
page 50134 "Repro Editable Find Div"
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
                    Editable = (Rec."Entry No." div One) >= 0;
                }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    var
        One: Integer;
}

// Not measured by the runner: an action's own Visible with arithmetic (the probe reads Yes).
page 50136 "Repro Action Visible Plus"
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
                Visible = (Rec."Entry No." + One) < 0;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// Not measured: a page extension's control with arithmetic, on a plain card.
page 50137 "Repro Ext Base"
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
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 50135 "Repro Ext Base Ext" extends "Repro Ext Base"
{
    layout
    {
        addlast(General)
        {
            field(ExtNote; Rec.Note)
            {
                ApplicationArea = All;
                Visible = (Rec."Entry No." div Zero) >= 0;
            }
        }
    }

    var
        Zero: Integer;
}

codeunit 50142 "Repro Arith Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        if Entries <> '' then
            Entries += ',';
        Entries += Entry;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

codeunit 50143 "Repro Arith Opener"
{
    procedure RunGroupPage(EntryNo: Integer)
    var
        Entry: Record "Repro Entry";
    begin
        Entry.Get(EntryNo);
        Page.Run(Page::"Repro Group Div Zero", Entry);
    end;

    procedure RunModalUsed(EntryNo: Integer): Boolean
    var
        Entry: Record "Repro Entry";
    begin
        Entry.Get(EntryNo);
        exit(Page.RunModal(Page::"Repro Entry Div Zero", Entry) = Action::LookupOK);
    end;
}

// Review round: a Visible that reads on 29 next to OnFindRecord.
page 50138 "Repro Visible Find Div"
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
                    Visible = (Rec."Entry No." div Zero) >= 0;
                }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    var
        Zero: Integer;
}

// Review round: next to a control of al-runner issue 8660 (bound to an expression, its Visible names a field of Rec).
page 50139 "Repro Visible 8660 Div"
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
                    Visible = (Rec."Entry No." div Zero) >= 0;
                }
                field(NextNo; Rec."Entry No." + 1)
                {
                    ApplicationArea = All;
                    Visible = Rec."Entry No." > 0;
                }
            }
        }
    }

    var
        Zero: Integer;
}

// Review round: a Visible and an Editable with arithmetic on one page.
page 50144 "Repro Both Kinds Div"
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
                    Visible = (Rec."Entry No." div Zero) >= 0;
                }
                field(Note; Rec.Note)
                {
                    ApplicationArea = All;
                    Editable = (Rec."Entry No." div One) >= 0;
                }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        Zero: Integer;
        One: Integer;
}

// Review of merge train 9850: OnAfterGetRecord raises after the Visible with arithmetic was answered (BC 29: not evaluated).
page 50172 "Repro Visible Div Trig Err"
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
                    Visible = (Rec."Entry No." div Zero) >= 0;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Error('Row trigger failed.');
    end;

    var
        Zero: Integer;
}

// Review round 5 of PR 9710: an Editable with arithmetic on the logged Card shape, OnAfterGetRecord raising.

page 50173 "Repro Editable Div Trig Err"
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
                    Editable = (Rec."Entry No." div One) >= 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        Error('Row trigger failed.');
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnClosePage()
    begin
    end;

    var
        One: Integer;
}

// Review round 5 of PR 9710: a SourceTableView, which the cells' pages do not state; the runner keeps main's way.

page 50174 "Repro View Visible Div"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    SourceTableView = where("Entry No." = const(1));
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
                    Visible = (Rec."Entry No." div Zero) >= 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Zero: Integer;
}

page 50175 "Repro View Editable Div"
{
    PageType = Card;
    SourceTable = "Repro Entry";
    SourceTableView = where("Entry No." = const(1));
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
                    Editable = (Rec."Entry No." div One) >= 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    var
        One: Integer;
}

// Review round 6 of PR 9710: OnInit or OnOpenPage raises on a page whose Editable has arithmetic; BC runs both before
// the client compile, so the trigger's error fails the open, as on main.

page 50176 "Repro Editable Div Init Err"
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
                    Editable = (Rec."Entry No." div One) >= 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
        Error('Init trigger failed.');
    end;

    var
        One: Integer;
}

page 50177 "Repro Editable Div Open Err"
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
                    Editable = (Rec."Entry No." div One) >= 0;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    begin
        One := 1;
    end;

    trigger OnOpenPage()
    begin
        Error('Open trigger failed.');
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnClosePage()
    begin
    end;

    var
        One: Integer;
}

page 78440 "CRD Dialog G"
{
    PageType = StandardDialog;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78441 "CRD Dialog B"
{
    PageType = StandardDialog;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78442 "CRD Doc G"
{
    PageType = Document;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78443 "CRD Doc B"
{
    PageType = Document;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78444 "CRD ListPlus G"
{
    PageType = ListPlus;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78445 "CRD ListPlus B"
{
    PageType = ListPlus;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78446 "CRD Card G"
{
    PageType = Card;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78447 "CRD Card B"
{
    PageType = Card;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78448 "CRD Nav G"
{
    PageType = NavigatePage;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78449 "CRD Nav B"
{
    PageType = NavigatePage;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78450 "CRD Confirm G"
{
    PageType = ConfirmationDialog;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78451 "CRD Confirm B"
{
    PageType = ConfirmationDialog;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78452 "CRD List G"
{
    PageType = List;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78453 "CRD List B"
{
    PageType = List;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78454 "CRD Sheet G"
{
    PageType = Worksheet;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78455 "CRD Sheet New"
{
    PageType = Worksheet;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('W');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78456 "CRD Sheet NoIns"
{
    PageType = Worksheet;
    SourceTable = "CRD Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78457 "CRD ListPart G"
{
    PageType = ListPart;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
}

page 78458 "CRD ListPart 2"
{
    PageType = ListPart;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H' + Rec."No.");
    end;
}

page 78459 "CRD CardPart G"
{
    PageType = CardPart;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
}

page 78460 "CRD Moved Part"
{
    PageType = ListPart;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnOpenPage()
    begin
        Rec.Get('B');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
}

page 78461 "CRD Moved Part 2"
{
    PageType = ListPart;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnOpenPage()
    begin
        Rec.Get('B');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('H' + Rec."No.");
    end;
}

page 78462 "CRD CardPart Host"
{
    PageType = Card;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "CRD CardPart G")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78463 "CRD Card Host"
{
    PageType = Card;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field("Row No."; Rec."Row No.") { ApplicationArea = All; }
            part(Lines; "CRD ListPart G")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78464 "CRD ListPlus Host"
{
    PageType = ListPlus;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "CRD ListPart G")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78465 "CRD Sheet Host"
{
    PageType = Worksheet;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Hosts)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "CRD ListPart G")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('g' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78466 "CRD Two Parts"
{
    PageType = Document;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "CRD ListPart G")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
            part(More; "CRD ListPart 2")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78467 "CRD Moved Host"
{
    PageType = Document;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "CRD Moved Part")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78468 "CRD Moved Two"
{
    PageType = Document;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "CRD Moved Part")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
            part(More; "CRD Moved Part 2")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78469 "CRD Free Host"
{
    PageType = Document;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "CRD ListPart G")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

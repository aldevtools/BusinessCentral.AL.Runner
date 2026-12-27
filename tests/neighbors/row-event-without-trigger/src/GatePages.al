// One pair of pages for each gate that asked for "a page without triggers". "None" declares no OnAfterGetRecord, "Empty" an
// empty one; a subscriber listens to both. Each gate must answer both pages alike.

// Gate validate_xrec.rs: a control's OnValidate reads xRec and calls CurrPage.Update(false).
page 78720 "RE XRec None"
{
    PageType = List;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('x' + xRec.Name);
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    var
        Log: Codeunit "RE Log";
}

page 78721 "RE XRec Empty"
{
    PageType = List;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('x' + xRec.Name);
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    var
        Log: Codeunit "RE Log";

    trigger OnAfterGetRecord()
    begin
    end;
}

// Gate open/page_open.rs `page_code_runs`: OnOpenPage leaves filters in FilterGroup(-1).
page 78722 "RE Or Group None"
{
    PageType = List;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(-1);
        Rec.SetRange("No.", 'A');
        Rec.SetRange(Name, 'Name B');
        Rec.FilterGroup(0);
    end;
}

page 78723 "RE Or Group Empty"
{
    PageType = List;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(-1);
        Rec.SetRange("No.", 'A');
        Rec.SetRange(Name, 'Name B');
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// Gate ext_column_visible.rs: a page extension with three triggers binds Visible of a column to a variable of its own.
page 78724 "RE Column None"
{
    PageType = List;
    SourceTable = "RE Row";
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
}

pageextension 78724 "RE Column None Ext" extends "RE Column None"
{
    layout
    {
        modify(Name) { Visible = InRecord; }
    }

    var
        InOpen: Boolean;
        InRecord: Boolean;
        InCurrent: Boolean;

    trigger OnOpenPage()
    begin
        InOpen := true;
    end;

    trigger OnAfterGetRecord()
    begin
        InRecord := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        InCurrent := true;
    end;
}

page 78725 "RE Column Empty"
{
    PageType = List;
    SourceTable = "RE Row";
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

    trigger OnAfterGetRecord()
    begin
    end;
}

pageextension 78725 "RE Column Empty Ext" extends "RE Column Empty"
{
    layout
    {
        modify(Name) { Visible = InRecord; }
    }

    var
        InOpen: Boolean;
        InRecord: Boolean;
        InCurrent: Boolean;

    trigger OnOpenPage()
    begin
        InOpen := true;
    end;

    trigger OnAfterGetRecord()
    begin
        InRecord := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        InCurrent := true;
    end;
}

// Gate caption_runs.rs `page_runs_no_code_on_rec`: a CaptionClass that writes a record under a guard that reads the row.
page 78726 "RE Caption None"
{
    PageType = Card;
    SourceTable = "RE Caption Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Name; Rec.Name) { }
        }
    }
}

page 78727 "RE Caption Empty"
{
    PageType = Card;
    SourceTable = "RE Caption Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Name; Rec.Name) { }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

// Gate relation_lookup_close_only.rs: a lookup from a column with a table relation, and a handler that only closes.
page 78728 "RE Lookup"
{
    PageType = List;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
            }
        }
    }
}

page 78729 "RE Lookup Host None"
{
    PageType = List;
    SourceTable = "RE Host";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Ref; Rec.Ref) { }
            }
        }
    }
}

page 78730 "RE Lookup Host Empty"
{
    PageType = List;
    SourceTable = "RE Host";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Ref; Rec.Ref) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

// Gate find_field.rs: a card with a part, whose row is deleted before GoToKey misses.
page 78731 "RE Card Host None"
{
    PageType = Card;
    SourceTable = "RE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "RE Lines None") { SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 78732 "RE Card Host Empty"
{
    PageType = Card;
    SourceTable = "RE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "RE Lines Empty") { SubPageLink = "Host No." = field("No."); }
        }
    }
}

// Gates ext_validate_part_reads.rs `part_page_measured` (the page's own ListPart) and `chart_card_measured` (the CardPart an
// extension adds): a read of the part before the SetValue of a control that an extension's modify() gives a trigger.
page 78733 "RE Own Lines None"
{
    PageType = ListPart;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

page 78734 "RE Own Lines Empty"
{
    PageType = ListPart;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 78735 "RE Chart None"
{
    PageType = CardPart;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Style = StrongAccent;
                StyleExpr = true;
                Visible = false;
            }
        }
    }

    var
        Status: Text;
}

page 78736 "RE Chart Empty"
{
    PageType = CardPart;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            field(Status; Status)
            {
                ApplicationArea = All;
                Style = StrongAccent;
                StyleExpr = true;
                Visible = false;
            }
        }
    }

    var
        Status: Text;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 78737 "RE Load None"
{
    PageType = ListPlus;
    SourceTable = "RE Host";

    layout
    {
        area(Content)
        {
            field(Choice; Choice) { ApplicationArea = All; }
            part(Lines; "RE Own Lines None") { ApplicationArea = All; }
        }
    }

    var
        Choice: Text;
}

pageextension 78737 "RE Load None Ext" extends "RE Load None"
{
    layout
    {
        modify(Choice)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('v');
            end;
        }
        addlast(Content)
        {
            part(Chart; "RE Chart None") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "RE Log";
}

page 78738 "RE Load Empty"
{
    PageType = ListPlus;
    SourceTable = "RE Host";

    layout
    {
        area(Content)
        {
            field(Choice; Choice) { ApplicationArea = All; }
            part(Lines; "RE Own Lines Empty") { ApplicationArea = All; }
        }
    }

    var
        Choice: Text;
}

pageextension 78738 "RE Load Empty Ext" extends "RE Load Empty"
{
    layout
    {
        modify(Choice)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('v');
            end;
        }
        addlast(Content)
        {
            part(Chart; "RE Chart Empty") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "RE Log";
}

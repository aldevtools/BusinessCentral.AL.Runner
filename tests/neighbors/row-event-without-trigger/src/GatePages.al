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

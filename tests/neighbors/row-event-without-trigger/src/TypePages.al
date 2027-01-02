// Page types. "None" declares no OnAfterGetRecord, "Empty" declares an empty one; a subscriber listens to both.

page 78700 "RE List None"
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
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 78701 "RE List Empty"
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
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 78702 "RE Card None"
{
    PageType = Card;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Name; Rec.Name) { }
        }
    }
}

page 78703 "RE Card Empty"
{
    PageType = Card;
    SourceTable = "RE Row";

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

page 78704 "RE Worksheet None"
{
    PageType = Worksheet;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 78705 "RE Worksheet Empty"
{
    PageType = Worksheet;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 78706 "RE Lines None"
{
    PageType = ListPart;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 78707 "RE Lines Empty"
{
    PageType = ListPart;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 78708 "RE Document None"
{
    PageType = Document;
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

page 78709 "RE Document Empty"
{
    PageType = Document;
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

// Refused as on main: a Manual subscriber codeunit.
page 78710 "RE List Manual"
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

// Refused as on main: an automatic and a Manual subscriber codeunit.
page 78711 "RE List Auto And Manual"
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

// Refused as on main: a List with subscribers of both row events and neither trigger.
page 78712 "RE List Both Events"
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

// The same List with the empty OnAfterGetCurrRecord: served.
page 78713 "RE List Both Curr Empty"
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

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

// Subscribers of both row events and neither trigger on a Card: served.
page 78714 "RE Card Both Events"
{
    PageType = Card;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
}

// Refused as on main: page types nobody measured.
page 78715 "RE Confirmation"
{
    PageType = ConfirmationDialog;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
}

page 78716 "RE Headline"
{
    PageType = HeadlinePart;
    SourceTable = "RE Row";

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { }
        }
    }
}

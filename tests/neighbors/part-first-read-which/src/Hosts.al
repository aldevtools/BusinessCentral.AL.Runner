// The four hosts the head asks '=>' on.
page 54610 "PFR Doc Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54611 "PFR ListPlus Host"
{
    PageType = ListPlus;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54612 "PFR Card Update Host"
{
    PageType = Card;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 54613 "PFR Doc Current Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Current Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Hosts that keep main's '=><'.
page 54620 "PFR Worksheet Host"
{
    PageType = Worksheet;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54621 "PFR Card Code Host"
{
    PageType = Card;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    var
        Reads: Integer;
    begin
        Reads += 1;
    end;
}

page 54622 "PFR Doc After Get Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 54623 "PFR ListPlus Current Host"
{
    PageType = ListPlus;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Current Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54624 "PFR Doc Two Parts Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
            part(Extra; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54625 "PFR Doc Big Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Big Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54626 "PFR Doc Filtered Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Filtered Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54627 "PFR Doc Read Only Part Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Read Only Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54628 "PFR Doc Real Part Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Real Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54629 "PFR Doc Real Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }
}

page 54630 "PFR Doc FactBox Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 54632 "PFR Card Fresh Host"
{
    PageType = Card;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 54631 "PFR Doc Update Host"
{
    PageType = Document;
    SourceTable = "PFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "PFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskUpdate();
    end;
}

page 78721 "NFL Part Split"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78722 "NFL Part Delayed"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78723 "NFL Part Both"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78724 "NFL Part Neither"
{
    PageType = ListPart;
    SourceTable = "NFL Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78725 "NFL Part xRec"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW x=' + xRec."Head Code");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78726 "NFL Part Below"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW ' + Format(BelowxRec));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78727 "NFL Part Code"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;

    procedure Unused()
    begin
    end;
}

page 78728 "NFL Part Open"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;

    trigger OnOpenPage()
    begin
    end;
}

page 78729 "NFL Part Silent"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;
}

page 78730 "NFL Part Extended"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78731 "NFL Part Read Only"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78732 "NFL Part Field Locked"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { Editable = false; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78733 "NFL Part Raises"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Error('raised');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78734 "NFL Part Writes"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Note: Record "NFL Note";
    begin
        Note.Init();
        Note."No." := 2;
        Note.Insert();
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78735 "NFL Part Number"
{
    PageType = ListPart;
    SourceTable = "NFL Number Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78736 "NFL Part Related"
{
    PageType = ListPart;
    SourceTable = "NFL Related Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78737 "NFL Part Heard"
{
    PageType = ListPart;
    SourceTable = "NFL Heard Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78738 "NFL Part XRec Field"
{
    PageType = ListPart;
    SourceTable = "NFL XRec Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78739 "NFL Part Temporary"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

pageextension 78740 "NFL Part Extension" extends "NFL Part Extended"
{
}

page 78741 "NFL Card Split"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Split")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78742 "NFL Card Delayed"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Delayed")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78743 "NFL Card Both"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78744 "NFL ListPlus Both"
{
    PageType = ListPlus;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78745 "NFL Document Both"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78746 "NFL Document Split"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Split")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78747 "NFL Card Neither"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Neither")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78748 "NFL ListPlus Split"
{
    PageType = ListPlus;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Split")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78749 "NFL ListPlus Delayed"
{
    PageType = ListPlus;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Delayed")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78750 "NFL ListPlus Neither"
{
    PageType = ListPlus;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Neither")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78751 "NFL Worksheet Both"
{
    PageType = Worksheet;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78752 "NFL Card No Propagation"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                
            }
        }
    }
}

page 78753 "NFL Card Part Visible"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
                Visible = true;
            }
        }
    }
}

page 78754 "NFL Card Part View"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
                SubPageView = sorting("Head Code", "Line No.");
            }
        }
    }
}

page 78755 "NFL Card Two Links"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code"), Descr = field(Note);
                UpdatePropagation = Both;
            }
        }
    }
}

page 78756 "NFL Card Provider Part"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
            part(Details; "NFL Part Split")
            {
                Provider = Lines;
                SubPageLink = "Head Code" = field("Head Code"), "Line No." = field("Line No.");
            }
        }
    }
}

page 78757 "NFL Card Two Parts"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
            part(Others; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78758 "NFL Card With Code"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }

    trigger OnOpenPage()
    begin
    end;
}

page 78759 "NFL Card With View"
{
    PageType = Card;
    SourceTable = "NFL Head";
    SourceTableView = sorting("Code");

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Both")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78760 "NFL Card Number"
{
    PageType = Card;
    SourceTable = "NFL Number Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."No.") { }
            }
            part(Lines; "NFL Part Number")
            {
                SubPageLink = "Head No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78761 "NFL Card Part Field Locked"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Field Locked")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78762 "NFL Card Part xRec"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part xRec")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78763 "NFL Card Part Below"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Below")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78764 "NFL Card Part Code"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Code")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78765 "NFL Card Part Open"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Open")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78766 "NFL Card Part Silent"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Silent")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78767 "NFL Card Part Extended"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Extended")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78768 "NFL Card Part Read Only"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Read Only")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78769 "NFL Card Part Raises"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Raises")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78770 "NFL Card Part Writes"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Writes")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78771 "NFL Card Part Related"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Related")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78772 "NFL Card Part Heard"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Heard")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78773 "NFL Card Part XRec Field"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part XRec Field")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

page 78774 "NFL Card Part Temporary"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Key"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part Temporary")
            {
                SubPageLink = "Head Code" = field("Code");
                UpdatePropagation = Both;
            }
        }
    }
}

// Parts with OnFindRecord: First() runs their find and row triggers again.
page 78650 "NPR Find Reads"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('find:' + Format(Rec.GetRangeMax("Line No.")));
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        if Rec.HasFilter() then
            Log.Step('curr:' + Format(Rec.GetRangeMax("Line No.")))
        else
            Log.Step('curr:nofilter');
    end;
}

page 78651 "NPR Card Find Reads"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Find Reads") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78652 "NPR Find Blind"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('find');
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Format(Rec.Seq));
    end;
}

page 78653 "NPR Card Find Blind"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Find Blind") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

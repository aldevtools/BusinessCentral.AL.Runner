// Review round 5 of runner PR 11658: row counts beside a refused insert and on a later row of a list host.
// Probe: measured on a local Business Central 28.5.

page 53170 "NPX R5 D AgcrCard"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX R2 Lines None")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Other; "NPX R2 Other")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53171 "NPX R5 D NoAgcrCard"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX R2 Lines None")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Other; "NPX R2 Other NoAGCR")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53172 "NPX R5 L WorksheetDef"
{
    PageType = Worksheet;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX R2 Lines None")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53173 "NPX R5 L WorksheetBoth"
{
    PageType = Worksheet;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX R2 Lines None")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53174 "NPX R5 SWorksheetBoth"
{
    PageType = Worksheet;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX R2 Lines None")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
            part(Other; "NPX R2 Other")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NPX R2 Box")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53175 "NPX R5 SWorksheetDef"
{
    PageType = Worksheet;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX R2 Lines None")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Other; "NPX R2 Other")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NPX R2 Box")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53180 "NPX R5 W WorksheetBoth"
{
    PageType = Worksheet;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX R2 Lines None")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(' + Rec."No." + ' t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(' + Rec."No." + ' t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

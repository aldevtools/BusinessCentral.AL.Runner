// The shapes of LastOnLongListFnColumnCounts.al (probe branch p1218-longlist-r3, commit 862639bb7; BC 27.5, 28.5 and 29.0 equal): the
// rule of `Last` on a long list for any number of rows, with the blank line (an editable list), with and without OnAfterGetCurrRecord,
// with a function column of the page and of a page extension. Expected values are the entry counts of those cells.

page 63534 "NB LL Edit"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63535 "NB LL EditNoC"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63536 "NB LL FnEdit"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Calc; Calc()) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    local procedure Calc(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('v' + Format(Rec.Id));
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63537 "NB LL FnEditNoC"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Calc; Calc()) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    local procedure Calc(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('v' + Format(Rec.Id));
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63538 "NB LL FnExt"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}

pageextension 63539 "NB LL FnExt Ext" extends "NB LL FnExt"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtCalc; ExtFn()) { ApplicationArea = All; }
        }
    }

    local procedure ExtFn(): Text
    begin
        ExtLog.Add('X', Rec.Id);
        exit('x' + Format(Rec.Id));
    end;

    var
        ExtLog: Codeunit "NB LL Log";
}

page 63540 "NB LL FnExtEdit"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}

pageextension 63541 "NB LL FnExtEdit Ext" extends "NB LL FnExtEdit"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtCalc; ExtFn()) { ApplicationArea = All; }
        }
    }

    local procedure ExtFn(): Text
    begin
        ExtLog.Add('X', Rec.Id);
        exit('x' + Format(Rec.Id));
    end;

    var
        ExtLog: Codeunit "NB LL Log";
}


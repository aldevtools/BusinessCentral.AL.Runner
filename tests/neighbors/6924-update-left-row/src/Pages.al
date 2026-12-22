// Neighbor: only OnAfterGetRecord (the page keeps main's answer).

page 69244 "N6924 List Get"
{
    PageType = List;
    SourceTable = "N6924 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
                field(FilterG0After; FilterG0After) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0After, 0, true); end; }
                field(FilterG2Before; FilterG2Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG2Before, 2, false); end; }
                field(FilterG2After; FilterG2After) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG2After, 2, true); end; }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Group Code"; Rec."Group Code") { ApplicationArea = All; }
            }
        }
    }

    var
        FilterG0Before: Code[20];
        FilterG0After: Code[20];
        FilterG2Before: Code[20];
        FilterG2After: Code[20];

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('A:start ' + Rec."No.");
        CurrPage.SaveRecord();
        if not AfterUpdate then
            SetGroupFilter(NewFilter, Group);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Rec."No.");
        if AfterUpdate then
            SetGroupFilter(NewFilter, Group);
        Log.Add('A:done ' + Rec."No.");
    end;

    local procedure SetGroupFilter(NewFilter: Code[20]; Group: Integer)
    begin
        Rec.FilterGroup(Group);
        Rec.SetRange("Group Code", NewFilter);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}
// Neighbor: OnAfterGetRecord as well as OnAfterGetCurrRecord.

page 69246 "N6924 List Both"
{
    PageType = List;
    SourceTable = "N6924 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
                field(FilterG0After; FilterG0After) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0After, 0, true); end; }
                field(FilterG2Before; FilterG2Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG2Before, 2, false); end; }
                field(FilterG2After; FilterG2After) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG2After, 2, true); end; }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Group Code"; Rec."Group Code") { ApplicationArea = All; }
            }
        }
    }

    var
        FilterG0Before: Code[20];
        FilterG0After: Code[20];
        FilterG2Before: Code[20];
        FilterG2After: Code[20];

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('A:start ' + Rec."No.");
        CurrPage.SaveRecord();
        if not AfterUpdate then
            SetGroupFilter(NewFilter, Group);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Rec."No.");
        if AfterUpdate then
            SetGroupFilter(NewFilter, Group);
        Log.Add('A:done ' + Rec."No.");
    end;

    local procedure SetGroupFilter(NewFilter: Code[20]; Group: Integer)
    begin
        Rec.FilterGroup(Group);
        Rec.SetRange("Group Code", NewFilter);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}
// Neighbor: the page holds a part.

page 69247 "N6924 List Part"
{
    PageType = List;
    SourceTable = "N6924 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
                field(FilterG0After; FilterG0After) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0After, 0, true); end; }
                field(FilterG2Before; FilterG2Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG2Before, 2, false); end; }
                field(FilterG2After; FilterG2After) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG2After, 2, true); end; }
            }
            part(Sub; "N6924 Sub")
            {
                ApplicationArea = All;
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Group Code"; Rec."Group Code") { ApplicationArea = All; }
            }
        }
    }

    var
        FilterG0Before: Code[20];
        FilterG0After: Code[20];
        FilterG2Before: Code[20];
        FilterG2After: Code[20];

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('A:start ' + Rec."No.");
        CurrPage.SaveRecord();
        if not AfterUpdate then
            SetGroupFilter(NewFilter, Group);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Rec."No.");
        if AfterUpdate then
            SetGroupFilter(NewFilter, Group);
        Log.Add('A:done ' + Rec."No.");
    end;

    local procedure SetGroupFilter(NewFilter: Code[20]; Group: Integer)
    begin
        Rec.FilterGroup(Group);
        Rec.SetRange("Group Code", NewFilter);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69248 "N6924 Sub"
{
    PageType = ListPart;
    SourceTable = "N6924 Log";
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
}

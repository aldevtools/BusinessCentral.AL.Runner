page 69303 "N11014 Plain"
{
    PageType = List;
    SourceTable = "N11014 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All;  trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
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
        Hidden: Boolean;
        Marker: Text;

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N11014 Log Mgt";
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
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69304 "N11014 OpenCode"
{
    PageType = List;
    SourceTable = "N11014 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All;  trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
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
        Hidden: Boolean;
        Marker: Text;

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N11014 Log Mgt";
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

    trigger OnInit()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Marker := 'init';
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Marker := Marker + 'open';
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69305 "N11014 Props"
{
    PageType = List;
    SourceTable = "N11014 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = false;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; Visible = not Hidden; trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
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
        Hidden: Boolean;
        Marker: Text;

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N11014 Log Mgt";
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
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69306 "N11014 SaveValuesPage"
{
    PageType = List;
    SourceTable = "N11014 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true; SaveValues = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All;  trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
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
        Hidden: Boolean;
        Marker: Text;

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N11014 Log Mgt";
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
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69307 "N11014 SetView"
{
    PageType = List;
    SourceTable = "N11014 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All;  trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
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
        Hidden: Boolean;
        Marker: Text;

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N11014 Log Mgt";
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

    trigger OnOpenPage()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        CurrPage.SetTableView(Rec);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69308 "N11014 EditableOffOpen"
{
    PageType = List;
    SourceTable = "N11014 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All;  trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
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
        Hidden: Boolean;
        Marker: Text;

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N11014 Log Mgt";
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

    trigger OnOpenPage()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        CurrPage.Editable(false);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69309 "N11014 GetRec"
{
    PageType = List;
    SourceTable = "N11014 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All;  trigger OnValidate() begin Apply(FilterG0Before, 0, false); end; }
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
        Hidden: Boolean;
        Marker: Text;

    local procedure Apply(NewFilter: Code[20]; Group: Integer; AfterUpdate: Boolean)
    var
        Log: Codeunit "N11014 Log Mgt";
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
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}


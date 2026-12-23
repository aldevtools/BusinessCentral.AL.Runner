page 69340 "N11014 KeyFilterAll"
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
        Rec.SetFilter("No.", 'A..F');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69341 "N11014 KeyFilterNarrow"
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
        Rec.SetFilter("No.", 'B..F');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69342 "N11014 KeyFilterG2"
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
        Rec.FilterGroup(2);
        Rec.SetFilter("No.", 'A..F');
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}


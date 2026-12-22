// Review round 3 neighbors: a page fact that page code changes at run time (CurrPage.Editable, CurrPage.LookupMode). Both pages are the
// G2After page of the measured cells, plus one run-time call chosen by the Mode codeunit. Main refuses them; so must the head.
page 69270 "N6924 List RunOpen"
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
                field(FilterG2After; FilterG2After) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG2After); end; }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Group Code"; Rec."Group Code") { ApplicationArea = All; }
            }
        }
    }

    var
        FilterG2After: Code[20];

    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('A:start ' + Rec."No.");
        CurrPage.SaveRecord();
        CurrPage.Update(false);
        Log.Add('A:updated ' + Rec."No.");
        Rec.FilterGroup(2);
        Rec.SetRange("Group Code", NewFilter);
        Rec.FilterGroup(0);
        Log.Add('A:done ' + Rec."No.");
    end;

    trigger OnOpenPage()
    var
        Mode: Codeunit "N6924 Mode";
    begin
        case Mode.Get() of
            21:
                CurrPage.Editable(false);
            22:
                CurrPage.Editable(true);
            23:
                CurrPage.LookupMode := true;
        end;
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69271 "N6924 List RunLater"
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
                field(FilterG2After; FilterG2After) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG2After); end; }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Group Code"; Rec."Group Code") { ApplicationArea = All; }
            }
        }
    }

    var
        FilterG2After: Code[20];

    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N6924 Log Mgt";
        Mode: Codeunit "N6924 Mode";
    begin
        Log.Add('A:start ' + Rec."No.");
        case Mode.Get() of
            31:
                CurrPage.Editable(false);
            32:
                CurrPage.Editable(true);
            34:
                CurrPage.LookupMode := true;
        end;
        CurrPage.SaveRecord();
        CurrPage.Update(false);
        Log.Add('A:updated ' + Rec."No.");
        Rec.FilterGroup(2);
        Rec.SetRange("Group Code", NewFilter);
        Rec.FilterGroup(0);
        Log.Add('A:done ' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
        Mode: Codeunit "N6924 Mode";
    begin
        Log.Add('C:' + Rec."No.");
        if Mode.Get() = 33 then
            CurrPage.Editable(false);
    end;
}

codeunit 69272 "N6924 RunTime Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N6924 Log Mgt";
        Mode: Codeunit "N6924 Mode";

    local procedure RunOpen(PageMode: Integer; ViewOnly: Boolean; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List RunOpen";
    begin
        Mode.Set(PageMode);
        Log.Seed();
        if ViewOnly then
            Lst.OpenView()
        else
            Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
        Mode.Set(0);
    end;

    local procedure RunLater(PageMode: Integer; ViewOnly: Boolean; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List RunLater";
    begin
        Mode.Set(PageMode);
        Log.Seed();
        if ViewOnly then
            Lst.OpenView()
        else
            Lst.OpenEdit();
        Lst.GoToKey('B');
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
        Mode.Set(0);
    end;

    [Test]
    procedure R3_Open_NoCall_Row()
    begin
        if RunOpen(0, false, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Open_EditableFalse_Row()
    begin
        if RunOpen(21, false, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Open_EditableFalse_Empty()
    begin
        if RunOpen(21, false, 'G9') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Open_EditableFalse_View_Row()
    begin
        if RunOpen(21, true, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Open_EditableFalse_View_Empty()
    begin
        if RunOpen(21, true, 'G9') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Open_EditableTrue_Row()
    begin
        if RunOpen(22, false, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Open_LookupMode_Row()
    begin
        if RunOpen(23, false, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Validate_EditableFalse_Row()
    begin
        if RunLater(31, false, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Validate_EditableFalse_Empty()
    begin
        if RunLater(31, false, 'G9') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Validate_EditableFalse_View_Row()
    begin
        if RunLater(31, true, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Validate_EditableFalse_View_Empty()
    begin
        if RunLater(31, true, 'G9') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Validate_EditableTrue_Row()
    begin
        if RunLater(32, false, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Curr_EditableFalse_Row()
    begin
        if RunLater(33, false, 'G1') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Curr_EditableFalse_Empty()
    begin
        if RunLater(33, false, 'G9') = 'never' then
            Error('unreachable');
    end;

    [Test]
    procedure R3_Validate_LookupMode_Row()
    begin
        if RunLater(34, false, 'G1') = 'never' then
            Error('unreachable');
    end;
}

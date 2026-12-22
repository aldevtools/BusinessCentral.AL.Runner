// Review round 1 neighbors (HIGH 1 to 3): pages next to the measured page, each a List with DelayedInsert, only OnAfterGetCurrRecord and the
// G2After header field, plus the one thing the measured page does not have. Each keeps main's answer (refused).

table 69250 "N6924 Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnDelete()
    var
        Mode: Codeunit "N6924 Mode";
    begin
        Mode.Set(7);
    end;
}

codeunit 69251 "N6924 Mode"
{
    SingleInstance = true;

    var
        ModeValue: Integer;

    procedure Set(NewMode: Integer)
    begin
        ModeValue := NewMode;
    end;

    procedure Get(): Integer
    begin
        exit(ModeValue);
    end;
}

page 69252 "N6924 List Order"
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
        Mode: Codeunit "N6924 Mode";
        FilterG2After: Code[20];

    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('A:start ' + Rec."No.");
        CurrPage.SaveRecord();
        CurrPage.Update(false);
        Log.Add('A:updated ' + Rec."No.");
        case Mode.Get() of
            4:
                Rec.SetCurrentKey("Group Code");
            5:
                Rec.Ascending(false);
            6:
                MarkRows();
        end;
        Rec.FilterGroup(2);
        Rec.SetRange("Group Code", NewFilter);
        Rec.FilterGroup(0);
        Log.Add('A:done ' + Rec."No.");
    end;

    local procedure MarkRows()
    begin
        Rec.MarkedOnly(false);
        if Rec.FindSet() then
            repeat
                Rec.Mark(Rec."No." <> 'D');
            until Rec.Next() = 0;
        Rec.MarkedOnly(true);
    end;

    trigger OnOpenPage()
    begin
        case Mode.Get() of
            1:
                Rec.SetCurrentKey("Group Code");
            2:
                Rec.Ascending(false);
            3:
                MarkRows();
        end;
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69253 "N6924 List NotEditable"
{
    PageType = List;
    SourceTable = "N6924 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    Editable = false;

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

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69254 "N6924 List NoInsert"
{
    PageType = List;
    SourceTable = "N6924 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    InsertAllowed = false;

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

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69255 "N6924 List NoModify"
{
    PageType = List;
    SourceTable = "N6924 Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;
    ModifyAllowed = false;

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

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69256 "N6924 List Extended"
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

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69257 "N6924 List Subscribed"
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

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69258 "N6924 List ExtendedField"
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

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

page 69263 "N6924 List NoRowTriggers"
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
}

pageextension 69259 "N6924 Ext Trigger" extends "N6924 List Extended"
{
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('X:' + Rec."No.");
    end;
}

pageextension 69260 "N6924 Ext Field" extends "N6924 List ExtendedField"
{
    layout
    {
        addlast(Lines)
        {
            field(ExtGroup; Rec."Group Code") { ApplicationArea = All; }
        }
    }
}

codeunit 69261 "N6924 Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"N6924 List Subscribed", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpen()
    var
        Log: Codeunit "N6924 Log Mgt";
    begin
        Log.Add('S');
    end;
}

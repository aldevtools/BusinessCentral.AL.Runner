// Neighbors of al-runner issue 11014, review round 1: the gate conditions main had (PageType List, the page extension's own
// properties, the app of an extension or subscriber, the earlier filter) and the shapes next to them.

table 69410 "N11014R Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Group Code"; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 69411 "N11014R Log"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[100]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 69412 "N11014R Log Mgt"
{
    procedure Seed()
    var
        Line: Record "N11014R Line";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line."No." := CopyStr('ABCDEF', I, 1);
            Line."Group Code" := 'G' + CopyStr('121212', I, 1);
            Line.Insert();
        end;
        Clear();
    end;

    procedure Clear()
    var
        Log: Record "N11014R Log";
    begin
        Log.DeleteAll();
    end;

    procedure Add(Value: Text)
    var
        Log: Record "N11014R Log";
    begin
        Log.Id := Log.Count() + 1;
        Log.Txt := CopyStr(Value, 1, MaxStrLen(Log.Txt));
        Log.Insert();
    end;

    procedure Take() Result: Text
    var
        Log: Record "N11014R Log";
    begin
        if Log.FindSet() then
            repeat
                if Result <> '' then
                    Result += ';';
                Result += Log.Txt;
            until Log.Next() = 0;
        Clear();
    end;
}

page 69420 "N11014R Worksheet"
{
    PageType = Worksheet;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69421 "N11014R ListPart"
{
    PageType = ListPart;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69422 "N11014R Ext Prop Page"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

pageextension 69423 "N11014R Ext Prop" extends "N11014R Ext Prop Page"
{
    InsertAllowed = false;
}

enum 69424 "N11014R Group"
{
    Extensible = true;
    value(0; G1) { }
    value(1; G2) { }
}

page 69425 "N11014R Enum Page"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterEnum; FilterEnum) { ApplicationArea = All; trigger OnValidate() begin Apply(CopyStr(Format(FilterEnum), 1, 20)); end; }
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
        FilterEnum: Enum "N11014R Group";

    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

pageextension 69426 "N11014R Enum Ext" extends "N11014R Enum Page"
{
    layout
    {
        modify(FilterEnum)
        {
            trigger OnAfterValidate()
            var
                Log: Codeunit "N11014R Log Mgt";
            begin
                Log.Add('X:after');
            end;
        }
    }
}

page 69427 "N11014R Editable Validate"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin CurrPage.Editable(false); Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69428 "N11014R Editable GetCurr"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        CurrPage.Editable(false);
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69429 "N11014R Key OnOpenPage"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnOpenPage()
    begin
        Rec.SetFilter("No.", 'A..F');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69430 "N11014R Key OnInit"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnInit()
    begin
        Rec.SetFilter("No.", 'A..F');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69431 "N11014R Key Both"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnOpenPage()
    begin
        Rec.SetFilter("No.", 'A..F');
    end;

    trigger OnInit()
    begin
        Rec.SetFilter("No.", 'A..F');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

table 69432 "N11014R Composite"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Group Code"; Code[20]) { }
        field(3; Seq; Integer) { }
    }
    keys
    {
        key(PK; "No.", Seq) { Clustered = true; }
    }
}

table 69433 "N11014R Numbered"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Group Code"; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 69434 "N11014R Key Composite"
{
    PageType = List;
    SourceTable = "N11014R Composite";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnOpenPage()
    begin
        Rec.SetFilter("No.", 'A..F');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69435 "N11014R Key Integer"
{
    PageType = List;
    SourceTable = "N11014R Numbered";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnOpenPage()
    begin
        Rec.SetRange("No.", 1, 6);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69436 "N11014R Key GetCurr"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Rec.SetFilter("No.", 'A..F');
        Log.Add('C:' + Format(Rec."No."));
    end;
}

page 69437 "N11014R Key Subscriber"
{
    PageType = List;
    SourceTable = "N11014R Line";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before) { ApplicationArea = All; trigger OnValidate() begin Apply(FilterG0Before); end; }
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


    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;


    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014R Log Mgt";
    begin
        Log.Add('C:' + Format(Rec."No."));
    end;
}

codeunit 69438 "N11014R Key Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"N11014R Key Subscriber", 'OnOpenPageEvent', '', false, false)]
    local procedure SetKeyFilter(var Rec: Record "N11014R Line")
    begin
        Rec.SetFilter("No.", 'A..F');
    end;
}

pageextension 69440 "N11014R X1" extends "N11014D Base"
{
    layout
    {
        addfirst(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Apply(FilterG0Before);
                    end;
                }
            }
        }
    }

    var
        FilterG0Before: Code[20];

    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;
}

pageextension 69441 "N11014R X1 Sub" extends "N11014D Base Sub"
{
    layout
    {
        addfirst(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Apply(FilterG0Before);
                    end;
                }
            }
        }
    }

    var
        FilterG0Before: Code[20];

    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;
}

pageextension 69442 "N11014R X2" extends "N11014D Base X2"
{
    layout
    {
        addfirst(Content)
        {
            group(Filters)
            {
                field(FilterG0Before; FilterG0Before)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Apply(FilterG0Before);
                    end;
                }
            }
        }
    }

    var
        FilterG0Before: Code[20];

    local procedure Apply(NewFilter: Code[20])
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('A:start ' + Format(Rec."No."));
        CurrPage.SaveRecord();
        Rec.SetRange("Group Code", NewFilter);
        CurrPage.Update(false);
        Log.Add('A:updated ' + Format(Rec."No."));
        Log.Add('A:done ' + Format(Rec."No."));
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('X:open');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('X:' + Format(Rec."No."));
    end;
}

codeunit 69443 "N11014R Cross Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"N11014D Base Sub", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnCurr(var Rec: Record "N11014D Line")
    var
        Log: Codeunit "N11014D Log Mgt";
    begin
        Log.Add('S:' + Format(Rec."No."));
    end;
}

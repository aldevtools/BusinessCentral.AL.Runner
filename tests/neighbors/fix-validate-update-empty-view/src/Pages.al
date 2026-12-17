table 50100 "NB EV Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 50100 "NB EV Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        StartKey: Text;

    procedure Add(Entry: Text)
    begin
        if Entries <> '' then
            Entries += ';';
        Entries += Entry;
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    procedure Clear()
    begin
        Entries := '';
        StartKey := '';
    end;

    procedure ClearEntries()
    begin
        Entries := '';
    end;

    procedure SetStartKey(NewKey: Text)
    begin
        StartKey := NewKey;
    end;

    procedure GetStartKey(): Text
    begin
        exit(StartKey);
    end;
}

page 50101 "NB EV Curr"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter, 0);
                    end;
                }
                field(QtyFilterTrue; QtyFilterTrue)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterTrue, 1);
                    end;
                }
                field(QtyFilterGroup4; QtyFilterGroup4)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroup4, 2);
                    end;
                }
                field(QtyFilterFind; QtyFilterFind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterFind, 3);
                    end;
                }
                field(QtyFilterMark; QtyFilterMark)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterMark, 4);
                    end;
                }
                field(QtyFilterModified; QtyFilterModified)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterModified, 0);
                    end;
                }
                field(QtyFilterGroups0And2; QtyFilterGroups0And2)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroups0And2, 5);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    var
        QtyFilter: Integer;
        QtyFilterTrue: Integer;
        QtyFilterGroup4: Integer;
        QtyFilterFind: Integer;
        QtyFilterMark: Integer;
        QtyFilterGroups0And2: Integer;
        QtyFilterModified: Integer;
        CurrentQty: Integer;
        FilterGrp: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        if Log.GetStartKey() = 'GROUP2' then
            FilterGrp := 2;
        Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, CurrentQty);
        Rec.FilterGroup(0);
    end;

    local procedure ApplyQty(NewQty: Integer; How: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        if How = 5 then begin
            Rec.SetRange(Qty);
            Rec.SetFilter("No.", '<>%1', '');
            Rec.FilterGroup(2);
        end else
            if How = 2 then
                Rec.FilterGroup(4)
            else
                Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, NewQty);
        Rec.FilterGroup(0);
        if How = 3 then
            if Rec.FindFirst() then;
        if How = 4 then begin
            if Rec.FindFirst() then
                Rec.Mark(true);
            Rec.Init();
            Rec."No." := '';
        end;
        CurrPage.Update(How = 1);
        Log.Add('A:done');
    end;
}

page 50102 "NB EV Rec"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter, 0);
                    end;
                }
                field(QtyFilterTrue; QtyFilterTrue)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterTrue, 1);
                    end;
                }
                field(QtyFilterGroup4; QtyFilterGroup4)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroup4, 2);
                    end;
                }
                field(QtyFilterFind; QtyFilterFind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterFind, 3);
                    end;
                }
                field(QtyFilterMark; QtyFilterMark)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterMark, 4);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    var
        QtyFilter: Integer;
        QtyFilterTrue: Integer;
        QtyFilterGroup4: Integer;
        QtyFilterFind: Integer;
        QtyFilterMark: Integer;
        CurrentQty: Integer;
        FilterGrp: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        if Log.GetStartKey() = 'GROUP2' then
            FilterGrp := 2;
        Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, CurrentQty);
        Rec.FilterGroup(0);
    end;

    local procedure ApplyQty(NewQty: Integer; How: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        if How = 2 then
            Rec.FilterGroup(4)
        else
            Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, NewQty);
        Rec.FilterGroup(0);
        if How = 3 then
            if Rec.FindFirst() then;
        if How = 4 then begin
            if Rec.FindFirst() then
                Rec.Mark(true);
            Rec.Init();
            Rec."No." := '';
        end;
        CurrPage.Update(How = 1);
        Log.Add('A:done');
    end;
}

page 50103 "NB EV Both"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter, 0);
                    end;
                }
                field(QtyFilterTrue; QtyFilterTrue)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterTrue, 1);
                    end;
                }
                field(QtyFilterGroup4; QtyFilterGroup4)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroup4, 2);
                    end;
                }
                field(QtyFilterFind; QtyFilterFind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterFind, 3);
                    end;
                }
                field(QtyFilterMark; QtyFilterMark)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterMark, 4);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('W:' + Format(CurrentQty));
    end;

    var
        QtyFilter: Integer;
        QtyFilterTrue: Integer;
        QtyFilterGroup4: Integer;
        QtyFilterFind: Integer;
        QtyFilterMark: Integer;
        CurrentQty: Integer;
        FilterGrp: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        if Log.GetStartKey() = 'GROUP2' then
            FilterGrp := 2;
        Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, CurrentQty);
        Rec.FilterGroup(0);
    end;

    local procedure ApplyQty(NewQty: Integer; How: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        if How = 2 then
            Rec.FilterGroup(4)
        else
            Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, NewQty);
        Rec.FilterGroup(0);
        if How = 3 then
            if Rec.FindFirst() then;
        if How = 4 then begin
            if Rec.FindFirst() then
                Rec.Mark(true);
            Rec.Init();
            Rec."No." := '';
        end;
        CurrPage.Update(How = 1);
        Log.Add('A:done');
    end;
}

page 50104 "NB EV Curr Init"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter, 0);
                    end;
                }
                field(QtyFilterTrue; QtyFilterTrue)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterTrue, 1);
                    end;
                }
                field(QtyFilterGroup4; QtyFilterGroup4)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroup4, 2);
                    end;
                }
                field(QtyFilterFind; QtyFilterFind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterFind, 3);
                    end;
                }
                field(QtyFilterMark; QtyFilterMark)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterMark, 4);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    trigger OnInit()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('I');
    end;

    var
        QtyFilter: Integer;
        QtyFilterTrue: Integer;
        QtyFilterGroup4: Integer;
        QtyFilterFind: Integer;
        QtyFilterMark: Integer;
        CurrentQty: Integer;
        FilterGrp: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        if Log.GetStartKey() = 'GROUP2' then
            FilterGrp := 2;
        Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, CurrentQty);
        Rec.FilterGroup(0);
    end;

    local procedure ApplyQty(NewQty: Integer; How: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        if How = 2 then
            Rec.FilterGroup(4)
        else
            Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, NewQty);
        Rec.FilterGroup(0);
        if How = 3 then
            if Rec.FindFirst() then;
        if How = 4 then begin
            if Rec.FindFirst() then
                Rec.Mark(true);
            Rec.Init();
            Rec."No." := '';
        end;
        CurrPage.Update(How = 1);
        Log.Add('A:done');
    end;
}

page 50105 "NB EV Curr Sheet"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter, 0);
                    end;
                }
                field(QtyFilterTrue; QtyFilterTrue)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterTrue, 1);
                    end;
                }
                field(QtyFilterGroup4; QtyFilterGroup4)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroup4, 2);
                    end;
                }
                field(QtyFilterFind; QtyFilterFind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterFind, 3);
                    end;
                }
                field(QtyFilterMark; QtyFilterMark)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterMark, 4);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    var
        QtyFilter: Integer;
        QtyFilterTrue: Integer;
        QtyFilterGroup4: Integer;
        QtyFilterFind: Integer;
        QtyFilterMark: Integer;
        CurrentQty: Integer;
        FilterGrp: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        if Log.GetStartKey() = 'GROUP2' then
            FilterGrp := 2;
        Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, CurrentQty);
        Rec.FilterGroup(0);
    end;

    local procedure ApplyQty(NewQty: Integer; How: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        if How = 2 then
            Rec.FilterGroup(4)
        else
            Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, NewQty);
        Rec.FilterGroup(0);
        if How = 3 then
            if Rec.FindFirst() then;
        if How = 4 then begin
            if Rec.FindFirst() then
                Rec.Mark(true);
            Rec.Init();
            Rec."No." := '';
        end;
        CurrPage.Update(How = 1);
        Log.Add('A:done');
    end;
}

page 50106 "NB EV Curr Temp"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter, 0);
                    end;
                }
                field(QtyFilterTrue; QtyFilterTrue)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterTrue, 1);
                    end;
                }
                field(QtyFilterGroup4; QtyFilterGroup4)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroup4, 2);
                    end;
                }
                field(QtyFilterFind; QtyFilterFind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterFind, 3);
                    end;
                }
                field(QtyFilterMark; QtyFilterMark)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterMark, 4);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    var
        QtyFilter: Integer;
        QtyFilterTrue: Integer;
        QtyFilterGroup4: Integer;
        QtyFilterFind: Integer;
        QtyFilterMark: Integer;
        CurrentQty: Integer;
        FilterGrp: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        if Log.GetStartKey() = 'GROUP2' then
            FilterGrp := 2;
        Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, CurrentQty);
        Rec.FilterGroup(0);
    end;

    local procedure ApplyQty(NewQty: Integer; How: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        if How = 2 then
            Rec.FilterGroup(4)
        else
            Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, NewQty);
        Rec.FilterGroup(0);
        if How = 3 then
            if Rec.FindFirst() then;
        if How = 4 then begin
            if Rec.FindFirst() then
                Rec.Mark(true);
            Rec.Init();
            Rec."No." := '';
        end;
        CurrPage.Update(How = 1);
        Log.Add('A:done');
    end;
}

page 50107 "NB EV Curr Ext"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter, 0);
                    end;
                }
                field(QtyFilterTrue; QtyFilterTrue)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterTrue, 1);
                    end;
                }
                field(QtyFilterGroup4; QtyFilterGroup4)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroup4, 2);
                    end;
                }
                field(QtyFilterFind; QtyFilterFind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterFind, 3);
                    end;
                }
                field(QtyFilterMark; QtyFilterMark)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterMark, 4);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    var
        QtyFilter: Integer;
        QtyFilterTrue: Integer;
        QtyFilterGroup4: Integer;
        QtyFilterFind: Integer;
        QtyFilterMark: Integer;
        CurrentQty: Integer;
        FilterGrp: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        if Log.GetStartKey() = 'GROUP2' then
            FilterGrp := 2;
        Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, CurrentQty);
        Rec.FilterGroup(0);
    end;

    local procedure ApplyQty(NewQty: Integer; How: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        if How = 2 then
            Rec.FilterGroup(4)
        else
            Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, NewQty);
        Rec.FilterGroup(0);
        if How = 3 then
            if Rec.FindFirst() then;
        if How = 4 then begin
            if Rec.FindFirst() then
                Rec.Mark(true);
            Rec.Init();
            Rec."No." := '';
        end;
        CurrPage.Update(How = 1);
        Log.Add('A:done');
    end;
}

page 50108 "NB EV Curr New"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter, 0);
                    end;
                }
                field(QtyFilterTrue; QtyFilterTrue)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterTrue, 1);
                    end;
                }
                field(QtyFilterGroup4; QtyFilterGroup4)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterGroup4, 2);
                    end;
                }
                field(QtyFilterFind; QtyFilterFind)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterFind, 3);
                    end;
                }
                field(QtyFilterMark; QtyFilterMark)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilterMark, 4);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('W:' + Format(CurrentQty));
    end;

    var
        QtyFilter: Integer;
        QtyFilterTrue: Integer;
        QtyFilterGroup4: Integer;
        QtyFilterFind: Integer;
        QtyFilterMark: Integer;
        CurrentQty: Integer;
        FilterGrp: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        if Log.GetStartKey() = 'GROUP2' then
            FilterGrp := 2;
        Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, CurrentQty);
        Rec.FilterGroup(0);
    end;

    local procedure ApplyQty(NewQty: Integer; How: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        if How = 2 then
            Rec.FilterGroup(4)
        else
            Rec.FilterGroup(FilterGrp);
        Rec.SetRange(Qty, NewQty);
        Rec.FilterGroup(0);
        if How = 3 then
            if Rec.FindFirst() then;
        if How = 4 then begin
            if Rec.FindFirst() then
                Rec.Mark(true);
            Rec.Init();
            Rec."No." := '';
        end;
        CurrPage.Update(How = 1);
        Log.Add('A:done');
    end;
}

pageextension 50109 "NB EV Curr Ext Rec" extends "NB EV Curr Ext"
{
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('X:' + Rec."No.");
    end;
}

pageextension 50110 "NB EV Curr Ext Var" extends "NB EV Curr"
{
    layout
    {
        addlast(Header)
        {
            field(ExtQty; ExtQty)
            {
                ApplicationArea = All;
                trigger OnValidate()
                var
                    Log: Codeunit "NB EV Log";
                begin
                    Log.Add('A:filter');
                    Rec.SetRange(Qty, ExtQty);
                    CurrPage.Update(false);
                    Log.Add('A:done');
                end;
            }
        }
    }

    var
        ExtQty: Integer;
}

pageextension 50111 "NB EV Curr Modify" extends "NB EV Curr"
{
    layout
    {
        modify(QtyFilterModified)
        {
            trigger OnAfterValidate()
            var
                Log: Codeunit "NB EV Log";
            begin
                Log.Add('M:after');
            end;
        }
    }
}

// The page of corpus QvEmptyViewCells.al (page 87341): a header field written by Lookup (its OnLookup returns true) and a header
// field whose OnValidate stores two rows that pass the unchanged filter.
page 50112 "NB EV Curr Cells"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ApplyQty(QtyFilter);
                    end;
                }
                field(QtyLookup; QtyLookup)
                {
                    ApplicationArea = All;
                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "NB EV Log";
                    begin
                        Log.Add('L');
                        Text := '2';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        ApplyQty(QtyLookup);
                    end;
                }
                field(AddRows; AddRows)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "NB EV Log";
                        Row: Record "NB EV Row";
                    begin
                        Log.Add('A:insert');
                        Row.Init();
                        Row."No." := 'R3001';
                        Row.Qty := CurrentQty;
                        Row.Insert();
                        Row.Init();
                        Row."No." := 'R3002';
                        Row.Qty := CurrentQty;
                        Row.Insert();
                        CurrPage.Update(false);
                        Log.Add('A:done');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('O');
        Rec.SetRange(Qty, CurrentQty);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;

    var
        QtyFilter: Integer;
        QtyLookup: Integer;
        AddRows: Integer;
        CurrentQty: Integer;

    local procedure ApplyQty(NewQty: Integer)
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('A:filter');
        CurrentQty := NewQty;
        Rec.SetRange(Qty, NewQty);
        CurrPage.Update(false);
        Log.Add('A:done');
    end;
}

// A page that declares no row trigger; its one page extension declares OnAfterGetCurrRecord.
page 50113 "NB EV Plain"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB EV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "NB EV Log";
                    begin
                        Log.Add('A:filter');
                        Rec.SetRange(Qty, QtyFilter);
                        CurrPage.Update(false);
                        Log.Add('A:done');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Qty, 0);
    end;

    var
        QtyFilter: Integer;
}

pageextension 50114 "NB EV Plain Curr" extends "NB EV Plain"
{
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB EV Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

// Variant A: the base page.
page 50110 "SQ Prices A"
{
    Caption = 'SQ Prices A';
    DataCaptionExpression = PageCaptionText;
    DelayedInsert = true;
    PageType = List;
    SaveValues = true;
    SourceTable = "SQ Price";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field(SalesTypeFilter; SalesTypeFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Sales Type Filter';
                    OptionCaption = 'Customer,Customer Price Group,All Customers,Campaign,None';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SalesCodeFilter := '';
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(SalesCodeFilterCtrl; SalesCodeFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Sales Code Filter';
                    Enabled = SalesCodeFilterCtrlEnable;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(ItemNoFilterCtrl; ItemNoFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Item No. Filter';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(StartingDateFilter; StartingDateFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Starting Date Filter';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                    end;
                }
            }
            repeater(Control1)
            {
                ShowCaption = false;
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("Sales Type"; Rec."Sales Type")
                {
                    ApplicationArea = All;
                    Editable = SalesTypeControlEditable;
                }
                field("Sales Code"; Rec."Sales Code")
                {
                    ApplicationArea = All;
                    Editable = SalesCodeControlEditable;
                }
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Minimum Quantity"; Rec."Minimum Quantity") { ApplicationArea = All; }
                field("Unit Price"; Rec."Unit Price") { ApplicationArea = All; }
                field("Starting Date"; Rec."Starting Date") { ApplicationArea = All; }
                field("Ending Date"; Rec."Ending Date") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(LinksPart; Links)
            {
                ApplicationArea = All;
                Visible = false;
            }
            systempart(NotesPart; Notes)
            {
                ApplicationArea = All;
                Visible = false;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearFilter)
            {
                ApplicationArea = All;
                Caption = 'Clear Filter';

                trigger OnAction()
                begin
                    Rec.Reset();
                    SetEditableFields();
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SQ Log Mgt";
    begin
        SalesCodeControlEditable := Rec."Sales Type" <> Rec."Sales Type"::"All Customers";
        OnAfterGetCurrRecordOnAfterCalcEditable(Rec, SalesCodeControlEditable);
        Log.Add('C:' + Rec.Tag);
    end;

    trigger OnInit()
    begin
        SalesCodeFilterCtrlEnable := true;
        SalesCodeControlEditable := true;
        IsLookupMode := CurrPage.LookupMode;
    end;

    trigger OnOpenPage()
    begin
        GetRecFilters();
        SetRecFilters();
        SetCaption();
    end;

    var
        PageCaptionText: Text;
        SalesCodeFilterCtrlEnable: Boolean;
        IsLookupMode: Boolean;
        SalesTypeControlEditable: Boolean;
        SalesCodeControlEditable: Boolean;

    protected var
        StartingDateFilter: Text;
        SalesTypeFilter: Option Customer,"Customer Price Group","All Customers",Campaign,"None";
        SalesCodeFilter: Text;
        ItemNoFilter: Text;

    procedure GetRecFilters()
    begin
        if Rec.GetFilters() <> '' then begin
            if Rec.GetFilter("Sales Type") <> '' then
                SalesTypeFilter := Rec.GetRangeMin("Sales Type")
            else
                SalesTypeFilter := SalesTypeFilter::None;
            SalesCodeFilter := Rec.GetFilter("Sales Code");
            ItemNoFilter := Rec.GetFilter("Item No.");
        end;
        Evaluate(StartingDateFilter, Rec.GetFilter("Starting Date"));
    end;

    procedure SetRecFilters()
    begin
        SalesCodeFilterCtrlEnable := true;

        if SalesTypeFilter <> SalesTypeFilter::None then
            Rec.SetRange("Sales Type", SalesTypeFilter)
        else
            Rec.SetRange("Sales Type");

        if SalesTypeFilter in [SalesTypeFilter::"All Customers", SalesTypeFilter::None] then begin
            SalesCodeFilterCtrlEnable := false;
            SalesCodeFilter := '';
        end;

        if SalesCodeFilter <> '' then
            Rec.SetFilter("Sales Code", SalesCodeFilter)
        else
            Rec.SetRange("Sales Code");

        if StartingDateFilter <> '' then
            Rec.SetFilter("Starting Date", StartingDateFilter)
        else
            Rec.SetRange("Starting Date");

        if ItemNoFilter <> '' then
            Rec.SetFilter("Item No.", ItemNoFilter)
        else
            Rec.SetRange("Item No.");

        OnSetRecFiltersOnBeforeCheckFilters(Rec);
        CheckFilters(ItemNoFilter);

        SetEditableFields();
        CurrPage.Update(false);
    end;

    local procedure CheckFilters(FilterTxt: Text)
    var
        FilterRecordRef: RecordRef;
        FilterFieldRef: FieldRef;
    begin
        if FilterTxt = '' then
            exit;
        FilterRecordRef.Open(Database::"SQ Item");
        FilterFieldRef := FilterRecordRef.Field(1);
        FilterFieldRef.SetFilter(FilterTxt);
        if FilterRecordRef.IsEmpty() then
            Error('No %1 within the filter %2.', FilterRecordRef.Caption, FilterTxt);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSetRecFiltersOnBeforeCheckFilters(var Price: Record "SQ Price")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterGetCurrRecordOnAfterCalcEditable(var Price: Record "SQ Price"; var SalesCodeControlEditable: Boolean)
    begin
    end;

    // Which filters stand: group 0 on Sales Type, Item No., Starting Date, Ending Date; group 2 on Starting Date, Ending Date, Unit Price.
    procedure FilterMarks() Marks: Text
    begin
        Marks := 'g0=' + FMark(Rec.GetFilter("Sales Type")) + FMark(Rec.GetFilter("Item No.")) + FMark(Rec.GetFilter("Starting Date")) + FMark(Rec.GetFilter("Ending Date"));
        Rec.FilterGroup(2);
        Marks += ',g2=' + FMark(Rec.GetFilter("Starting Date")) + FMark(Rec.GetFilter("Ending Date")) + FMark(Rec.GetFilter("Unit Price"));
        Rec.FilterGroup(0);
    end;

    local procedure FMark(FilterText: Text): Text
    begin
        if FilterText = '' then
            exit('-');
        exit('x');
    end;

    local procedure SetCaption()
    begin
        PageCaptionText := Rec.GetFilter("Item No.");
    end;

    local procedure SetEditableFields()
    begin
        SalesTypeControlEditable := Rec.GetFilter("Sales Type") = '';
        SalesCodeControlEditable := SalesCodeControlEditable and (Rec.GetFilter("Sales Code") = '');
    end;
}

pageextension 50120 "SQ Prices A Ext" extends "SQ Prices A"
{
    layout
    {
        addafter(StartingDateFilter)
        {
            field(OnlyValid; OnlyValid)
            {
                ApplicationArea = All;
                Caption = 'OnlyValid';

                trigger OnValidate()
                begin
                    KindValidate(0, OnlyValid);
                end;
            }
            field(KGroup4; KGroup4)
            {
                ApplicationArea = All;
                Caption = 'KGroup4';

                trigger OnValidate()
                begin
                    KindValidate(6, KGroup4);
                end;
            }
            field(KFlow; KFlow)
            {
                ApplicationArea = All;
                Caption = 'KFlow';

                trigger OnValidate()
                begin
                    KindValidate(7, KFlow);
                end;
            }
            field(KStart; KStart)
            {
                ApplicationArea = All;
                Caption = 'KStart';

                trigger OnValidate()
                begin
                    KindValidate(1, KStart);
                end;
            }
            field(KEnd; KEnd)
            {
                ApplicationArea = All;
                Caption = 'KEnd';

                trigger OnValidate()
                begin
                    KindValidate(2, KEnd);
                end;
            }
            field(KGroup0; KGroup0)
            {
                ApplicationArea = All;
                Caption = 'KGroup0';

                trigger OnValidate()
                begin
                    KindValidate(3, KGroup0);
                end;
            }
            field(KBefore; KBefore)
            {
                ApplicationArea = All;
                Caption = 'KBefore';

                trigger OnValidate()
                begin
                    KindValidate(4, KBefore);
                end;
            }
            field(KPrice; KPrice)
            {
                ApplicationArea = All;
                Caption = 'KPrice';

                trigger OnValidate()
                begin
                    KindValidate(5, KPrice);
                end;
            }
        }
        modify("Unit Price")
        {
            Visible = true;
        }
        addlast(Control1)
        {
            field("SQ Extra A"; Rec."SQ Extra A") { ApplicationArea = All; }
            field("SQ Extra B"; Rec."SQ Extra B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        SetKindFilters(0, OnlyValid);
    end;

    var
        OnlyValid: Boolean;
        KStart: Boolean;
        KEnd: Boolean;
        KGroup0: Boolean;
        KBefore: Boolean;
        KPrice: Boolean;
        KGroup4: Boolean;
        KFlow: Boolean;

    local procedure KindValidate(Kind: Integer; Active: Boolean)
    var
        Log: Codeunit "SQ Log Mgt";
    begin
        Log.Add('A:start ' + Rec.Tag);
        CurrPage.SaveRecord();
        if Kind = 4 then
            SetKindFilters(Kind, Active);
        SetRecFilters();
        Log.Add('A:updated ' + Rec.Tag);
        if Kind <> 4 then
            SetKindFilters(Kind, Active);
        Log.Add('A:done ' + Rec.Tag + ' ' + FilterMarks());
    end;

    local procedure SetKindFilters(Kind: Integer; Active: Boolean)
    begin
        case Kind of
            3:
                Rec.FilterGroup(0);
            6:
                Rec.FilterGroup(4);
            else
                Rec.FilterGroup(2);
        end;
        if Active then begin
            if Kind in [0, 1, 3, 4] then
                Rec.SetFilter(Rec."Starting Date", '..%1', WorkDate());
            if Kind in [0, 2, 3, 4] then
                Rec.SetFilter(Rec."Ending Date", '%1|%2..', 0D, WorkDate());
            if Kind in [5, 6] then
                Rec.SetRange(Rec."Unit Price", 10);
            if Kind = 7 then
                Rec.SetRange(Rec."SQ Item Count", 2);
        end else begin
            if Kind in [0, 1, 3, 4] then
                Rec.SetRange(Rec."Starting Date");
            if Kind in [0, 2, 3, 4] then
                Rec.SetRange(Rec."Ending Date");
            if Kind in [5, 6] then
                Rec.SetRange(Rec."Unit Price");
            if Kind = 7 then
                Rec.SetRange(Rec."SQ Item Count");
        end;
        Rec.FilterGroup(0);
    end;
}

// Variant B: the base page.
page 50111 "SQ Prices B"
{
    Caption = 'SQ Prices B';
    DataCaptionExpression = PageCaptionText;
    DelayedInsert = true;
    PageType = List;
    SaveValues = true;
    SourceTable = "SQ Price";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field(SalesTypeFilter; SalesTypeFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Sales Type Filter';
                    OptionCaption = 'Customer,Customer Price Group,All Customers,Campaign,None';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SalesCodeFilter := '';
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(SalesCodeFilterCtrl; SalesCodeFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Sales Code Filter';
                    Enabled = SalesCodeFilterCtrlEnable;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(ItemNoFilterCtrl; ItemNoFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Item No. Filter';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(StartingDateFilter; StartingDateFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Starting Date Filter';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                    end;
                }
            }
            repeater(Control1)
            {
                ShowCaption = false;
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("Sales Type"; Rec."Sales Type")
                {
                    ApplicationArea = All;
                    Editable = SalesTypeControlEditable;
                }
                field("Sales Code"; Rec."Sales Code")
                {
                    ApplicationArea = All;
                    Editable = SalesCodeControlEditable;
                }
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Minimum Quantity"; Rec."Minimum Quantity") { ApplicationArea = All; }
                field("Unit Price"; Rec."Unit Price") { ApplicationArea = All; }
                field("Starting Date"; Rec."Starting Date") { ApplicationArea = All; }
                field("Ending Date"; Rec."Ending Date") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(LinksPart; Links)
            {
                ApplicationArea = All;
                Visible = false;
            }
            systempart(NotesPart; Notes)
            {
                ApplicationArea = All;
                Visible = false;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearFilter)
            {
                ApplicationArea = All;
                Caption = 'Clear Filter';

                trigger OnAction()
                begin
                    Rec.Reset();
                    SetEditableFields();
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SQ Log Mgt";
    begin
        SalesCodeControlEditable := Rec."Sales Type" <> Rec."Sales Type"::"All Customers";
        OnAfterGetCurrRecordOnAfterCalcEditable(Rec, SalesCodeControlEditable);
        Log.Add('C:' + Rec.Tag);
    end;

    trigger OnInit()
    begin
        SalesCodeFilterCtrlEnable := true;
        SalesCodeControlEditable := true;
        IsLookupMode := CurrPage.LookupMode;
    end;

    trigger OnOpenPage()
    begin
        GetRecFilters();
        SetRecFilters();
        SetCaption();
    end;

    var
        PageCaptionText: Text;
        SalesCodeFilterCtrlEnable: Boolean;
        IsLookupMode: Boolean;
        SalesTypeControlEditable: Boolean;
        SalesCodeControlEditable: Boolean;

    protected var
        StartingDateFilter: Text;
        SalesTypeFilter: Option Customer,"Customer Price Group","All Customers",Campaign,"None";
        SalesCodeFilter: Text;
        ItemNoFilter: Text;

    procedure GetRecFilters()
    begin
        if Rec.GetFilters() <> '' then begin
            if Rec.GetFilter("Sales Type") <> '' then
                SalesTypeFilter := Rec.GetRangeMin("Sales Type")
            else
                SalesTypeFilter := SalesTypeFilter::None;
            SalesCodeFilter := Rec.GetFilter("Sales Code");
            ItemNoFilter := Rec.GetFilter("Item No.");
        end;
        Evaluate(StartingDateFilter, Rec.GetFilter("Starting Date"));
    end;

    procedure SetRecFilters()
    begin
        SalesCodeFilterCtrlEnable := true;

        if SalesTypeFilter <> SalesTypeFilter::None then
            Rec.SetRange("Sales Type", SalesTypeFilter)
        else
            Rec.SetRange("Sales Type");

        if SalesTypeFilter in [SalesTypeFilter::"All Customers", SalesTypeFilter::None] then begin
            SalesCodeFilterCtrlEnable := false;
            SalesCodeFilter := '';
        end;

        if SalesCodeFilter <> '' then
            Rec.SetFilter("Sales Code", SalesCodeFilter)
        else
            Rec.SetRange("Sales Code");

        if StartingDateFilter <> '' then
            Rec.SetFilter("Starting Date", StartingDateFilter)
        else
            Rec.SetRange("Starting Date");

        if ItemNoFilter <> '' then
            Rec.SetFilter("Item No.", ItemNoFilter)
        else
            Rec.SetRange("Item No.");

        OnSetRecFiltersOnBeforeCheckFilters(Rec);
        CheckFilters(ItemNoFilter);

        SetEditableFields();
        CurrPage.Update(false);
    end;

    local procedure CheckFilters(FilterTxt: Text)
    var
        FilterRecordRef: RecordRef;
        FilterFieldRef: FieldRef;
    begin
        if FilterTxt = '' then
            exit;
        FilterRecordRef.Open(Database::"SQ Item");
        FilterFieldRef := FilterRecordRef.Field(1);
        FilterFieldRef.SetFilter(FilterTxt);
        if FilterRecordRef.IsEmpty() then
            Error('No %1 within the filter %2.', FilterRecordRef.Caption, FilterTxt);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSetRecFiltersOnBeforeCheckFilters(var Price: Record "SQ Price")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterGetCurrRecordOnAfterCalcEditable(var Price: Record "SQ Price"; var SalesCodeControlEditable: Boolean)
    begin
    end;

    // Which filters stand: group 0 on Sales Type, Item No., Starting Date, Ending Date; group 2 on Starting Date, Ending Date, Unit Price.
    procedure FilterMarks() Marks: Text
    begin
        Marks := 'g0=' + FMark(Rec.GetFilter("Sales Type")) + FMark(Rec.GetFilter("Item No.")) + FMark(Rec.GetFilter("Starting Date")) + FMark(Rec.GetFilter("Ending Date"));
        Rec.FilterGroup(2);
        Marks += ',g2=' + FMark(Rec.GetFilter("Starting Date")) + FMark(Rec.GetFilter("Ending Date")) + FMark(Rec.GetFilter("Unit Price"));
        Rec.FilterGroup(0);
    end;

    local procedure FMark(FilterText: Text): Text
    begin
        if FilterText = '' then
            exit('-');
        exit('x');
    end;

    local procedure SetCaption()
    begin
        PageCaptionText := Rec.GetFilter("Item No.");
    end;

    local procedure SetEditableFields()
    begin
        SalesTypeControlEditable := Rec.GetFilter("Sales Type") = '';
        SalesCodeControlEditable := SalesCodeControlEditable and (Rec.GetFilter("Sales Code") = '');
    end;
}

pageextension 50121 "SQ Prices B Ext" extends "SQ Prices B"
{
    layout
    {
        addafter(StartingDateFilter)
        {
            field(OnlyValid; OnlyValid)
            {
                ApplicationArea = All;
                Caption = 'OnlyValid';

                trigger OnValidate()
                begin
                    KindValidate(0, OnlyValid);
                end;
            }
            field(KStart; KStart)
            {
                ApplicationArea = All;
                Caption = 'KStart';

                trigger OnValidate()
                begin
                    KindValidate(1, KStart);
                end;
            }
            field(KEnd; KEnd)
            {
                ApplicationArea = All;
                Caption = 'KEnd';

                trigger OnValidate()
                begin
                    KindValidate(2, KEnd);
                end;
            }
            field(KGroup0; KGroup0)
            {
                ApplicationArea = All;
                Caption = 'KGroup0';

                trigger OnValidate()
                begin
                    KindValidate(3, KGroup0);
                end;
            }
            field(KBefore; KBefore)
            {
                ApplicationArea = All;
                Caption = 'KBefore';

                trigger OnValidate()
                begin
                    KindValidate(4, KBefore);
                end;
            }
            field(KPrice; KPrice)
            {
                ApplicationArea = All;
                Caption = 'KPrice';

                trigger OnValidate()
                begin
                    KindValidate(5, KPrice);
                end;
            }
        }
        modify("Unit Price")
        {
            Editable = false;
        }
        addlast(Control1)
        {
            field("SQ Extra A"; Rec."SQ Extra A") { ApplicationArea = All; }
            field("SQ Extra B"; Rec."SQ Extra B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        SetKindFilters(0, OnlyValid);
    end;

    var
        OnlyValid: Boolean;
        KStart: Boolean;
        KEnd: Boolean;
        KGroup0: Boolean;
        KBefore: Boolean;
        KPrice: Boolean;

    local procedure KindValidate(Kind: Integer; Active: Boolean)
    var
        Log: Codeunit "SQ Log Mgt";
    begin
        Log.Add('A:start ' + Rec.Tag);
        CurrPage.SaveRecord();
        if Kind = 4 then
            SetKindFilters(Kind, Active);
        SetRecFilters();
        Log.Add('A:updated ' + Rec.Tag);
        if Kind <> 4 then
            SetKindFilters(Kind, Active);
        Log.Add('A:done ' + Rec.Tag + ' ' + FilterMarks());
    end;

    local procedure SetKindFilters(Kind: Integer; Active: Boolean)
    begin
        if Kind = 3 then
            Rec.FilterGroup(0)
        else
            Rec.FilterGroup(2);
        if Active then begin
            if Kind in [0, 1, 3, 4] then
                Rec.SetFilter(Rec."Starting Date", '..%1', WorkDate());
            if Kind in [0, 2, 3, 4] then
                Rec.SetFilter(Rec."Ending Date", '%1|%2..', 0D, WorkDate());
            if Kind = 5 then
                Rec.SetRange(Rec."Unit Price", 10);
        end else begin
            if Kind in [0, 1, 3, 4] then
                Rec.SetRange(Rec."Starting Date");
            if Kind in [0, 2, 3, 4] then
                Rec.SetRange(Rec."Ending Date");
            if Kind = 5 then
                Rec.SetRange(Rec."Unit Price");
        end;
        Rec.FilterGroup(0);
    end;
}

// Variant C: the base page.
page 50112 "SQ Prices C"
{
    Caption = 'SQ Prices C';
    DataCaptionExpression = PageCaptionText;
    DelayedInsert = true;
    PageType = List;
    SaveValues = true;
    SourceTable = "SQ Price";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field(SalesTypeFilter; SalesTypeFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Sales Type Filter';
                    OptionCaption = 'Customer,Customer Price Group,All Customers,Campaign,None';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SalesCodeFilter := '';
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(SalesCodeFilterCtrl; SalesCodeFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Sales Code Filter';
                    Enabled = SalesCodeFilterCtrlEnable;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(ItemNoFilterCtrl; ItemNoFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Item No. Filter';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(StartingDateFilter; StartingDateFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Starting Date Filter';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                    end;
                }
            }
            repeater(Control1)
            {
                ShowCaption = false;
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("Sales Type"; Rec."Sales Type")
                {
                    ApplicationArea = All;
                    Editable = SalesTypeControlEditable;
                }
                field("Sales Code"; Rec."Sales Code")
                {
                    ApplicationArea = All;
                    Editable = SalesCodeControlEditable;
                }
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Minimum Quantity"; Rec."Minimum Quantity") { ApplicationArea = All; }
                field("Unit Price"; Rec."Unit Price") { ApplicationArea = All; }
                field("Starting Date"; Rec."Starting Date") { ApplicationArea = All; }
                field("Ending Date"; Rec."Ending Date") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(LinksPart; Links)
            {
                ApplicationArea = All;
                Visible = false;
            }
            systempart(NotesPart; Notes)
            {
                ApplicationArea = All;
                Visible = false;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearFilter)
            {
                ApplicationArea = All;
                Caption = 'Clear Filter';

                trigger OnAction()
                begin
                    Rec.Reset();
                    SetEditableFields();
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SQ Log Mgt";
    begin
        SalesCodeControlEditable := Rec."Sales Type" <> Rec."Sales Type"::"All Customers";
        OnAfterGetCurrRecordOnAfterCalcEditable(Rec, SalesCodeControlEditable);
        Log.Add('C:' + Rec.Tag);
    end;

    trigger OnInit()
    begin
        SalesCodeFilterCtrlEnable := true;
        SalesCodeControlEditable := true;
        IsLookupMode := CurrPage.LookupMode;
    end;

    trigger OnOpenPage()
    begin
        GetRecFilters();
        SetRecFilters();
        SetCaption();
    end;

    var
        PageCaptionText: Text;
        SalesCodeFilterCtrlEnable: Boolean;
        IsLookupMode: Boolean;
        SalesTypeControlEditable: Boolean;
        SalesCodeControlEditable: Boolean;

    protected var
        StartingDateFilter: Text;
        SalesTypeFilter: Option Customer,"Customer Price Group","All Customers",Campaign,"None";
        SalesCodeFilter: Text;
        ItemNoFilter: Text;

    procedure GetRecFilters()
    begin
        if Rec.GetFilters() <> '' then begin
            if Rec.GetFilter("Sales Type") <> '' then
                SalesTypeFilter := Rec.GetRangeMin("Sales Type")
            else
                SalesTypeFilter := SalesTypeFilter::None;
            SalesCodeFilter := Rec.GetFilter("Sales Code");
            ItemNoFilter := Rec.GetFilter("Item No.");
        end;
        Evaluate(StartingDateFilter, Rec.GetFilter("Starting Date"));
    end;

    procedure SetRecFilters()
    begin
        SalesCodeFilterCtrlEnable := true;

        if SalesTypeFilter <> SalesTypeFilter::None then
            Rec.SetRange("Sales Type", SalesTypeFilter)
        else
            Rec.SetRange("Sales Type");

        if SalesTypeFilter in [SalesTypeFilter::"All Customers", SalesTypeFilter::None] then begin
            SalesCodeFilterCtrlEnable := false;
            SalesCodeFilter := '';
        end;

        if SalesCodeFilter <> '' then
            Rec.SetFilter("Sales Code", SalesCodeFilter)
        else
            Rec.SetRange("Sales Code");

        if StartingDateFilter <> '' then
            Rec.SetFilter("Starting Date", StartingDateFilter)
        else
            Rec.SetRange("Starting Date");

        if ItemNoFilter <> '' then
            Rec.SetFilter("Item No.", ItemNoFilter)
        else
            Rec.SetRange("Item No.");

        OnSetRecFiltersOnBeforeCheckFilters(Rec);
        CheckFilters(ItemNoFilter);

        SetEditableFields();
        CurrPage.Update(false);
    end;

    local procedure CheckFilters(FilterTxt: Text)
    var
        FilterRecordRef: RecordRef;
        FilterFieldRef: FieldRef;
    begin
        if FilterTxt = '' then
            exit;
        FilterRecordRef.Open(Database::"SQ Item");
        FilterFieldRef := FilterRecordRef.Field(1);
        FilterFieldRef.SetFilter(FilterTxt);
        if FilterRecordRef.IsEmpty() then
            Error('No %1 within the filter %2.', FilterRecordRef.Caption, FilterTxt);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSetRecFiltersOnBeforeCheckFilters(var Price: Record "SQ Price")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterGetCurrRecordOnAfterCalcEditable(var Price: Record "SQ Price"; var SalesCodeControlEditable: Boolean)
    begin
    end;

    // Which filters stand: group 0 on Sales Type, Item No., Starting Date, Ending Date; group 2 on Starting Date, Ending Date, Unit Price.
    procedure FilterMarks() Marks: Text
    begin
        Marks := 'g0=' + FMark(Rec.GetFilter("Sales Type")) + FMark(Rec.GetFilter("Item No.")) + FMark(Rec.GetFilter("Starting Date")) + FMark(Rec.GetFilter("Ending Date"));
        Rec.FilterGroup(2);
        Marks += ',g2=' + FMark(Rec.GetFilter("Starting Date")) + FMark(Rec.GetFilter("Ending Date")) + FMark(Rec.GetFilter("Unit Price"));
        Rec.FilterGroup(0);
    end;

    local procedure FMark(FilterText: Text): Text
    begin
        if FilterText = '' then
            exit('-');
        exit('x');
    end;

    local procedure SetCaption()
    begin
        PageCaptionText := Rec.GetFilter("Item No.");
    end;

    local procedure SetEditableFields()
    begin
        SalesTypeControlEditable := Rec.GetFilter("Sales Type") = '';
        SalesCodeControlEditable := SalesCodeControlEditable and (Rec.GetFilter("Sales Code") = '');
    end;
}

pageextension 50122 "SQ Prices C Ext" extends "SQ Prices C"
{
    layout
    {
        addafter(StartingDateFilter)
        {
            field(OnlyValid; OnlyValid)
            {
                ApplicationArea = All;
                Caption = 'OnlyValid';

                trigger OnValidate()
                begin
                    KindValidate(0, OnlyValid);
                end;
            }
            field(KStart; KStart)
            {
                ApplicationArea = All;
                Caption = 'KStart';

                trigger OnValidate()
                begin
                    KindValidate(1, KStart);
                end;
            }
            field(KEnd; KEnd)
            {
                ApplicationArea = All;
                Caption = 'KEnd';

                trigger OnValidate()
                begin
                    KindValidate(2, KEnd);
                end;
            }
            field(KGroup0; KGroup0)
            {
                ApplicationArea = All;
                Caption = 'KGroup0';

                trigger OnValidate()
                begin
                    KindValidate(3, KGroup0);
                end;
            }
            field(KBefore; KBefore)
            {
                ApplicationArea = All;
                Caption = 'KBefore';

                trigger OnValidate()
                begin
                    KindValidate(4, KBefore);
                end;
            }
            field(KPrice; KPrice)
            {
                ApplicationArea = All;
                Caption = 'KPrice';

                trigger OnValidate()
                begin
                    KindValidate(5, KPrice);
                end;
            }
        }
        addlast(Control1)
        {
            field("SQ Extra A"; Rec."SQ Extra A") { ApplicationArea = All; }
            field("SQ Extra B"; Rec."SQ Extra B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        SetKindFilters(0, OnlyValid);
    end;

    var
        OnlyValid: Boolean;
        KStart: Boolean;
        KEnd: Boolean;
        KGroup0: Boolean;
        KBefore: Boolean;
        KPrice: Boolean;

    local procedure KindValidate(Kind: Integer; Active: Boolean)
    var
        Log: Codeunit "SQ Log Mgt";
    begin
        Log.Add('A:start ' + Rec.Tag);
        CurrPage.SaveRecord();
        if Kind = 4 then
            SetKindFilters(Kind, Active);
        SetRecFilters();
        Log.Add('A:updated ' + Rec.Tag);
        if Kind <> 4 then
            SetKindFilters(Kind, Active);
        Log.Add('A:done ' + Rec.Tag + ' ' + FilterMarks());
    end;

    local procedure SetKindFilters(Kind: Integer; Active: Boolean)
    begin
        if Kind = 3 then
            Rec.FilterGroup(0)
        else
            Rec.FilterGroup(2);
        if Active then begin
            if Kind in [0, 1, 3, 4] then
                Rec.SetFilter(Rec."Starting Date", '..%1', WorkDate());
            if Kind in [0, 2, 3, 4] then
                Rec.SetFilter(Rec."Ending Date", '%1|%2..', 0D, WorkDate());
            if Kind = 5 then
                Rec.SetRange(Rec."Unit Price", 10);
        end else begin
            if Kind in [0, 1, 3, 4] then
                Rec.SetRange(Rec."Starting Date");
            if Kind in [0, 2, 3, 4] then
                Rec.SetRange(Rec."Ending Date");
            if Kind = 5 then
                Rec.SetRange(Rec."Unit Price");
        end;
        Rec.FilterGroup(0);
    end;
}

// Variant O: the base page with the controls of the extension in the page itself.
page 50114 "SQ Prices O"
{
    Caption = 'SQ Prices O';
    DataCaptionExpression = PageCaptionText;
    DelayedInsert = true;
    PageType = List;
    SaveValues = true;
    SourceTable = "SQ Price";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field(SalesTypeFilter; SalesTypeFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Sales Type Filter';
                    OptionCaption = 'Customer,Customer Price Group,All Customers,Campaign,None';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SalesCodeFilter := '';
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(SalesCodeFilterCtrl; SalesCodeFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Sales Code Filter';
                    Enabled = SalesCodeFilterCtrlEnable;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(ItemNoFilterCtrl; ItemNoFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Item No. Filter';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                        SetCaption();
                    end;
                }
                field(StartingDateFilter; StartingDateFilter)
                {
                    ApplicationArea = All;
                    Caption = 'Starting Date Filter';

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        SetRecFilters();
                    end;
                }
                field(OnlyValid; OnlyValid)
                {
                    ApplicationArea = All;
                    Caption = 'OnlyValid';

                    trigger OnValidate()
                    begin
                        KindValidate(0, OnlyValid);
                    end;
                }
                field(KStart; KStart)
                {
                    ApplicationArea = All;
                    Caption = 'KStart';

                    trigger OnValidate()
                    begin
                        KindValidate(1, KStart);
                    end;
                }
                field(KEnd; KEnd)
                {
                    ApplicationArea = All;
                    Caption = 'KEnd';

                    trigger OnValidate()
                    begin
                        KindValidate(2, KEnd);
                    end;
                }
                field(KGroup0; KGroup0)
                {
                    ApplicationArea = All;
                    Caption = 'KGroup0';

                    trigger OnValidate()
                    begin
                        KindValidate(3, KGroup0);
                    end;
                }
                field(KBefore; KBefore)
                {
                    ApplicationArea = All;
                    Caption = 'KBefore';

                    trigger OnValidate()
                    begin
                        KindValidate(4, KBefore);
                    end;
                }
                field(KPrice; KPrice)
                {
                    ApplicationArea = All;
                    Caption = 'KPrice';

                    trigger OnValidate()
                    begin
                        KindValidate(5, KPrice);
                    end;
                }
            }
            repeater(Control1)
            {
                ShowCaption = false;
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("Sales Type"; Rec."Sales Type")
                {
                    ApplicationArea = All;
                    Editable = SalesTypeControlEditable;
                }
                field("Sales Code"; Rec."Sales Code")
                {
                    ApplicationArea = All;
                    Editable = SalesCodeControlEditable;
                }
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Minimum Quantity"; Rec."Minimum Quantity") { ApplicationArea = All; }
                field("Unit Price"; Rec."Unit Price") { ApplicationArea = All; }
                field("Starting Date"; Rec."Starting Date") { ApplicationArea = All; }
                field("Ending Date"; Rec."Ending Date") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(LinksPart; Links)
            {
                ApplicationArea = All;
                Visible = false;
            }
            systempart(NotesPart; Notes)
            {
                ApplicationArea = All;
                Visible = false;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearFilter)
            {
                ApplicationArea = All;
                Caption = 'Clear Filter';

                trigger OnAction()
                begin
                    Rec.Reset();
                    SetEditableFields();
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SQ Log Mgt";
    begin
        SalesCodeControlEditable := Rec."Sales Type" <> Rec."Sales Type"::"All Customers";
        OnAfterGetCurrRecordOnAfterCalcEditable(Rec, SalesCodeControlEditable);
        Log.Add('C:' + Rec.Tag);
    end;

    trigger OnInit()
    begin
        SalesCodeFilterCtrlEnable := true;
        SalesCodeControlEditable := true;
        IsLookupMode := CurrPage.LookupMode;
    end;

    trigger OnOpenPage()
    begin
        GetRecFilters();
        SetRecFilters();
        SetCaption();
    end;

    var
        PageCaptionText: Text;
        SalesCodeFilterCtrlEnable: Boolean;
        IsLookupMode: Boolean;
        SalesTypeControlEditable: Boolean;
        SalesCodeControlEditable: Boolean;
        OnlyValid: Boolean;
        KStart: Boolean;
        KEnd: Boolean;
        KGroup0: Boolean;
        KBefore: Boolean;
        KPrice: Boolean;

    protected var
        StartingDateFilter: Text;
        SalesTypeFilter: Option Customer,"Customer Price Group","All Customers",Campaign,"None";
        SalesCodeFilter: Text;
        ItemNoFilter: Text;

    procedure GetRecFilters()
    begin
        if Rec.GetFilters() <> '' then begin
            if Rec.GetFilter("Sales Type") <> '' then
                SalesTypeFilter := Rec.GetRangeMin("Sales Type")
            else
                SalesTypeFilter := SalesTypeFilter::None;
            SalesCodeFilter := Rec.GetFilter("Sales Code");
            ItemNoFilter := Rec.GetFilter("Item No.");
        end;
        Evaluate(StartingDateFilter, Rec.GetFilter("Starting Date"));
    end;

    procedure SetRecFilters()
    begin
        SalesCodeFilterCtrlEnable := true;

        if SalesTypeFilter <> SalesTypeFilter::None then
            Rec.SetRange("Sales Type", SalesTypeFilter)
        else
            Rec.SetRange("Sales Type");

        if SalesTypeFilter in [SalesTypeFilter::"All Customers", SalesTypeFilter::None] then begin
            SalesCodeFilterCtrlEnable := false;
            SalesCodeFilter := '';
        end;

        if SalesCodeFilter <> '' then
            Rec.SetFilter("Sales Code", SalesCodeFilter)
        else
            Rec.SetRange("Sales Code");

        if StartingDateFilter <> '' then
            Rec.SetFilter("Starting Date", StartingDateFilter)
        else
            Rec.SetRange("Starting Date");

        if ItemNoFilter <> '' then
            Rec.SetFilter("Item No.", ItemNoFilter)
        else
            Rec.SetRange("Item No.");

        OnSetRecFiltersOnBeforeCheckFilters(Rec);
        CheckFilters(ItemNoFilter);

        SetEditableFields();
        CurrPage.Update(false);
    end;

    local procedure CheckFilters(FilterTxt: Text)
    var
        FilterRecordRef: RecordRef;
        FilterFieldRef: FieldRef;
    begin
        if FilterTxt = '' then
            exit;
        FilterRecordRef.Open(Database::"SQ Item");
        FilterFieldRef := FilterRecordRef.Field(1);
        FilterFieldRef.SetFilter(FilterTxt);
        if FilterRecordRef.IsEmpty() then
            Error('No %1 within the filter %2.', FilterRecordRef.Caption, FilterTxt);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSetRecFiltersOnBeforeCheckFilters(var Price: Record "SQ Price")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterGetCurrRecordOnAfterCalcEditable(var Price: Record "SQ Price"; var SalesCodeControlEditable: Boolean)
    begin
    end;

    // Which filters stand: group 0 on Sales Type, Item No., Starting Date, Ending Date; group 2 on Starting Date, Ending Date, Unit Price.
    procedure FilterMarks() Marks: Text
    begin
        Marks := 'g0=' + FMark(Rec.GetFilter("Sales Type")) + FMark(Rec.GetFilter("Item No.")) + FMark(Rec.GetFilter("Starting Date")) + FMark(Rec.GetFilter("Ending Date"));
        Rec.FilterGroup(2);
        Marks += ',g2=' + FMark(Rec.GetFilter("Starting Date")) + FMark(Rec.GetFilter("Ending Date")) + FMark(Rec.GetFilter("Unit Price"));
        Rec.FilterGroup(0);
    end;

    local procedure FMark(FilterText: Text): Text
    begin
        if FilterText = '' then
            exit('-');
        exit('x');
    end;

    local procedure SetCaption()
    begin
        PageCaptionText := Rec.GetFilter("Item No.");
    end;

    local procedure SetEditableFields()
    begin
        SalesTypeControlEditable := Rec.GetFilter("Sales Type") = '';
        SalesCodeControlEditable := SalesCodeControlEditable and (Rec.GetFilter("Sales Code") = '');
    end;
    local procedure KindValidate(Kind: Integer; Active: Boolean)
    var
        Log: Codeunit "SQ Log Mgt";
    begin
        Log.Add('A:start ' + Rec.Tag);
        CurrPage.SaveRecord();
        if Kind = 4 then
            SetKindFilters(Kind, Active);
        SetRecFilters();
        Log.Add('A:updated ' + Rec.Tag);
        if Kind <> 4 then
            SetKindFilters(Kind, Active);
        Log.Add('A:done ' + Rec.Tag + ' ' + FilterMarks());
    end;

    local procedure SetKindFilters(Kind: Integer; Active: Boolean)
    begin
        if Kind = 3 then
            Rec.FilterGroup(0)
        else
            Rec.FilterGroup(2);
        if Active then begin
            if Kind in [0, 1, 3, 4] then
                Rec.SetFilter(Rec."Starting Date", '..%1', WorkDate());
            if Kind in [0, 2, 3, 4] then
                Rec.SetFilter(Rec."Ending Date", '%1|%2..', 0D, WorkDate());
            if Kind = 5 then
                Rec.SetRange(Rec."Unit Price", 10);
        end else begin
            if Kind in [0, 1, 3, 4] then
                Rec.SetRange(Rec."Starting Date");
            if Kind in [0, 2, 3, 4] then
                Rec.SetRange(Rec."Ending Date");
            if Kind = 5 then
                Rec.SetRange(Rec."Unit Price");
        end;
        Rec.FilterGroup(0);
    end;
}

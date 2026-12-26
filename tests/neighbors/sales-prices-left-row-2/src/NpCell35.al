page 50545 "NP C35 Prices"
{
    Caption = 'NP C35 Prices';
    DataCaptionExpression = PageCaptionText;
    DelayedInsert = true;
    PageType = List;
    SaveValues = true;
    SourceTable = "NP Price";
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
                    Caption = 'SalesTypeFilter';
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
                    Caption = 'SalesCodeFilterCtrl';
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
                    Caption = 'ItemNoFilterCtrl';
                
                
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
                    Caption = 'StartingDateFilter';
                
                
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
                        OnlyValidValidate();
                    end;
                }
            }
            repeater(Control1)
            {
                ShowCaption = false;
                field(Tag; Rec.Tag)
                {
                    ApplicationArea = All;
                }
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
                field("Item No."; Rec."Item No.")
                {
                    ApplicationArea = All;
                }
                field("Minimum Quantity"; Rec."Minimum Quantity")
                {
                    ApplicationArea = All;
                }
                field("Unit Price"; Rec."Unit Price")
                {
                    ApplicationArea = All;
                    BlankZero = true;
                                        Width = 10;
                                        DecimalPlaces = 0 : 5;
                }
                field("Starting Date"; Rec."Starting Date")
                {
                    ApplicationArea = All;
                }
                field("Ending Date"; Rec."Ending Date")
                {
                    ApplicationArea = All;
                }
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
    begin
        SalesCodeControlEditable := Rec."Sales Type" <> Rec."Sales Type"::"All Customers";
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
        SetDateFilters();
    end;

    var
        Log: Codeunit "NP Log Mgt";
        PageCaptionText: Text;
        SalesCodeFilterCtrlEnable: Boolean;
        IsLookupMode: Boolean;
        IsOnMobile: Boolean;
        SalesTypeControlEditable: Boolean;
        SalesCodeControlEditable: Boolean;
        OnlyValid: Boolean;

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

        SetEditableFields();
        CurrPage.Update(false);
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

    local procedure OnlyValidValidate()
    var
        Log: Codeunit "NP Log Mgt";
    begin
        Log.Add('A:start ' + Rec.Tag);
        CurrPage.SaveRecord();
        SetRecFilters();
        Log.Add('A:updated ' + Rec.Tag);
        SetDateFilters();
        Log.Add('A:done ' + Rec.Tag);
    end;

    local procedure SetDateFilters()
    begin
        Rec.FilterGroup(2);
        if OnlyValid then begin
            Rec.SetFilter(Rec."Starting Date", '..%1', WorkDate());
            Rec.SetFilter(Rec."Ending Date", '%1|%2..', 0D, WorkDate());
        end else begin
            Rec.SetRange(Rec."Starting Date");
            Rec.SetRange(Rec."Ending Date");
        end;
        Rec.FilterGroup(0);
    end;
}

codeunit 50665 "NP C35 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "NP Observer";
        Log: Codeunit "NP Log Mgt";

    // CLAIM: BlankZero, Width and DecimalPlaces on a repeater control, OpenView, the page stands on the first row of item I1, which leaves: the logs, the rows the page stands on, First(), the rows and Next() twice.
    [Test]
    procedure C35_Numbers_View_First()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 'First'));
        Observer.Expect('cell', 'open=X0:C:X0|type=R1:C:R1|item=R1:C:R1|at=R1:|set=ok|log=A:start R1;A:updated R1;A:done R1;C:R2|cur=R2|first=Yes:R2:|rows=R2,R3,|next=Yes:R3:C:R3|next2=No:R3:');
        Observer.Verify();
    end;

    // CLAIM: BlankZero, Width and DecimalPlaces on a repeater control, OpenView, the page stands on the last row of item I1, which leaves: the logs, the rows the page stands on, First(), the rows and Next() twice.
    [Test]
    procedure C35_Numbers_View_Last()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 'Last'));
        Observer.Expect('cell', 'open=X0:C:X0|type=R1:C:R1|item=R1:C:R1|at=R4:C:R4|set=ok|log=A:start R4;A:updated R4;A:done R4;C:R3|cur=R3|first=Yes:R2:C:R2|rows=R2,R3,|next=No:R3:|next2=No:R3:');
        Observer.Verify();
    end;

    // CLAIM: BlankZero, Width and DecimalPlaces on a repeater control, OpenView, the page stands on a later row that stays: the logs, the rows the page stands on, First(), the rows and Next() twice.
    [Test]
    procedure C35_Numbers_View_Kept()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 'Kept'));
        Observer.Expect('cell', 'open=X0:C:X0|type=R1:C:R1|item=R1:C:R1|at=R2:C:R2|set=ok|log=A:start R2;A:updated R2;A:done R2;C:R2|cur=R2|first=Yes:R2:|rows=R2,R3,|next=Yes:R3:C:R3|next2=No:R3:');
        Observer.Verify();
    end;

    // CLAIM: BlankZero, Width and DecimalPlaces on a repeater control, OpenView, item I2: no row stays: the logs, the rows the page stands on, First(), the rows and Next() twice.
    [Test]
    procedure C35_Numbers_View_Empty()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 'Empty'));
        Observer.Expect('cell', 'open=X0:C:X0|type=R1:C:R1|item=Q1:C:Q1|at=Q1:|set=ok|log=A:start Q1;A:updated Q1;A:done Q1|cur=|first=No::|rows=|next=No::|next2=No::');
        Observer.Verify();
    end;

    // CLAIM: BlankZero, Width and DecimalPlaces on a repeater control, OpenEdit, the page stands on the first row of item I1, which leaves: the logs, the rows the page stands on, First(), the rows and Next() twice.
    [Test]
    procedure C35_Numbers_Edit_First()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 'First'));
        Observer.Expect('cell', 'open=X0:C:X0|type=R1:C:R1|item=R1:C:R1|at=R1:|set=ok|log=A:start R1;A:updated R1;A:done R1;C:R2|cur=R2|first=Yes:R2:|rows=R2,R3,,|next=Yes:R3:C:R3|next2=Yes::C:');
        Observer.Verify();
    end;

    // CLAIM: BlankZero, Width and DecimalPlaces on a repeater control, OpenEdit, the page stands on the last row of item I1, which leaves: the logs, the rows the page stands on, First(), the rows and Next() twice.
    [Test]
    procedure C35_Numbers_Edit_Last()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 'Last'));
        Observer.Expect('cell', 'open=X0:C:X0|type=R1:C:R1|item=R1:C:R1|at=R4:C:;C:R4|set=ok|log=A:start R4;A:updated R4;A:done R4;C:R3|cur=R3|first=Yes:R2:C:R2|rows=R2,R3,,|next=Yes::C:|next2=No::');
        Observer.Verify();
    end;

    // CLAIM: BlankZero, Width and DecimalPlaces on a repeater control, OpenEdit, the page stands on a later row that stays: the logs, the rows the page stands on, First(), the rows and Next() twice.
    [Test]
    procedure C35_Numbers_Edit_Kept()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 'Kept'));
        Observer.Expect('cell', 'open=X0:C:X0|type=R1:C:R1|item=R1:C:R1|at=R2:C:R2|set=ok|log=A:start R2;A:updated R2;A:done R2;C:R2|cur=R2|first=Yes:R2:|rows=R2,R3,,|next=Yes:R3:C:R3|next2=Yes::C:');
        Observer.Verify();
    end;

    // CLAIM: BlankZero, Width and DecimalPlaces on a repeater control, OpenEdit, item I2: no row stays: the logs, the rows the page stands on, First(), the rows and Next() twice.
    [Test]
    procedure C35_Numbers_Edit_Empty()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 'Empty'));
        Observer.Expect('cell', 'open=X0:C:X0|type=R1:C:R1|item=Q1:C:Q1|at=Q1:|set=ok|log=A:start Q1;A:updated Q1;A:done Q1;C:;C:|cur=|first=No::|rows=|next=No::|next2=No::');
        Observer.Verify();
    end;

    // SaveValues keeps the header values between opens: every run starts from a page whose saved values are all off.
    local procedure ResetPage()
    var
        P: TestPage "NP C35 Prices";
    begin
        P.OpenEdit();
        if TryReset(P) then;
        ClearLastError();
        P.Close();
    end;

    [TryFunction]
    local procedure TryReset(var P: TestPage "NP C35 Prices")
    begin
        P.SalesTypeFilter.SetValue(4);
        P.ItemNoFilterCtrl.SetValue('');
        P.OnlyValid.SetValue(false);
    end;

    [TryFunction]
    local procedure TrySet(var P: TestPage "NP C35 Prices")
    begin
        P.OnlyValid.SetValue(true);
    end;

    [TryFunction]
    local procedure TryBefore(var P: TestPage "NP C35 Prices"; Scen: Text; var Result: Text)
    begin
        P.SalesTypeFilter.SetValue(2);
        Result += '|type=' + P.Tag.Value() + ':' + Log.Take();
        if Scen = 'Empty' then
            P.ItemNoFilterCtrl.SetValue('I2')
        else
            P.ItemNoFilterCtrl.SetValue('I1');
        Result += '|item=' + P.Tag.Value() + ':' + Log.Take();
    end;

    local procedure Prep(var P: TestPage "NP C35 Prices"; ViewMode: Boolean; Scen: Text) Result: Text
    var
        SetText: Text;
    begin
        Log.Seed();
        ResetPage();
        if Log.Take() = '' then;
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
        Result := 'open=' + P.Tag.Value() + ':' + Log.Take();
        if not TryBefore(P, Scen, Result) then
            Result += '|before-error=' + GetLastErrorText();
        ClearLastError();
        case Scen of
            'Last':
                P.Last();
            'Kept':
                P.Next();
        end;
        Result += '|at=' + P.Tag.Value() + ':' + Log.Take();
        if TrySet(P) then
            SetText := 'ok'
        else
            SetText := GetLastErrorText();
        ClearLastError();
        Result += '|set=' + SetText + '|log=' + Log.Take() + '|cur=' + P.Tag.Value();
    end;

    local procedure Cell(ViewMode: Boolean; Scen: Text) Result: Text
    var
        P: TestPage "NP C35 Prices";
        P2: TestPage "NP C35 Prices";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := Prep(P, ViewMode, Scen);
        Moved := P.First();
        Result += '|first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value() + ',';
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();

        Prep(P2, ViewMode, Scen);
        if Log.Take() = '' then;
        Moved := P2.Next();
        Result += '|next=' + Format(Moved) + ':' + P2.Tag.Value() + ':' + Log.Take();
        Moved := P2.Next();
        Result += '|next2=' + Format(Moved) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;
}

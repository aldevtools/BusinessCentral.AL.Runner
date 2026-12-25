// The shape of runner issue 6924 on the Base Application pages "Sales Prices" and "Sales Line Discounts": a control of a page
// extension whose OnValidate saves the record, calls the base page's SetRecFilters (which ends with CurrPage.Update(false)) and then
// sets two date filters in filter group 2; the page extension also changes a property of a base control.
pageextension 52200 "NB Sales Prices Ext" extends "Sales Prices"
{
    layout
    {
        addafter(StartingDateFilter)
        {
            field(NBOnlyValid; OnlyValid)
            {
                ApplicationArea = All;
                Caption = 'Only Valid';

                trigger OnValidate()
                begin
                    CurrPage.SaveRecord();
                    SetRecFilters();
                    SetValidDateFilters();
                end;
            }
        }
        modify("Allow Line Disc.")
        {
            Visible = true;
        }
    }

    trigger OnOpenPage()
    begin
        SetValidDateFilters();
    end;

    var
        OnlyValid: Boolean;

    local procedure SetValidDateFilters()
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

pageextension 52201 "NB Sales Line Disc Ext" extends "Sales Line Discounts"
{
    layout
    {
        addafter(StartingDateFilter)
        {
            field(NBOnlyValid; OnlyValid)
            {
                ApplicationArea = All;
                Caption = 'Only Valid';

                trigger OnValidate()
                begin
                    CurrPage.SaveRecord();
                    SetRecFilters();
                    SetValidDateFilters();
                end;
            }
        }
        modify("Line Discount %")
        {
            Editable = false;
        }
    }

    trigger OnOpenPage()
    begin
        SetValidDateFilters();
    end;

    var
        OnlyValid: Boolean;

    local procedure SetValidDateFilters()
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

codeunit 52202 "NB Sales Prices Base Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Main serves this one: it runs first, so no refused step runs before it.
    [Test]
    procedure SalesPrices_OnlyValid_Off_AllRows()
    var
        SalesPrices: TestPage "Sales Prices";
    begin
        Seed();
        SalesPrices.OpenView();
        SalesPrices.SalesTypeFilter.SetValue(2);
        SalesPrices.ItemNoFilterCtrl.SetValue('NB-I1');
        SalesPrices.NBOnlyValid.SetValue(false);
        SalesPrices.First();
        if SalesPrices."Starting Date".AsDate() <> WorkDate() - 10 then
            Error('first row: expected %1 but was %2', WorkDate() - 10, SalesPrices."Starting Date".Value());
        SalesPrices.Close();
    end;

    // The first row of the item is expired and leaves the view: the page settles on the next row, and First() reads it.
    [Test]
    procedure SalesPrices_OnlyValid_FirstRowLeaves()
    var
        SalesPrices: TestPage "Sales Prices";
    begin
        Seed();
        SalesPrices.OpenView();
        SalesPrices.SalesTypeFilter.SetValue(2);
        SalesPrices.ItemNoFilterCtrl.SetValue('NB-I1');
        SalesPrices.NBOnlyValid.SetValue(true);
        SalesPrices.First();
        if SalesPrices."Starting Date".AsDate() <> WorkDate() - 3 then
            Error('first row: expected %1 but was %2', WorkDate() - 3, SalesPrices."Starting Date".Value());
        SalesPrices.NBOnlyValid.SetValue(false);
        SalesPrices.Close();
    end;

    [Test]
    procedure SalesLineDiscounts_OnlyValid_FirstRowLeaves()
    var
        Discounts: TestPage "Sales Line Discounts";
    begin
        Seed();
        Discounts.OpenView();
        Discounts.SalesTypeFilter.SetValue(2);
        Discounts.ItemTypeFilter.SetValue(0);
        Discounts.CodeFilterCtrl.SetValue('NB-I1');
        Discounts.NBOnlyValid.SetValue(true);
        Discounts.First();
        if Discounts."Starting Date".AsDate() <> WorkDate() - 3 then
            Error('first row: expected %1 but was %2', WorkDate() - 3, Discounts."Starting Date".Value());
        Discounts.NBOnlyValid.SetValue(false);
        Discounts.Close();
    end;

    local procedure Seed()
    var
        Item: Record Item;
        SalesPrice: Record "Sales Price";
        Discount: Record "Sales Line Discount";
        Offsets: List of [Integer];
        Offset: Integer;
    begin
        if not Item.Get('NB-I1') then begin
            Item."No." := 'NB-I1';
            Item.Insert();
        end;
        SalesPrice.SetRange("Item No.", 'NB-I1');
        SalesPrice.DeleteAll();
        Discount.SetRange(Code, 'NB-I1');
        Discount.DeleteAll();
        Offsets.AddRange(-10, -3, -1, 5);
        foreach Offset in Offsets do begin
            Clear(SalesPrice);
            SalesPrice."Item No." := 'NB-I1';
            SalesPrice."Sales Type" := SalesPrice."Sales Type"::"All Customers";
            SalesPrice."Starting Date" := WorkDate() + Offset;
            if Offset = -10 then
                SalesPrice."Ending Date" := WorkDate() - 5;
            SalesPrice."Unit Price" := 10;
            SalesPrice.Insert();
            Clear(Discount);
            Discount.Type := Discount.Type::Item;
            Discount.Code := 'NB-I1';
            Discount."Sales Type" := Discount."Sales Type"::"All Customers";
            Discount."Starting Date" := WorkDate() + Offset;
            if Offset = -10 then
                Discount."Ending Date" := WorkDate() - 5;
            Discount."Line Discount %" := 5;
            Discount.Insert();
        end;
    end;
}
